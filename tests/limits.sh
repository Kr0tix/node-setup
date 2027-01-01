#!/usr/bin/env bash
# The firewall between two test networks: who gets through, and whether every limit and counter works.
# Needs root. "server" and "client" are network namespaces, nothing outside changes. Addresses are from the ranges for documentation.
#   tests/limits.sh open | rest     open: only the limit of open connections, which takes 15 seconds
# shellcheck disable=SC1090,SC1091,SC2016,SC2034 # sourced files; programs in quotes; variables for the functions of the script
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
if [ "${INSIDE:-}" != yes ]; then INSIDE=yes exec unshare -n -m -p --fork --kill-child --mount-proc --propagation private bash "$HERE/limits.sh" "$@"; fi
trap 'exit 130' INT TERM
mount -t tmpfs tmpfs /run # here is the way to the real systemd
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
source "$HERE/lib.sh"
source "$HERE/../node-setup.sh"
set +e
ulimit -n 20000 2> /dev/null || ulimit -n "$(ulimit -Hn)"
BASE=$(mktemp -d)
# This shell is the server. The client is a process with a network of its own
unshare -n sleep 1000 & CLIENT=$!
trap 'kill $CLIENT $(jobs -p) 2> /dev/null' EXIT
sleep 0.5
client() { nsenter -t "$CLIENT" -n "$@"; }
ip link add eth0 type veth peer name c0 netns "$CLIENT"
ip addr add 192.0.2.1/24 dev eth0
ip addr add 2001:db8::1/64 dev eth0 nodad
ip link set lo up; ip link set eth0 up
client ip addr add 192.0.2.2/24 dev c0       # a stranger
client ip addr add 192.0.2.3/24 dev c0       # in the address list
client ip addr add 2001:db8::2/64 dev c0 nodad
client ip link set lo up; client ip link set c0 up

cat > "$BASE/server.py" <<'PY'
import select, socket, sys
listeners = []
for port in (80, 443, 2222):
    for family, address in ((socket.AF_INET, "0.0.0.0"), (socket.AF_INET6, "::")):
        s = socket.socket(family)
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        if family == socket.AF_INET6:
            s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 1)
        s.bind((address, port)); s.listen(4096); s.setblocking(False)
        listeners.append(s)
udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
udp.bind(("0.0.0.0", 443)); listeners.append(udp)
kept = []
print("ready", flush=True)
while True:
    for s in select.select(listeners, [], [])[0]:
        if s is udp:
            data, peer = s.recvfrom(2000)
            print(data, flush=True)
            if data == b"answer": s.sendto(b"yes", peer)  # everything else stays without an answer
            continue
        try:
            while True: kept.append(s.accept()[0])
        except BlockingIOError: pass
PY
cat > "$BASE/client.py" <<'PY'
import socket, sys, time
kind, source, target, port, number, pause = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5]), float(sys.argv[6])
family = socket.AF_INET6 if ":" in target else socket.AF_INET
if kind == "open":  # one connection: does it work, and how fast is the answer?
    s = socket.socket(family); s.settimeout(3); began = time.time()
    try: s.bind((source, 0)); s.connect((target, port)); print("open")
    except TimeoutError: print("silence")
    except OSError: print("refused at once" if time.time() - began < 1 else "refused late")
elif kind == "tcp":  # many connections that stay open
    kept = []
    for i in range(number):
        s = socket.socket(); s.setblocking(False); s.bind((source, 0)); s.connect_ex((target, port)); kept.append(s)
        if pause: time.sleep(pause)
    time.sleep(0.5)
elif kind == "udp":
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind((source, int(sys.argv[7]) if len(sys.argv) > 7 else 0)); s.settimeout(3)
    if len(sys.argv) > 8: s.sendto(b"answer", (target, port)); s.recv(100)  # answered: a connection for the firewall
    for i in range(number): s.sendto(b"x", (target, port))
