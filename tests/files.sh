#!/usr/bin/env bash
# What the script writes, and whether the undo brings back exactly the old files. See server.sh
#   tests/files.sh plain | static | ifupdown | rest     the first three: all combinations of ticks on this kind of server
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2034,SC2046,SC2317 # sourced files; short checks; texts for other shells; variables and stand-ins for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"

PORT=12340 OLD_PORT=22 IPV4="" KERNEL=""

# ---------- every combination of ticks, and the way back ----------

PART=${1:-rest}
for kind in plain static ifupdown; do
  [ "$PART" = $kind ] || continue
  wrong=""
  for mask in {1..15}; do
    server $kind
    items=""
    for i in 0 1 2 3; do if (((mask >> i) & 1)); then items+="${ALL[i]} "; fi; done
    before=$(tree)
    if ! run_once "$items"; then wrong+="[$items: not written] "; continue; fi
    during=$(tree)
    for item in $items; do
      case $item in
        ssh) [ "$(sshd_says port) $(sshd_says passwordauthentication)" = "12340 no" ] && grep -q ',12340' "$PORTS_FILE" || wrong+="[$items: ssh] " ;;
        ipv6) ! grep -rqE '2001:db8|gateway6|inet6|ip -6' /etc/netplan /etc/network && [ -e "$IPV6_FILE" ] || wrong+="[$items: ipv6] " ;;
        firewall) [ -L /etc/systemd/system/sysinit.target.wants/nftables.service ] && grep -q 192.0.2.10 "$RULES" && ! grep -q flush /etc/nftables.conf || wrong+="[$items: firewall] " ;;
        settings) [ "$(grep -c ' = ' "$SYSCTL_FILE") $(grep -c 'pam_limits.so$' /etc/pam.d/common-session) $(grep -c pam_limits /etc/pam.d/common-session-noninteractive)" = "63 1 1" ] && [ -L "$UNITS/multi-user.target.wants/$TUNE" ] && [ -e "$PORTS_FILE" ] || wrong+="[$items: settings] " ;;
      esac
    done
    [ "$during" != "$before" ] || wrong+="[$items: nothing changed] "
    pending || wrong+="[$items: no timer] "
    (undo) || wrong+="[$items: undo failed] "
    [ "$(tree)" = "$before" ] || wrong+="[$items: $(diff <(echo "$before") <(tree) | head -n 3 | paste -sd ' ')] "
    ! pending || wrong+="[$items: timer still enabled] "
  done
  same "15 combinations of ticks on a server of kind '$kind': written, and the undo brings back exactly the old files" "" "$wrong"
done

if [ "$PART" != rest ]; then summary "files $PART"; exit; fi

server static
before=$(tree)
run_once "ssh ipv6 firewall settings"
(undo); (undo)
same "a second undo after the first one does no harm" "$before" "$(tree)"

# ---------- an undo that cannot restore everything ----------

server static
before=$(tree)
run_once "ssh ipv6 firewall settings"
rm "$STATE/last/old/etc/nftables.conf" # one saved file is gone
output=$( (undo) 2>&1); code=$?
same "undo with one path that cannot be restored: it ends with an error, so systemd takes FailureAction" 1 "$code"
contains "... it names the path" "$output" "not restored: /etc/nftables.conf"
same "... all other paths are restored" "$(grep -v /nftables.conf <<< "$before")" "$(tree | grep -v /nftables.conf)"
check "... the timer stays enabled, so it tries again after the restart" pending
check "... it does not claim to be done" test ! -e "$STATE/last/undone"

server static
before=$(tree)
touch "$CALLS.no-timer"
run_once "ssh ipv6"; code=$?
rm "$CALLS.no-timer"
same "timer does not start: nothing is written" "1 $before" "$code $(tree)"