PY
cat > "$BASE/raw.py" <<'PY'
import socket, struct, sys
# one packet made by hand: raw.py udp|syn|rst <sender> <receiver> <port>
kind, source, target, port = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
ends = socket.inet_aton(source) + socket.inet_aton(target)
def checked(protocol, data, at):  # with the sum that belongs at this place
    body = ends + struct.pack("!BBH", 0, protocol, len(data)) + data
    total = sum(struct.unpack("!%dH" % ((len(body) + 1) // 2), body + b"\0" * (len(body) % 2)))
    while total >> 16: total = (total & 0xFFFF) + (total >> 16)
    return data[:at] + struct.pack("!H", ~total & 0xFFFF) + data[at + 2:]
if kind == "udp": protocol, data = 17, checked(17, struct.pack("!HHHH", 5555, port, 15, 0) + b"by hand", 6)
else: protocol, data = 6, checked(6, struct.pack("!HHIIBBHHH", 5555, port, 1, 0, 5 << 4, {"syn": 2, "rst": 4}[kind], 1000, 0, 0), 16)
s = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_RAW)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
s.sendto(struct.pack("!BBHHHBBH", 0x45, 0, 0, 1, 0, 64, protocol, 0) + ends + data, (target, 0))
PY
python3 "$BASE/server.py" > "$BASE/ready" & SERVER=$!
for _ in {1..50}; do [ -s "$BASE/ready" ] && break; sleep 0.1; done
say_to() { client python3 "$BASE/client.py" "$@"; }
dropped() { nft list counter inet sysfilter "$1" | awk '$1 == "packets" { print $2 }'; } # <counter>

printf '192.0.2.3 a friend\n' > "$BASE/addresses"
load() { firewall_rules "$BASE/addresses" > "$BASE/rules" && nft -f "$BASE/rules"; }
nft add table ip other_program
nft 'add chain ip other_program theirs { type filter hook prerouting priority -100; }'
if ! load; then bad "the rules load"; summary limits; exit 1; fi
ok "the rules load"
load && load
same "loading them again keeps the table of another program, and ours is there once" "1 1" "$(nft list tables | grep -c other_program) $(nft list tables | grep -c sysfilter)"

if [ "${1:-rest}" = open ]; then
  load
  say_to tcp 192.0.2.2 192.0.2.1 443 2300 0.0055 # slower than 200 per second, so only the number of open ones counts
  over=$(dropped tcp_open)
  check "2300 connections that stay open: those above 2048 are dropped and counted ($over)" test "$over" -ge 200
  same "... the limit per second has nothing to do with it" 0 "$(dropped tcp_rate)"
  summary "limits open"
  exit
fi

same "a stranger reaches 443" open "$(say_to open 192.0.2.2 192.0.2.1 443 1 0)"
same "a stranger reaches 80" open "$(say_to open 192.0.2.2 192.0.2.1 80 1 0)"
same "a stranger gets no answer from another port" silence "$(say_to open 192.0.2.2 192.0.2.1 2222 1 0)"
check "... and it is counted" test "$(dropped other)" -gt 0
same "an address from the list reaches another port" open "$(say_to open 192.0.2.3 192.0.2.1 2222 1 0)"
same "the server reaches the outside, and the answer comes back" "refused at once" "$(python3 "$BASE/client.py" open 192.0.2.1 192.0.2.2 9 1 0)"
same "... only the ones that belong to no connection count as broken, nothing as foreign" "0 0" "$(dropped broken) $(dropped foreign)"
same "the server talks to itself over IPv4 and ::1" "open open" "$(python3 "$BASE/client.py" open 127.0.0.1 127.0.0.1 2222 1 0) $(python3 "$BASE/client.py" open ::1 ::1 2222 1 0)"

same "IPv6 from outside gets no answer" silence "$(say_to open 2001:db8::2 2001:db8::1 443 1 0)"
check "... and it is counted" test "$(dropped ipv6)" -gt 0
same "IPv6 to the outside is refused at once, so programs do not wait" "refused at once" "$(python3 "$BASE/client.py" open 2001:db8::1 2001:db8::2 9 1 0)"

# packets made by hand. The first two show that they would arrive
by_hand() { client python3 "$BASE/raw.py" "$@"; sleep 0.3; }
arrived() { grep -c "by hand" "$BASE/ready"; }
remembered() { cat /proc/sys/net/netfilter/nf_conntrack_count; }
# whatever the server sends to its own address: an answer to a forged packet would take this way, over lo. The numbers under /sys/class/net are the ones of the real cards, also in here
nft 'table ip watch { counter answers { }; chain out { type filter hook output priority -300; ip daddr 192.0.2.1 counter name answers; }; }'
answers() { nft list counter ip watch answers | awk '$1 == "packets" { print $2 }'; }
forge() { by_hand udp 192.0.2.1 192.0.2.1 443; by_hand syn 192.0.2.1 192.0.2.1 9; by_hand syn 192.0.2.1 192.0.2.1 443; }
load
by_hand udp 192.0.2.2 192.0.2.1 443
same "a packet made by hand reaches the program behind 443" 1 "$(arrived)"
before=$(dropped other) known=$(remembered)
by_hand syn 192.0.2.2 192.0.2.1 9
same "... and one to a closed port is counted" 1 "$(($(dropped other) - before))"
for list in "192.0.2.3 a friend" "192.0.2.3 a friend"$'\n'"192.0.2.1 this server"; do
  echo "$list" > "$BASE/addresses"; load
  known=$(remembered)
  forge
  same "forged: the sender is the server itself ($(grep -c . "$BASE/addresses") in the list): no program gets it, no answer, no connection is remembered" "1 0 0" "$(arrived) $(answers) $(($(remembered) - known))"
done
echo 1 > /proc/sys/net/ipv4/conf/all/accept_local # the switch of the kernel that is off everywhere: with it they would get in, so the three numbers can notice it
forge
check "... with accept_local a program gets it, and it is answered ($(arrived) $(answers) $(($(remembered) - known)))" test "$(arrived)" = 2 -a "$(answers)" -gt 0 -a "$(remembered)" -gt "$known"
echo 0 > /proc/sys/net/ipv4/conf/all/accept_local
printf '192.0.2.3 a friend\n' > "$BASE/addresses"; load
by_hand udp 192.0.2.2 192.0.2.255 9999
same "a packet to everybody in the network of the provider: counted as foreign, not as a closed port" "1 0 0" "$(dropped foreign) $(dropped broken) $(dropped other)"
by_hand rst 192.0.2.2 192.0.2.1 443
same "the end of a connection that nobody knows: counted as broken" "1 1 0" "$(dropped foreign) $(dropped broken) $(dropped other)"

load
say_to tcp 192.0.2.2 192.0.2.1 443 300 0
same "300 new connections at once: below the limit of 400, nothing dropped" 0 "$(dropped tcp_rate)"
load
say_to tcp 192.0.2.2 192.0.2.1 443 2000 0
check "2000 new connections at once: some are dropped and counted ($(dropped tcp_rate))" test "$(dropped tcp_rate)" -gt 500
load
say_to tcp 192.0.2.3 192.0.2.1 443 2000 0
same "the same from the address list: nothing dropped" "0 0" "$(dropped tcp_rate) $(dropped tcp_open)"

load
say_to udp 192.0.2.2 192.0.2.1 443 300 0
same "300 UDP packets without an answer: below the limit" 0 "$(dropped udp_rate)"
load
say_to udp 192.0.2.2 192.0.2.1 443 3000 0
check "3000 UDP packets without an answer: most are dropped and counted ($(dropped udp_rate))" test "$(dropped udp_rate)" -gt 1500
load
say_to udp 192.0.2.2 192.0.2.1 443 3000 0 0 answered
same "3000 UDP packets of a connection that was answered: nothing dropped" 0 "$(dropped udp_rate)"
load
for port in 17 19 53 123 161 389 1900 3702 11211; do say_to udp 192.0.2.2 192.0.2.1 443 1 0 $port; done
same "UDP from the nine ports of reflected attacks: all dropped and counted" 9 "$(dropped udp_reflected)"

if command -v ping > /dev/null; then
  load
  client ping -q -c 3 -i 0.3 -I 192.0.2.2 192.0.2.1 > "$BASE/ping"
  contains "an ordinary ping gets all answers" "$(cat "$BASE/ping")" " 3 received"
  client ping -q -i 0.002 -W 1 -c 300 -I 192.0.2.2 192.0.2.1 > /dev/null
  check "300 pings at once: most are dropped and counted ($(dropped ping))" test "$(dropped ping)" -gt 200
  load
  client ping -q -i 0.002 -W 1 -c 300 -I 192.0.2.3 192.0.2.1 > "$BASE/ping"
  contains "... from the address list all are answered" "$(cat "$BASE/ping")" " 300 received"
fi

# the checklist while the firewall is on: what is live belongs to the state before the restart
ADDRESSES=$BASE/list RULES=$BASE/live.nft LOG=$BASE/log JOURNAL=$BASE/journal UPDATE=$BASE/no-update
printf '192.0.2.3 home\n192.0.2.4 friend\n' > "$ADDRESSES"; firewall_rules "$ADDRESSES" > "$RULES"; nft -f "$RULES"
printf '#!/bin/sh\nsed -i /friend/d "$1"\n' > "$BASE/editor"; chmod +x "$BASE/editor"
state() { nft list set inet sysfilter allowed; cat "$ADDRESSES" "$RULES"; }
walk() { (face; SESSION="192.0.2.3 5 192.0.2.1 22" EDITOR=$BASE/editor DONE=""; "$@") > /dev/null 2>&1 < /dev/null; }
tick_then_cancel() { menu() { CHOICE=1 TICKS=3; menu() { CHOICE=0; }; }; apply security; } # 0 on the page "what will change", and then on the first one
in_item_7() { menu() { CHOICE=1; }; list_page; }
before=$(state)
walk tick_then_cancel
same "the firewall is on, ticked again and cancelled: live rules, list and file are as before" "$before" "$(state)"
walk in_item_7
lacks "... item 7 changes the live list at once" "$(state)" 192.0.2.4

look() { # <value for the card>: what the script says about IPv6 on a server of its own, whose card has another name than here
  unshare -n bash -c 'source "$1"; set +e; ip link add ens3 type dummy; cd /proc/sys/net/ipv6/conf; echo 1 > all/disable_ipv6; echo 1 > default/disable_ipv6; echo 0 > lo/disable_ipv6; echo "$2" > ens3/disable_ipv6; ipv6_left' _ "$HERE/../node-setup.sh" "$1"
}
same "IPv6 off on a card with any name: nothing to report" "" "$(look 1)"
same "IPv6 on for this card only, still without an address: the script says so. Not its name: that can hold the address of the card" "IPv6 не выключен на одной из сетевых карт" "$(look 0)"

# the page of the counters, with what really was dropped
load; nft delete table ip other_program
say_to tcp 192.0.2.2 192.0.2.1 443 2000 0; say_to open 192.0.2.2 192.0.2.1 2222 1 0 > /dev/null
packets=$(dropped tcp_rate) others=$(dropped other) sum=$(nft list counters table inet sysfilter | awk '$1 == "packets" { n += $2 } END { print n }')
page=$(face; firewall_fault() { :; }; systemctl() { echo 0; }; counters_page)
contains "counters page: the number of the first limit" "$(grep '80/443: чаще' <<< "$page" | tr -d ' ')" "секунду$packets"
contains "counters page: closed ports" "$(grep 'закрытые порты' <<< "$page" | tr -d ' ')" "порты$others"
contains "counters page: the sum" "$(grep Всего <<< "$page" | tr -d ' ')" "Всего$sum"
same "counters page: numbers and sizes are easy to read" "  1 234 567    1,3 МБ|          0       0 Б" "$(amount 1234567 1300000)|$(amount 0 0)"

same "nothing private in the journal" "" "$(leaked "$JOURNAL")"
kill "$SERVER"
summary limits