server plain; run_once "ssh settings"
unit=$(cat "$UNITS/$UNDO.service" "$UNITS/$UNDO.timer")
for part in SuccessAction=reboot-force FailureAction=reboot-force TimeoutStartSec=2min OnBootSec=600 DefaultDependencies=no; do contains "units of the undo: $part" "$unit" "$part"; done
if command -v systemd-analyze > /dev/null; then
  same "all units: systemd-analyze verify finds nothing" "" "$(systemd-analyze verify "$UNITS/$UNDO.service" "$UNITS/$UNDO.timer" "$UNITS/$TUNE" 2>&1 | grep node-setup)"
fi

# ---------- when the undo comes ----------

# OnActiveSec= would begin anew at every "systemctl daemon-reload", and any package can bring one. Counted from the start of the server it cannot move
server plain; rm -rf /run/systemd
uptime() { echo "$1 1.00" > "$BASE/uptime"; } # what /proc/uptime says from now on
uptime 5000.25; mount --bind "$BASE/uptime" /proc/uptime
run_once ssh
lacks "undo: its time does not depend on when systemd has looked at the timer" "$(cat "$UNITS/$UNDO.timer" /run/systemd/system/"$UNDO".timer.d/*)" OnActiveSec
same "undo: before the restart it comes 10 minutes after the changes, although the server has run for longer" "[Timer] OnBootSec= OnBootSec=5600" "$(cat /run/systemd/system/"$UNDO".timer.d/*.conf | paste -sd ' ')"
same "undo: ... the page says so" "10 5 0" "$(minutes_left) $(uptime 5310; minutes_left) $(uptime 5601; minutes_left)"
uptime 6000.25; run_once ssh
same "undo: ... a second run in the same start counts from its own changes" 10 "$(minutes_left)"
rm -r /run/systemd # as every restart does it
same "undo: after a restart it comes 10 minutes after the start, and the page says so" "10 8 0" "$(uptime 2.10; minutes_left) $(uptime 130; minutes_left) $(uptime 601; minutes_left)"
umount /proc/uptime; unset -f uptime

# ---------- the names of the cards ----------

card() { # <name> <driver, or "" for one that is no hardware> <address> [its own address, if it is part of a bond]
  mkdir -p "$BASE/net/$1"; echo "$3" > "$BASE/net/$1/address"
  if [ -n "$2" ]; then mkdir "$BASE/net/$1/device"; ln -s "../../../bus/drivers/$2" "$BASE/net/$1/device/driver"; fi
  if [ -n "${4:-}" ]; then mkdir "$BASE/net/$1/bonding_slave"; echo "$4" > "$BASE/net/$1/bonding_slave/perm_hwaddr"; fi
}
card lo "" 00:00:00:00:00:00; card eth0 virtio_net 52:54:00:12:34:56; card eth0.7 "" 52:54:00:12:34:56
card bond0 "" 02:00:00:00:00:01; card enp1s0f0 i40e 02:00:00:00:00:01; card enp1s0f1 i40e 02:00:00:00:00:01 02:00:00:00:00:02
mount --bind "$BASE/net" /sys/class/net
server ifupdown; run_once "ssh firewall settings"
check "names: nothing is written if neither IPv6 nor the kernel was ticked" test ! -e /etc/udev/rules.d/70-local-names.rules
server ifupdown; run_once ipv6; (undo)
names=$(cat /etc/udev/rules.d/70-local-names.rules)
same "names: with IPv6 cloud-init is switched off, so every real card gets a rule with its present name. It stays after the undo" 'enp1s0f0 i40e 02:00:00:00:00:01
enp1s0f1 i40e 02:00:00:00:00:02
eth0 virtio_net 52:54:00:12:34:56' "$(sed -nE 's/^SUBSYSTEM=="net", ACTION=="add", DRIVERS=="(.*)", ATTR\{address\}=="(.*)", NAME="(.*)"$/\3 \1 \2/p' <<< "$names")"
if udevadm verify --help > /dev/null 2>&1; then check "names: udevadm accepts the rules" udevadm verify --resolve-names=never /etc/udev/rules.d/70-local-names.rules; fi
card enp2s0 virtio_net 52:54:00:12:34:56 # the same driver and the same address as eth0
keep_names
same "names: two cards that a rule could not tell apart: neither gets one, the others do" "enp1s0f0 enp1s0f1" "$(sed -nE 's/^SUB.*NAME="(.*)"$/\1/p' "$NAMES_FILE" | paste -sd ' ')"
umount /sys/class/net; unset -f card

server static; run_once ssh
before=$(tree)
output=$(bash "$PROGRAM" undo 2>&1); code=$?
same "'undo' typed by hand does nothing, also while the changes are open" "2 $before" "$code $(tree)"
contains "... it sends to the menu" "$output" "node-setup"
contains "... systemd starts it with another word" "$(cat "$UNITS/$UNDO.service")" "ExecStart=$PROGRAM undo timer"
bash "$PROGRAM" undo timer
check "... and with that word it does its work" test ! -e "$SSH_FILE"

server plain; before=$(tree)
(realtek_rule() { echo rule > "$UDEV_FILE"; }; run_once settings); there=$(cat "$UDEV_FILE"); (undo)
same "the rule for a Realtek card goes with the undo" "rule $before" "$there $(tree)"
echo rule > "$UDEV_FILE"; before=$(tree); run_once settings; (undo)
same "... but stays if it came with the new kernel, before the run" "$before" "$(tree)"

server plain
half() { (ITEMS=$1 PORT=12340 OLD_PORT=22 OTHER=""; menu() { CHOICE=0; }; restart_page > /dev/null; echo "$PORT"); }
same "a port typed on a page that was not finished does not count, a finished one does" "22 12340" "$(half settings) $(half "settings ssh")"

# ---------- SSH, netplan, firewall ----------

server static
PORT=22; write_ssh
same "SSH: other ports and the permission for passwords are switched off everywhere" "22 no no" "$(sshd_says port) $(sshd_says passwordauthentication) $(sshd_says kbdinteractiveauthentication)"
PORT=12340; write_ssh
same "SSH: writing it a second time leaves one port" "12340" "$(sshd_says port)"
RESERVED=/proc/sys/net/ipv4/ip_local_reserved_ports
echo 45000-45002 > $RESERVED # the provider has reserved some
PORT=45003; write_ssh
same "SSH: its port, the ones of this script and what was reserved before are reserved" "net.ipv4.ip_local_reserved_ports = 1080,3090,9443,10899,45003,45000-45002" "$(cat "$PORTS_FILE")"
cut -d ' ' -f 3 "$PORTS_FILE" > $RESERVED
same "SSH: ... the kernel accepts the list" "1080,3090,9443,10899,45000-45003" "$(cat $RESERVED)"
lacks "SSH: ... reading it back finds nothing missing" "$(settings_wrong)" reserved
echo > $RESERVED
contains "SSH: ... or what is missing" "$(settings_wrong)" reserved
PORT=notaport; try write_ssh; same "SSH: a port that sshd does not accept is noticed before the restart" 1 "$RC"

if command -v netplan > /dev/null; then
  v4() { cat "$1"/run/systemd/network/*.network | grep -E '^(Address|Gateway|DNS|DHCP|Destination|Name|PermanentMACAddress|MACAddress|Label)=' | grep -vE '^(Address|Gateway|DNS|Destination)=.*:' | sed 's/^DHCP=yes/DHCP=ipv4/' | sort; }
  for example in "$HERE"/netplan/*.yaml; do
    name=$(basename "$example" .yaml) old=$BASE/$(basename "$example" .yaml)-old new=$BASE/$(basename "$example" .yaml)-new
    for root in "$old" "$new"; do mkdir -p "$root/etc/netplan"; install -m 600 "$example" "$root/etc/netplan/50.yaml"; done
    netplan generate --root-dir "$old" 2>> "$LOG" || bad "netplan '$name': the example itself is wrong"
    no_ipv6 "$new/etc/netplan/50.yaml"
    if netplan generate --root-dir "$new" 2>> "$LOG"; then
      cards=$(find "$new/run/systemd/network" -name '*.network' | wc -l) text=$(cat "$new"/run/systemd/network/*.network)
      same "netplan '$name': everything of IPv4 is as before" "$(v4 "$old")" "$(v4 "$new")"
      same "netplan '$name': no IPv6 address, route or name server" "" "$(grep -E '^(Address|Gateway|DNS|Destination)=.*:' <<< "$text")"
      same "netplan '$name': every card without link-local address and router messages" "$cards $cards" "$(grep -c '^LinkLocalAddressing=no' <<< "$text") $(grep -c '^IPv6AcceptRA=no' <<< "$text")"
    else bad "netplan '$name': the result is refused" "$(tail -n 3 "$LOG")"; fi
    same "netplan '$name': rights of the file stay" 600 "$(stat -c %a "$new/etc/netplan/50.yaml")"
  done
else echo "SKIP  netplan is not installed here"; fi

firewall_rules /etc/node-setup/addresses > "$BASE/rules"
check "firewall: nft accepts the rules" nft -c -f "$BASE/rules"
same "firewall: both addresses are in the set, once each" "192.0.2.10,198.51.100.7" "$(sed -n 's/.*elements = { \(.*\) }; }/\1/p' "$BASE/rules")"

list() { printf '%b' "$1" > "$BASE/list"; list_fault "$BASE/list"; }
SESSION="198.51.100.7 50000 192.0.2.10 22"
same "white list: comments and empty lines are fine" "" "$(list '# x\n\n198.51.100.7 home\n192.0.2.10 server-1\n')"
same "white list: a last line without line end counts" "" "$(list '192.0.2.10 server-1\n198.51.100.7 home')"
same "white list: a name can have spaces, Russian letters and a #, or be missing" "" "$(list '198.51.100.7\n192.0.2.10  Панель,  Германия #2\n192.0.2.11 x y z\n')"
same "white list: ... and only the addresses count" "192.0.2.10 192.0.2.11 198.51.100.7" "$(listed "$BASE/list" | paste -sd ' ')"
contains "white list: the old order is refused, with the line" "$(list '198.51.100.7 home\nПанель 192.0.2.10\n')" "строка 2: сначала адрес IPv4, потом название, а там «Панель 192.0.2.10»"
contains "white list: a name that is an address is refused" "$(list '198.51.100.7 home\n192.0.2.10 192.0.2.11\n')" "строка 2"
contains "white list: 256 is refused" "$(list '198.51.100.7 home\n192.0.2.256 x\n')" "строка 2"
contains "white list: a domain name is refused" "$(list '198.51.100.7 home\nexample.com x\n')" "строка 2"
contains "white list: a network is refused" "$(list '198.51.100.7 home\n192.0.2.0/24 x\n')" "строка 2"
contains "white list: IPv6 is refused" "$(list '198.51.100.7 home\n2001:db8::1 x\n')" "строка 2"
contains "white list: without the present address it is refused" "$(list '192.0.2.10 server-1\n')" "198.51.100.7"
contains "white list: an empty one is refused" "$(list '# nobody\n')" "ни одного"

# the lines that the script writes itself
edited() { # <own address> [edit]: the list as the editor shows it and as it stays. SENT: what "ip route get" says
  (ip() { [ -z "$OWN" ] || echo "1.1.1.1 via 192.0.2.1 dev eth0 src $OWN uid 0"; }; hostname() { echo server-9; }; OWN=$1 EDITOR=${2:-true}; edit_list > /dev/null; grep -vE '^# (Вайт|С этих|Список)' "$ADDRESSES")
}
rm "$ADDRESSES"; today=$(date +%d.%m.%Y) first=$(edited 203.0.113.5)
[[ $first == *"$today"* ]] || today=$(date +%d.%m.%Y) # midnight came in between
same "white list: a new one begins with the login and the address of the server" "# 192.0.2.10 Панель, Германия
198.51.100.7 Вход по SSH $today
203.0.113.5 Сервер server-9, собственный адрес" "$first"
same "white list: ... opened again, nothing comes twice" 2 "$(edited 203.0.113.5 | grep -vc '^#')"
sed -i 's/^203.0.113.5 .*/203.0.113.5 под другим именем/' "$ADDRESSES"
same "white list: ... also under another name" 2 "$(edited 203.0.113.5 | grep -vc '^#')"
printf '#!/bin/sh\nsed -i /203.0.113.5/d "$1"\n' > "$BASE/bin/without-own"; chmod +x "$BASE/bin/without-own"
same "white list: the address of the server deleted by the user: accepted" "198.51.100.7" "$(edited 203.0.113.5 without-own | awk '!/^#/ { print $1 }')"
same "white list: ... and offered again the next time" 2 "$(edited 203.0.113.5 | grep -vc '^#')"
for address in 10.0.0.5 172.20.1.1 192.168.1.5 100.64.0.9 169.254.1.1; do
  rm "$ADDRESSES"; edited $address > /dev/null
  same "white list: behind NAT ($address): no line, one comment that advises against it" "0 1" "$(grep -c "^$address" "$ADDRESSES") $(edited $address > /dev/null; grep -c 'за NAT.*вписывать его нельзя' "$ADDRESSES")"
done
rm "$ADDRESSES"; edited "" > /dev/null
same "white list: no route: it says so" 1 "$(grep -c '^# Собственный адрес не найден' "$ADDRESSES")"
printf '198.51.100.7 home\r\n192.0.2.10 server-1' > "$ADDRESSES"
same "white list: line ends of Windows and none at the end" "198.51.100.7 home|192.0.2.10 server-1|203.0.113.5 Сервер server-9, собственный адрес" "$(edited 203.0.113.5 | paste -sd '|')"

# ---------- IPv6: the four states ----------

server static
ip link add ens3 type dummy; ip link set ens3 up
for _ in {1..30}; do [ -z "$(ip -6 -o addr show dev ens3 scope link)" ] || break; sleep 0.1; done
same "IPv6: on, but nothing from the provider" "▲ включён, адреса от провайдера нет" "$(ipv6_now)"
ip addr add fd00::10/64 dev ens3
same "IPv6: ... a private address is not one from the provider" "▲ включён, адреса от провайдера нет" "$(ipv6_now)"
ip addr add 2001:db8:1::10/64 dev ens3
same "IPv6: on, with an address" "▲ включён, адрес есть" "$(ipv6_now)"
ways() { ip route flush dev ens3; ip route add 192.0.2.0/24 dev ens3; ip route add default via 192.0.2.1 dev ens3 metric "$1"; ip route add default via 192.0.2.2 dev ens3 metric "$2"; ip route add 10.9.0.0/24 dev ens3; }
noticed() { check "IPv4: $1 is noticed" test "$IPV4" != "$(ipv4)"; }
ip addr add 192.0.2.10/24 dev ens3; ways 10 20; IPV4=$(ipv4) route=$(default_route)
ip link set ens3 carrier off; for _ in {1..50}; do [[ $(ip route) != *linkdown* ]] || break; sleep 0.1; done; noticed "a card without a link"; check "IPv4: ... also before the restart of an update" test "$route" != "$(default_route)"; ip link set ens3 carrier on
ways 20 10; noticed "another gateway that comes first"
ways 10 20; ip route del 10.9.0.0/24; noticed "a lost network without a gateway"
ways 10 20; same "IPv4: ... and nothing else" "$IPV4" "$(ipv4)"; ip route flush dev ens3; ip addr del 192.0.2.10/24 dev ens3
for card in all default ens3; do echo 1 > /proc/sys/net/ipv6/conf/$card/disable_ipv6; done
same "IPv6: switched off" "● выключен" "$(ipv6_now)"
ip link del ens3
(
  ipv6_here() { false; }
  ip() { if [ "$1" = -6 ]; then echo "Error: ipv6 is disabled" >&2; return 1; fi; command ip "$@"; }
  same "IPv6: not in the kernel" "● нет: выключен в самом ядре" "$(ipv6_now)"
  same "IPv6: ... its two settings are not counted" "62" "$(wanted | wc -l)"
  IPV4=$(ipv4)
  same "IPv6: ... the check after the restart finds no fault in it" "" "$(timeout() { :; }; ipv6_fault)"
  run_once ipv6
  check "IPv6: ... the item still writes its files, in case somebody takes the option away" test -e "$IPV6_FILE"
  lacks "IPv6: ... also the ones of the network" "$(cat /etc/netplan/*.yaml)" 2001:db8
  echo "$PASSED $FAILED" > "$BASE/count"
)
read -r PASSED FAILED < "$BASE/count"

for example in static cloud-init; do
  cp "$HERE/ifupdown/$example" "$BASE/interfaces"; no_ipv6_ifupdown "$BASE/interfaces" "$BASE/not-there"
  same "ifupdown '$example': only IPv6 is gone" "" "$(diff "$HERE/ifupdown/$example-after" "$BASE/interfaces")"
done

# ---------- "keep": only after a real restart, and only when it is finished ----------

SESSION="198.51.100.7 50000 192.0.2.10 22"
page() { (menu() { printf '%s\n' "$@"; CHOICE=9; }; confirm_page) 2>&1; } # its words. The server of this test has not restarted since arm
restarted() { sed -i 's/^BOOT=.*/BOOT=another/' "$STATE/last/run.conf"; }

server plain; PORT=22 OLD_PORT=22; run_once settings
text=$(page)
lacks "keep: not offered before the server has restarted" "$text" "Оставить всё"
contains "keep: ... it says why" "$text" "ещё не перезагрузился"
restarted
touch "$CALLS.starting"; text=$(page); rm "$CALLS.starting"
lacks "keep: not offered while the server is still starting" "$text" "Оставить всё"
contains "keep: ... it says so" "$text" "Сервер ещё запускается"
contains "keep: ... and names the job it waits for" "$text" "▲ ждёт node-setup-tune.service"
contains "keep: ... 'go back' is offered all the same" "$text" "Вернуть как было"
text=$(page)
contains "keep: settings that this server refuses are named" "$text" "▲ не действует: net."
contains "keep: ... and do not stand in the way" "$text" "1|Оставить всё"
rm "$UNITS/multi-user.target.wants/$TUNE"
contains "keep: a tuning of the card that has ended with a refusal does not stand in the way either" "$(page)" "1|Оставить всё"
contains "keep: ... it is named" "$(page)" "настройка сетевой карты"
server plain; run_once "settings firewall"; restarted
lacks "keep: a firewall that is not in effect does" "$(page)" "Оставить всё"

server static; run_once "ssh settings"; restarted
touch "$CALLS.undoing"; try keep > /dev/null; rm "$CALLS.undoing"
same "keep: too late, the undo has begun: an error, and the undo keeps its timer for the next try" "1 yes" "$RC $(if pending; then echo yes; fi)"
try keep > /dev/null
if pending; then (undo); fi
check "keep: in time: the new files stay, and an undo that starts after it changes nothing" test -e "$SSH_FILE"
(undo) > /dev/null
check "keep: ..." test -e "$SSH_FILE"

# ---------- names that land on the server ----------

server static
PORT=12340; run_once "ssh ipv6 firewall settings"
DOMAIN=example.com; write_caddy own "$BASE/old"; place_caddy; cp /opt/caddy/Caddyfile /opt/caddy/Caddyfile.own; write_caddy ready "$BASE/old"; place_caddy
words='vpn|proxy|xray|bypass'
same "neutral: no such word in names and contents of the written files" "" "$(for path in $(paths) "$UNITS/$UNDO".* /opt/caddy/{.env,*}; do [ -f "$path" ] && { echo "$path"; cat "$path"; }; done | grep -iE "$words" | grep -vE '^[[:space:]]*(reverse_proxy 127|proxy_protocol \{)')"
same "neutral: no such word in the comments of the script" "" "$(grep -oE '(^|[[:space:]])# .*' /usr/local/sbin/node-setup | grep -iE "$words")"

same "nothing private in the journal" "" "$(leaked "$JOURNAL")"

summary files
