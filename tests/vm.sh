#!/usr/bin/env bash
# The whole way on a real server in a virtual machine: the menu through a real SSH login, real restarts, GRUB, systemd and kernels.
#   tests/vm.sh <folder for the results> <system> <scenario> [ifupdown, or another size of the memory in GB]
# Systems: ubuntu-22.04, ubuntu-24.04, ubuntu-26.04, debian-12, debian-13. With "ifupdown" Debian has its network in /etc/network, not in netplan
# "Everything" always means: both pages, one restart, one "keep". Scenarios, each on a new machine:
#   keep       everything, kept. Then two more restarts, Docker, a restart of nftables, a stranger from outside, an update with two containers, the report
#   undo       everything, not kept, with a reset in between: the timer brings back exactly the old state, and only once. New kernel and swap file stay
#   goback     SSH and firewall, "go back". Then one after the other, each kept: IPv6 with the settings, the firewall alone, SSH alone
#   interrupt  a new kernel with a damaged start file is removed, and one that a file of the provider does not let start. The server refuses the restart: no "keep". The card is still being tuned: no "keep" yet
#   repeat     the undo hangs, then cannot restore one path: the server restarts all the same, and the next try succeeds
#   nonet      the changed server has no network: nobody can log in, the timer still brings back the old state
#   items      self-steal (which brings Docker), tunnel (with a stand-in for its installer), device registration without a node. A new version of the script: announced, opened, and the way back
#   site       item 5 with a stand-in for Let's Encrypt: both ways, another site, another domain, a server with 1.0. Everything that can go wrong or be cut
#              off on the way: the old site is back
#   noipv6     a kernel that was started without IPv6: everything, kept
#   blocked    Docker's sites are closed: packages and images come from the mirrors. Then they are open again: back to Docker
#   check      live-check.sh, started like a user does it: on a new server, before "keep", on the finished server, while an update runs,
#              after it was refused, after it has ended, and on a damaged server
#   size       everything, kept, one more restart: for machines of another size. With 1 GB, zram is there but cannot be switched on
#   update     all packages of a new server, with planted ones. The list changes while its page is open: nothing is installed. Then the connection is cut in the
#              middle: it ends by itself, restarts, and all is as before. Then an installation that was cut off and lacks two packages
#   stuck      the client stands still, then a package changes the port of SSH: no restart, also at the second try. Port put back: it ends well
#   cut        a reset in the middle of the installation. The next login says so, "continue" ends well
#   kernel     a server with an older one of the new kernels gets the present one. The older one, chosen in the menu of GRUB by keyboard. A damaged start file: no restart
# Needs /dev/kvm, qemu-system-x86, qemu-utils, cloud-image-utils, tmux. Nothing here is secret: the machine lives only for this test.
# shellcheck disable=SC2016,SC2086 # $ in single quotes is for the machine, and the ports are plain numbers
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/lib.sh"
OUT=$(realpath -m "$1") SYSTEM=$2 SCENARIO=$3 WITH=${4:-} PAGES=0 SCREEN=""
CPUS=2 CARD=virtio-net-pci MACHINE=pc PORT=12340 SOCKET=inactive # does ssh.socket start SSH?
UBUNTU=https://cloud-images.ubuntu.com DEBIAN=https://cloud.debian.org/images/cloud
case $SYSTEM in
  ubuntu-22.04) IMAGE=$UBUNTU/jammy/current/jammy-server-cloudimg-amd64.img SIZE=2 PORT=45000 ;; # a port in the range of outgoing connections
  ubuntu-24.04) IMAGE=$UBUNTU/noble/current/noble-server-cloudimg-amd64.img SIZE=2 SOCKET=active ;;
  ubuntu-26.04) IMAGE=$UBUNTU/resolute/current/resolute-server-cloudimg-amd64.img SIZE=6 SOCKET=active CARD=e1000e MACHINE=q35 ;; # an Intel card
  debian-12) IMAGE=$DEBIAN/bookworm/latest/debian-12-genericcloud-amd64.qcow2 SIZE=12 CPUS=4 ;;
  debian-13) IMAGE=$DEBIAN/trixie/latest/debian-13-generic-amd64.qcow2 SIZE=1 CPUS=1 ;;
  *) echo "unknown system: $SYSTEM"; exit 2 ;;
esac
if [[ $WITH =~ ^[0-9]+$ ]]; then SIZE=$WITH; fi
mkdir -p "$OUT"
WORK=$(mktemp -d)
OLD=2222 NEW=2223 WEB=2280 # ports of this computer that lead to 22, $PORT and 8080 of the machine
SSH=(ssh -i "$WORK/key" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=5 -o ServerAliveCountMax=3)

# ---------- the machine ----------

create() { # <dhcp or static>
  local sums=SHA256SUMS sum=sha256sum name=${IMAGE##*/}
  if [[ $SYSTEM == debian* ]]; then sums=SHA512SUMS sum=sha512sum; fi
  if ! curl -fsSL --retry 5 --retry-all-errors -o "$WORK/$name" "$IMAGE" || ! (cd "$WORK" && curl -fsSL --retry 5 --retry-all-errors "${IMAGE%/*}/$sums" | grep -E "[ *]$name\$" | $sum -c -); then bad "the image of $SYSTEM"; exit 1; fi
  qemu-img create -q -f qcow2 -b "$WORK/$name" -F qcow2 "$WORK/disk" 16G
  ssh-keygen -q -t ed25519 -N '' -f "$WORK/key"
  cat > "$WORK/user" <<YAML
#cloud-config
hostname: server-1
disable_root: false
ssh_pwauth: true
users:
  - name: root
    ssh_authorized_keys: ["$(cat "$WORK/key.pub")"]
YAML
  if [ "$1" = static ]; then cat > "$WORK/network" <<'YAML'
version: 2
ethernets:
  eth0:
    match: {macaddress: "52:54:00:12:34:56"}
    set-name: eth0
    addresses: [10.0.2.15/24, "2001:db8:1::10/64"]
    routes: [{to: default, via: 10.0.2.2}, {to: default, via: "2001:db8:1::1"}]
    nameservers: {addresses: [10.0.2.3, "2001:db8:1::53"]}
YAML
  else printf 'version: 2\nethernets:\n  any: {match: {macaddress: "52:54:00:12:34:56"}, dhcp4: true, dhcp6: true}\n' > "$WORK/network"; fi
  cloud-localds --network-config="$WORK/network" "$WORK/seed" "$WORK/user"
  qemu-system-x86_64 -machine $MACHINE -enable-kvm -cpu host -smp $CPUS -m ${SIZE}G -display none -daemonize -pidfile "$WORK/pid" \
    -drive "file=$WORK/disk,if=virtio" -drive "file=$WORK/seed,if=virtio,format=raw,readonly=on" \
    -netdev "user,id=n,ipv6=off,hostfwd=tcp:127.0.0.1:$OLD-:22,hostfwd=tcp:127.0.0.1:$NEW-:$PORT,hostfwd=tcp:127.0.0.1:$WEB-:8080" \
    -device $CARD,netdev=n,mac=52:54:00:12:34:56 -serial "file:$OUT/console.txt" -monitor "unix:$WORK/monitor,server=on,wait=off" || exit 1
  wait_boot $OLD none 300 || { bad "the machine starts" "$(tail -n 5 "$OUT/console.txt")"; finish; }
  # these would lock apt or, like the last one (Debian 13), switch themselves off some time later: then "as before" finds a difference that is not ours
  LIMIT=300 vm $OLD 'cloud-init status --wait > /dev/null; for unit in unattended-upgrades.service apt-daily.timer apt-daily-upgrade.timer apt-listchanges.timer; do systemctl disable -q --now $unit; done'
  # Ubuntu 26.04, now and then: its start file has asked for an address before cloud-init has written the file. The README asks for this restart too
  if [ "$1" = static ] && [[ $(vm $OLD 'ip -4 route show default') == *"proto dhcp"* ]]; then restart_machine $OLD "the first start ran on DHCP, not on the network file: one restart first"; fi
  if [ "$WITH" = ifupdown ]; then ifupdown; fi
  put "$HERE/../node-setup.sh" /usr/local/sbin/node-setup 755
  booted $OLD
}

ifupdown() { # as many providers deliver Debian: no netplan, the network in /etc/network, with IPv6
  # Harder than theirs: they have a udev rule for the name of the card. Here it is eth0 only because cloud-init renames it at every start,
  # and the new kernel calls it other0, as newer drivers do it with real cards
  LIMIT=300 vm $OLD 'card=$(ip -4 route show default | sed -E "s/.* dev ([^ ]+).*/\1/"); apt-get update -q; DEBIAN_FRONTEND=noninteractive apt-get install -y -q ifupdown
    rm -f /etc/netplan/*.yaml /etc/resolv.conf; echo "nameserver 10.0.2.3" > /etc/resolv.conf; systemctl disable systemd-networkd systemd-networkd-wait-online systemd-resolved; systemctl enable networking
    printf "source /etc/network/interfaces.d/*\n\nauto lo\niface lo inet loopback\n" > /etc/network/interfaces
    printf "auto $card\niface $card inet static\n    address 10.0.2.15/24\n    gateway 10.0.2.2\n\niface $card inet6 static\n    address 2001:db8:1::10/64\n    gateway 2001:db8:1::1\n    up ip -6 route add 2001:db8:2::/48 via 2001:db8:1::2\n" > /etc/network/interfaces.d/50-cloud-init
    printf "[Match]\nDriver=virtio_net\nKernelVersion=*xanmod*\n[Link]\nName=other0\n" > /etc/systemd/network/50-test.link' > "$OUT/ifupdown.txt"
  restart_machine $OLD "Debian with ifupdown starts"
  same "... its network comes from /etc/network, with IPv6" "active 1" "$(vm $OLD 'systemctl is-active networking; ip -6 addr | grep -c 2001:db8:1::10' | paste -sd ' ')"
}

vm() { local port=$1; shift; timeout "${LIMIT:-120}" "${SSH[@]}" -p "$port" root@127.0.0.1 "$@" 2>> "$OUT/ssh-errors.txt" < /dev/null; } # <port> <command>
put() { timeout 60 "${SSH[@]}" -p "${4:-$OLD}" root@127.0.0.1 "cat > $2 && chmod $3 $2" < "$1"; }                                          # <file> <path> <rights> [port]
monitor() { python3 -c 'import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1])
for line in sys.argv[2:]: s.send(line.encode() + b"\n"); time.sleep(0.4)' "$WORK/monitor" "$@"; } # <command> ...: to the machine itself
reset() { monitor system_reset; } # like the button at the provider
boot_id() { vm "$1" cat /proc/sys/kernel/random/boot_id; }
wait_boot() { # <port> <boot id of before> <seconds>: until a login works after a new start
  local end=$((EPOCHSECONDS + $3)) id
  while [ "$EPOCHSECONDS" -lt "$end" ]; do id=$(LIMIT=10 boot_id "$1"); if [ -n "$id" ] && [ "$id" != "$2" ]; then return 0; fi; sleep 2; done
  return 1
}
restart_machine() { # <port> <name>: without the menu
  local id answer
  id=$(boot_id "$1"); answer=$(vm "$1" 'systemctl reboot 2>&1')
  if [[ $answer == *failed* ]]; then bad "$2" "refused: $answer, $(vm "$1" 'systemd-inhibit --list --no-pager --no-legend')"; finish; fi
  if wait_boot "$1" "$id" 300; then ok "$2"; else bad "$2" "$(tail -n 3 "$OUT/console.txt")"; finish; fi
}
booted() { LIMIT=180 vm "$1" 'systemctl is-system-running --wait' > /dev/null; } # <port>: waits until the start has ended, with every service. The first login works some seconds before that
started() { vm "$1" 'date -d "$(uptime -s)" +%s'; } # <port>: when the machine has started
wait_for() { local end=$((EPOCHSECONDS + $1)); shift; until "$@"; do [ "$EPOCHSECONDS" -lt "$end" ] || return 1; sleep 3; done; } # <seconds> <command> ...
script() { local port=$1; shift; vm "$port" "source /usr/local/sbin/node-setup; set +e; $*"; } # <port> <function> ...: what the script itself says

state() { # <port>: everything that an undo has to bring back. Not the swap file, see swap, and not the file that keeps the names of the cards
  vm "$1" 'ss -Hltn | awk "{print \"listens\", \$4}" | sort -u; ip -br addr | awk "{\$1=\$1; print}"; ip route; ip -6 route; uname -r | sed "s/^/kernel /"
    systemctl list-unit-files --state=enabled --no-legend | awk "!/^snap/ {print \"enabled\", \$1}"; nft list ruleset 2> /dev/null; sshd -T | sort
    sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc net.core.rmem_max net.core.somaxconn net.ipv4.tcp_rmem net.ipv4.conf.all.accept_redirects net.ipv6.conf.all.disable_ipv6 vm.swappiness kernel.panic | sed "s/^/kernel /"
    cd /etc; find ssh netplan network sysctl.d modules-load.d nftables* cloud security pam.d udev/rules.d systemd ! -name "node-setup-undo.*" ! -name 70-local-names.rules ! -name "*snap*" \( -type f -exec sha256sum {} + -o -type l -printf "link %p %l\n" \) 2> /dev/null | sort -k 2'
}

swap() { vm "$1" 'swapon --noheadings --show=NAME; grep -c swapfile-node-setup /etc/fstab; ls /swapfile-node-setup*' 2> /dev/null | paste -sd ' '; } # <port>: in use, lines in /etc/fstab, files
swap_stays() { if [[ $(swap $1) == /swapfile* ]]; then echo "/swapfile-node-setup 1 /swapfile-node-setup"; else echo 0; fi; } # <port>: what will be there after an undo. zram goes, a file stays

# ---------- the menu ----------

menu() { tmux kill-server 2> /dev/null; sleep 1; tmux new-session -d -x 110 -y 50 "${SSH[*]} -tt -p $1 root@127.0.0.1 '${2:-} node-setup'; echo ENDED; sleep 3000"; } # <port> [variables or sudo]
see() { # <seconds> <text> [other text]: waits until one of them stands on the screen
  local end=$((EPOCHSECONDS + $1))
  while [ "$EPOCHSECONDS" -le "$end" ]; do
    SCREEN=$(tmux capture-pane -p)
    if [[ $SCREEN == *"$2"* || $SCREEN == *"${3:-$2}"* ]]; then return 0; fi
    sleep 0.5
  done
  return 1
}
keys() { sleep 0.5; tmux send-keys "$@"; }
page() { PAGES=$((PAGES + 1)); tmux capture-pane -p > "$OUT/page-$(printf %02d $PAGES)-$1.txt"; } # <name>: a picture of the screen
appears() { # <name> <seconds> <text> [text of a failure, which ends the waiting]
  see "$2" "$3" "${4:-$3}"
  if [[ $SCREEN == *"$3"* ]]; then ok "$1"; else bad "$1" "$SCREEN"; fi
  page "$(tr -cs 'a-zA-Z0-9\n' '-' <<< "$1" | cut -c1-60)"
}

tick() { # <page:ticks> <key that opens it>: s = security, o = optimization, then the numbers, or a = all
  local ticks=${1#*:} i
  keys "$2"; keys Enter
  if [[ $1 == s* ]]; then appears "security" 30 "3. Firewall (nftables)"; else appears "optimization" 30 "2. Новое ядро"; fi
  see 30 "0. Назад"
  for ((i = 0; i < ${#ticks}; i++)); do keys "${ticks:i:1}"; [ "${ticks:i:1}" = a ] || keys Space; done
  sleep 1; page ticked
  keys Enter
}

changes() { appears "what will change" 60 "Что изменится"; see 30 "0. Назад"; keys Enter; } # the page after the ticks, and "Применить"

checklist() { # <port> <"" or variables> <page:ticks> [<page:ticks>]: from the login to the page before the restart. s1 and sa change the port to $PORT
  local port=$1 part key=""
  menu "$port" "${2:-EDITOR=true}"
  appears "main page" 60 "0. Выход"
  for part in "${@:3}"; do
    if [ -n "$key" ]; then key=2; elif [[ $part == s* ]]; then key=2; else key=3; fi # the second page joins from the page before the restart
    tick "$part" $key
    if [[ $part == s:*[1a]* ]]; then see 30 "Порт SSH ["; keys $PORT Enter; fi
    if [ "$2" = "TERM=xterm" ]; then appears "white list in the real editor, with the address of the login" 30 "10.0.2.2 Вход по SSH"; keys C-x; fi
    changes
    see 900 "0. Отмена" "Нажми Enter"
    if [[ $SCREEN == *"Нажми Enter"* ]]; then bad "preparation" "$SCREEN"; vm "$port" 'tail -n 40 /var/log/node-setup.log' > "$OUT/preparation-failed.txt"; keys Enter; fi
    appears "page before the restart" 60 "0. Отмена"
  done
}

restart() { # <port now> <port afterwards>: "Restart now", and a new login. The connection breaks off by itself
  local id
  id=$(boot_id "$1")
  keys 1 Enter
  if wait_boot "$2" "$id" 300; then ok "restart, and a login works again on the expected port"; else bad "restart, and a login works again on the expected port" "$(tail -n 3 "$OUT/console.txt")"; finish; fi
}

question() { # <port> [the only line with a ▲]: the page after the restart. The server may still be starting, so it asks again for up to four minutes
  local marks=0 _
  [ -z "${2:-}" ] || marks=1
  menu "$1"
  see 90 "НЕ ПОДТВЕРЖДЕНО"
  for _ in {1..24}; do see 30 "Оставить всё" "Проверить ещё раз"; [[ $SCREEN == *"Проверить ещё раз"* ]] || break; page not-ok-yet; sleep 7; keys Enter; sleep 3; done
  appears "after the restart only the question whether to keep" 5 "1. Оставить всё"
  same "... every line is ok${2:+, except the expected one}" "0 $marks" "$(grep -c "  ✘" <<< "$SCREEN") $(grep -c "  ▲" <<< "$SCREEN")" # two spaces: only the list, not the title and the explanation
  if [ -n "${2:-}" ]; then contains "... it says what" "$SCREEN" "$2"; fi
}

kept() { keys Enter; appears "keep" 120 "Готово."; same "... the timer is off" "disabled inactive" "$(timer "$1")"; keys Enter; appears "main page afterwards" 60 "0. Выход"; } # <port>
timer() { vm "$1" 'systemctl is-enabled node-setup-undo.timer; systemctl is-active node-setup-undo.timer' | paste -sd ' '; }                                            # <port>

due() { vm "$1" "${2:-true}; systemctl show -P NextElapseUSecMonotonic node-setup-undo.timer"; } # <port> [command before]: when systemd will start the undo, counted from the start of the machine

card() { vm $NEW 'card=$(ip -4 route show default | sed -E "s/.* dev ([^ ]+).*/\1/"); echo "$card $(udevadm info -q property "/sys/class/net/$card" | sed -n "s|^ID_NET_LINK_FILE=.*/||p")"'; } # its name, and the file by which systemd would name it

undone_by_timer() { # <port with a login now or ""> <port afterwards> <start of the machine before>: the restart comes 10 minutes after that start
  local after id=none
  [ -z "$1" ] || id=$(boot_id "$1")
  if wait_boot "$2" "$id" 960; then
    after=$(($(started "$2") - $3))
    if [ "$after" -ge 595 ] && [ "$after" -le 780 ]; then ok "the timer brings back the old state by itself ($after seconds after the start)"; else bad "the timer brings back the old state by itself" "$after seconds after the start"; fi
  else bad "the timer brings back the old state by itself" "no login on the old port. $(tail -n 3 "$OUT/console.txt")"; finish; fi
}

as_before() { # <name> <old or new: the kernel> <what swap has to say>. With another kernel the lines that depend on it do not count
  local without="^$"
  [ "$2" = old ] || without="^kernel "
  # what comes with packages stays, like the packages: this file, and with gnupg links for the logins of users
  grep -q ' nftables.conf$' "$OUT/state-before.txt" || without+="| nftables.conf$"
  without+="|^link systemd/user/[^ ]+ /usr/lib/systemd/user/"
  booted $OLD; sleep 15
  state $OLD > "$OUT/state-after.txt"
  if diff <(grep -vE "$without" "$OUT/state-before.txt") <(grep -vE "$without" "$OUT/state-after.txt") > "$OUT/state-diff.txt"; then ok "$1 ($(wc -l < "$OUT/state-after.txt") lines compared)"; else bad "$1" "$(head -n 12 "$OUT/state-diff.txt")"; fi
  same "... the timer is off" "disabled inactive" "$(timer $OLD)"
  same "... the swap file: $(if [ "$3" = 0 ]; then echo "there was none, and there is none"; else echo "it stays"; fi)" "$3" "$(swap $OLD)"
  if [ "$2" = new ]; then contains "... the new kernel stays" "$(vm $OLD uname -r)" xanmod; else lacks "... the old kernel runs" "$(vm $OLD uname -r)" xanmod; fi
}

in_effect() { # <name> [port that was reserved before]: all of security and optimization, looked at without the script
  local text work ipv6="1 1 1"
  case $CPUS in 1) work="" ;; 2) work=3 ;; 4) work=f ;; esac
  [ "$SCENARIO" != noipv6 ] || ipv6=""
  booted $NEW
  text=$(vm $NEW 'card=$(ip -4 route show default | sed -E "s/.* dev ([^ ]+).*/\1/")
    echo "SSH $(ss -Hltnp | grep "\"sshd\"" | awk "{print \$4}" | sort -u | paste -sd " "), IPv6 $(ip -6 addr | grep inet6 | grep -vc "::1/128") $(ip -6 route | grep -vc " lo ") $(cat /proc/sys/net/ipv6/conf/{all,default,$card}/disable_ipv6 2> /dev/null | paste -sd " ")"
    echo "nftables $(systemctl is-active nftables) $(nft list set inet sysfilter allowed | grep -c 10.0.2.2)"
    echo "settings $(sysctl -n net.ipv4.tcp_congestion_control net.core.somaxconn net.ipv4.tcp_notsent_lowat net.ipv4.ip_local_port_range net.ipv4.ip_local_reserved_ports kernel.panic | tr "\t" " " | paste -sd " ")"
    awk -v now="$(sysctl -n net.netfilter.nf_conntrack_max)" "\$1 == \"MemTotal:\" { n = int(\$2 * 1024 / 8 / 320); if (n > 2000000) n = 2000000; if (n < 262144) n = 262144; fits = (now > n * 0.97 && now < n * 1.03); print \"connections\", fits ? \"fit\" : now \" instead of \" n }" /proc/meminfo # written with the old kernel, and every kernel leaves a little more or less memory
    echo "card $(tc qdisc show dev $card | grep -o "qdisc fq " | sort -u)$(ip -o link show $card | grep -o "qlen 10000"), processors $(sed "s/^[0,]*//" /sys/class/net/$card/queues/rx-0/rps_cpus)"
    echo "files $(ulimit -n) $(systemctl show -P DefaultLimitNOFILE), swap $(swapon --noheadings | wc -l)"')
  same "$1: looked at without the script" "SSH 0.0.0.0:$PORT, IPv6 0 0 $ipv6
nftables active 1
settings bbr 65535 131072 20000 65535 ${2:+$2,}1080,3090,9443,10899,$PORT 10
connections fit
card qdisc fq qlen 10000, processors $work
files 1048576 1048576, swap 1" "$text"
  same "$1: the script finds nothing wrong either" "" "$(script $NEW 'firewall_fault; ipv6_left; settings_fault')"
}

# ---------- an update ----------

plant() { # <package> ...: see planted.sh
  put "$HERE/planted.sh" /root/planted.sh 755
  LIMIT=300 vm $OLD "PORT=$PORT /root/planted.sh $*; echo 'changed by the user' > /etc/planted.conf" > "$OUT/planted.txt"
}
update() { # <port>: from the login to the page of item 1
  wait_for 300 eval "[[ \$(vm $1 systemctl is-system-running) =~ running|degraded ]]"
  menu "$1"; see 60 "0. Выход"
  listed "$1" "update: its page"
}
preview() { tmux capture-pane -p -S - | sed 's/│//g' | awk '/Смотрю, что можно обновить/ { text = "" } { text = text $0 "\n" } END { printf "%s", text }'; } # the last list, also what is above the window. Not the one before it
listed() { # <port> <name>: line 1 opens the page with the list
  keys 1 Enter
  appears "$2" 400 "1. Обновить и перезагрузить"
  SAFE=$(grep -oE 'безопасность: [0-9]+' <<< "$SCREEN") DAY=$(vm "$1" date +%d.%m.%Y)
  vm "$1" 'apt-get -s -o Debug::NoLocking=1 -o APT::Get::Remove=false upgrade --with-new-pkgs' > "$OUT/apt-says.txt"
  check "... the real apt would install something" grep -q '^Inst ' "$OUT/apt-says.txt"
  same "... and each of these packages is on the page, or above it in the window" "" "$(awk '$1 == "Inst" { print $2 }' "$OUT/apt-says.txt" | sort -u | comm -23 - <(preview | awk '{ print $1 }' | sort -u) | paste -sd ' ')"
}
go_on() { # "Продолжить", then the page with the list, and a yes there. If that was only the repair of a broken-off installation: once more
  local _
  for _ in 1 2; do
    see 900 "1. Продолжить"; keys 1 Enter
    see 400 "0. Назад"; page go-on; keys 1 Enter
    [[ $SCREEN == *"1. Закончить прошлую установку"* ]] || return 0
    see 60 "Обновление идёт"
  done
}
versions() { vm $OLD 'dpkg-query -W -f "\${Package} \${Version} \${db:Status-Abbrev}\n"'; }
installing() { if wait_for 1500 vm $OLD test -e /run/planted-slow; then ok "$1"; else bad "$1" "$(tmux capture-pane -p)"; finish; fi; } # <name>: waits for the minute of the slow package
restarted() { # <port> <boot id of before> <name>
  if wait_boot "$1" "$2" 1500; then ok "$3"; else bad "$3" "$(vm "$1" 'cat /run/node-setup-update/steps; tail -n 5 /var/log/node-setup.log')"; finish; fi
}
updated() { # <port> [the only line with a ▲]: the page after the update
  local marks=0 text _
  [ -z "${2:-}" ] || marks=1
  menu "$1"
  for _ in {1..24}; do see 120 "1. Готово" "1. Проверить ещё раз"; [[ $SCREEN == *"Проверить ещё раз"* ]] || break; page not-ok-yet; sleep 7; keys Enter; sleep 3; done
  appears "the page after the update" 30 "✔ Сервер обновлён"
  same "... everything is as before${2:+, except the expected line}" "0 $marks" "$(grep -c "  ✘" <<< "$SCREEN") $(grep -c "  ▲" <<< "$SCREEN")"
  if [ -n "${2:-}" ]; then contains "... it says what" "$SCREEN" "$2"; fi
  contains "... as many for security as the page before has promised" "$SCREEN" "${SAFE:-nothing}"
  same "... no package is half installed" "" "$(vm "$1" 'dpkg --audit')"
  keys 1 Enter
  appears "... the main page has the date" 60 "0. Выход"
  text=$(grep Обновление <<< "$SCREEN")
  [[ $text == *"● $DAY"* ]] || DAY=$(vm "$1" date +%d.%m.%Y) # the work has begun after midnight. If midnight came later, the page still has the day before
  contains "... of the day on which it has begun" "$text" "● $DAY"
}
flat() { tr -s '\n ' ' ' <<< "${SCREEN//│/}"; } # the screen as one line: the frame breaks long sentences

# ---------- live-check.sh ----------

# Each of these can be true for a machine on GitHub, and then the user should see it on a real server too
EXPLAINED="LOOK Ждёт обновления
LOOK Время
LOOK Чтение с диска
LOOK Процессор" # updates since the image was made; no time server answers there; a slow or busy computer under the machine

untouched() { # <port>: everything that live-check.sh has to leave alone. The folders for temporary files too: a file that came and went changes their time
  LIMIT=60 vm "$1" 'find /etc /boot /usr/local /opt /root /tmp /var/tmp /var/backups /var/cache/apt /var/lib/{apt,dpkg,node-setup} /var/log/node-setup.{log,journal} -xdev ! -path "*snap*" ! -path "/root/.cache*" ! -name .bash_history -printf "file %p %M %s %T@ %C@ %l\n" 2> /dev/null | sort
    dpkg-query -W | sed "s/^/package /"; systemctl list-unit-files --no-legend | grep -v snap | sed "s/^/unit /"
    for unit in ssh.service ssh.socket nftables docker node-setup-tune node-setup-undo.timer systemd-networkd networking; do echo "$unit $(systemctl show -P ActiveState $unit) since $(systemctl show -P ActiveEnterTimestampMonotonic $unit)"; done
    { nft -t list ruleset; nft list set inet sysfilter allowed; } 2> /dev/null | sed -E "s/packets [0-9]+ bytes [0-9]+//; s/^/rule /"
    sysctl net.core net.ipv4 net.ipv6 net.netfilter vm 2> /dev/null | grep -v nf_conntrack_count
    ip -br addr; ip route; tc qdisc; awk "{ print \"swap\", \$1, \$3 }" /proc/swaps
    docker ps -aq 2> /dev/null | xargs -r docker inspect -f "container {{.State.Status}} {{.State.StartedAt}} {{.RestartCount}}"'
}

apart() { # <file of untouched>: without what comes from the test and not from live-check.sh, the logins it needs for looking. And without "tls":
  # with OpenSSL of Ubuntu 22.04 the first HTTPS request after a start, of any program, makes the kernel load this module
  grep -vE '^unit session-[0-9]+\.scope ' "$1" | sed -E 's/  +/ /g; /^net\.ipv4\.tcp_available_ulp = /s/ tls$//'
}

settled() { # <port> <file>: "untouched", as soon as nothing else changes the server. What somebody calls for a moment after a start or a login, like systemd-timedated, has folders
  # in /tmp and leaves with them after 30 seconds without work. So no service may be younger than 40 (but the one of the login itself), and two looks, 5 seconds apart, have to be the same.
  # snapd calls this service again five minutes after its own start, whenever that is: so it has to be quiet, until the next restart
  local _
  booted "$1"
  vm "$1" 'systemctl stop snapd.socket snapd.service 2> /dev/null
    youngest() { for unit in $(systemctl list-units --type=service --state=running --no-legend --plain | cut -d" " -f1 | grep -v "^user@"); do
      echo $(($(cut -d. -f1 /proc/uptime) - $(systemctl show -P ActiveEnterTimestampMonotonic $unit) / 1000000)); done | sort -n | head -n 1; }
    while [ "$(youngest)" -lt 40 ]; do sleep 2; done'
  untouched "$1" > "$2"
  for _ in {1..12}; do
    sleep 5; mv "$2" "$2.earlier"; untouched "$1" > "$2"
    if cmp -s <(apart "$2.earlier") <(apart "$2"); then rm "$2.earlier"; break; fi
  done
}

look() { # <name> <port> <every line with BAD or LOOK that has to be there, with ; between them> [busy: something else is changing the server, so nothing is compared]
  local name=$1 port=$2 file=$OUT/live-check-$1.txt marks loaded
  tmux kill-server 2> /dev/null # the shell of the last window writes its history now, not in between
  put "$HERE/../live-check.sh" /root/live-check.sh 644 "$port"
  tmux new-session -d -x 80 -y 50 "${SSH[*]} -tt -p $port root@127.0.0.1"
  see 60 "~#"
  [ -n "${4:-}" ] || settled "$port" "$OUT/untouched-$name-before.txt"
  loaded=$(vm "$port" 'cut -d" " -f1 /proc/modules | sort')
  keys "bash /root/live-check.sh" Enter
  if see 100 "Конец проверки"; then ok "$name: the check comes to its end"; else bad "$name: the check comes to its end" "$SCREEN"; fi
  tmux capture-pane -p -S - | sed -n '/^Проверка сервера/,/^Конец проверки/p' > "$file"
  if [ -z "${4:-}" ]; then
    untouched "$port" > "$OUT/untouched-$name-after.txt"
    same "$name: it has changed nothing ($(wc -l < "$OUT/untouched-$name-after.txt") lines compared)" "" "$(diff <(apart "$OUT/untouched-$name-before.txt") <(apart "$OUT/untouched-$name-after.txt") | head -n 12)"
  fi
  marks=$(sed -nE 's/^(LOOK|BAD) +([^:]+):.*/\1 \2/p' "$file" | sort -u)
  same "$name: it finds what there is to find, and nothing else" "$(tr ';' '\n' <<< "$3" | sort)" "$(grep -vxF "$EXPLAINED" <<< "$marks")"
  same "$name: no address, domain, host name, name of a container or from the white list" "" "$(grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}|([0-9a-fA-F]{1,4}:){3}|server-1|(^|[^[:alnum:]])(extra|web|second|mine0?)([^[:alnum:]]|$)|example|@' "$file")"
  same "$name: it fits into a narrow window" "" "$(LC_ALL=C.UTF-8 grep -E '.{77}' "$file")"
  echo "NOTE  $name: $(grep '^== Итог' "$file"). By the machine itself: $(grep -xF "$EXPLAINED" <<< "$marks" | paste -sd ,). Modules of the kernel that came with it: $(vm "$port" 'cut -d" " -f1 /proc/modules | sort' | comm -13 <(echo "$loaded") - | paste -sd ' ')"
}

finish() {
  local port
  for port in $NEW $OLD; do
    if LIMIT=60 vm $port 'cat /var/log/node-setup.log' > "$OUT/node-setup.log"; then
      LIMIT=60 vm $port 'cat /var/log/node-setup.journal; echo; tail -n 99 /run/node-setup-update/* /var/lib/node-setup/update/* 2> /dev/null' > "$OUT/node-setup.journal"
      LIMIT=60 vm $port 'journalctl --no-pager -o short-monotonic | tail -n 4000' > "$OUT/journal.txt"
      break
    fi
  done
  tmux kill-server 2> /dev/null
  kill "$(cat "$WORK/pid")"
  if summary "$SYSTEM $SCENARIO${WITH:+ $WITH}"; then exit 0; fi
  exit 1
}

# ---------- the scenarios ----------

case $SCENARIO in
  keep)
    create static
    vm $OLD "mkdir -p /etc/node-setup; echo '192.0.2.10 server-1' > /etc/node-setup/addresses"
    checklist $OLD "" s:a o:a
    contains "both parts are on one page" "$SCREEN" "порт 22 → $PORT"
    contains "the new kernel is installed, and it is what starts next" "$SCREEN" "● $(vm $OLD uname -r) → "
    contains "... GRUB says so too" "$(vm $OLD "awk '\$1 == \"linux\" { print \$2; exit }' /boot/grub/grub.cfg")" xanmod
    restart $OLD $NEW
    contains "the new kernel runs" "$(vm $NEW uname -r)" xanmod
    contains "a login with a password is not offered" "$("${SSH[@]}" -p $NEW -o PreferredAuthentications=password -o LogLevel=INFO root@127.0.0.1 true 2>&1)" "(publickey)"
    question $NEW
    kept $NEW
    in_effect "kept"
    same "SSH is started as this system does it: by ssh.socket or by ssh.service" $SOCKET "$(vm $NEW systemctl is-active ssh.socket)"
    restart_machine $NEW "a second restart"
    contains "... the new kernel starts again" "$(vm $NEW uname -r)" xanmod
    in_effect "second restart"
    if [ "$WITH" = ifupdown ]; then # then the old kernel, chosen for one start in the menu of GRUB
      same "the new kernel has another name for the card, and cloud-init is off: the card keeps its name" "eth0 50-test.link" "$(card)"
      vm $NEW "grub-reboot \"\$(awk -F \"'\" '/^submenu/ { top = \$4 } /^[[:space:]]+menuentry / && !/xanmod|recovery/ { print top \">\" \$4; exit }' /boot/grub/grub.cfg)\""
      restart_machine $NEW "a restart with the old kernel: the network finds its card there too"
      lacks "... it is the old one" "$(vm $NEW uname -r)" xanmod
      same "... the card keeps its name with it too" "eth0 99-default.link" "$(card)"
      in_effect "old kernel"
      restart_machine $NEW "... and back with the new one"
      contains "... it is the new one" "$(vm $NEW uname -r)" xanmod
    fi
    menu $NEW; see 60 "0. Выход"; keys 4 Enter; appears "docker: its page" 30 "0. Назад"
    keys 1 Enter; appears "docker: installed from its own site, without a question" 900 "Docker работает, логи ограничены, пакеты: Docker, образы: Docker Hub" "✘"
    same "docker: new containers have a log limit" "map[max-file:3 max-size:20m]" "$(LIMIT=300 vm $NEW "docker run -d --name web -p 8080:80 mirror.gcr.io/library/nginx:alpine > /dev/null; docker inspect -f '{{.HostConfig.LogConfig.Config}}' web")"
    vm $NEW 'ip netns add stranger; ip link add wan0 type veth peer name s0 netns stranger; ip addr add 198.51.100.1/24 dev wan0; ip link set wan0 up; ip -n stranger addr add 198.51.100.2/24 dev s0; ip -n stranger link set s0 up'
    stranger() { vm $NEW "ip netns exec stranger curl -s -m 4 -o /dev/null http://198.51.100.1:$1/; echo \$?"; } # curl: 28 = no answer, 7 = refused, so the firewall let it through
    same "a stranger: 443 is let through, a published container port and SSH give no answer" "7 28 28" "$(stranger 443) $(stranger 8080) $(stranger $PORT)"
    same "an address from the list reaches the container" 200 "$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$WEB/")"
    rules='nft list ruleset 2> /dev/null | grep -c DOCKER'
    count=$(vm $NEW "$rules")
    same "nftables is started again and installed again" yes "$(vm $NEW 'systemctl restart nftables && DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall nftables > /dev/null && echo yes')"
    same "restart and reinstallation of nftables: the rules of Docker are still there" "$count" "$(vm $NEW "$rules")"
    check "... there were some" test "${count:-0}" -gt 0
    in_effect "after the reinstallation of nftables"
    restart_machine $NEW "a third restart"
    vm $NEW 'docker start web > /dev/null'
    in_effect "last restart, with Docker"
    menu $NEW sudo; appears "main page of a finished server, opened with sudo" 60 "0. Выход" # Ubuntu 26.04 has another sudo and another stty
    same "... without a fault" "0 0" "$(grep -c ✘ <<< "$SCREEN") $(grep -c ▲ <<< "$SCREEN")"
    keys 8 Enter; appears "counters" 30 "закрытые порты"
    ms=$(vm $NEW 'source /usr/local/sbin/node-setup; set +e; FACE=80 G="" C="" D="" B="" N="" ITEMS="settings " PORT=22; fresh() { :; }; menu() { CHOICE=0; }; stty() { echo "200 80"; }
      began=$EPOCHREALTIME; details x "$(table)" > /dev/null; echo $(((${EPOCHREALTIME/./} - ${began/./}) / 1000))')
    check "all settings on one page: calculated and drawn within a second ($ms ms)" test "${ms:-9999}" -lt 1000
    LIMIT=300 vm $NEW 'docker run -d --name again --restart unless-stopped mirror.gcr.io/library/nginx:alpine > /dev/null'
    OLD=$NEW plant settings services
    update $NEW
    contains "... it names the container that will not come back" "$SCREEN" "сами не поднимутся: web,"
    id=$(boot_id $NEW)
    keys 1 Enter
    restarted $NEW "$id" "an update of the finished server"
    updated $NEW "не поднялись: web"
    same "... the other container runs" again "$(vm $NEW "docker ps --format '{{.Names}}'")"
    in_effect "after the update"
    keys 9 Enter; appears "the journal" 30 "Что скрипт делал"
    keys 2 Enter; appears "the report as a file" 30 "Файл: /root/node-setup-report.txt"
    vm $NEW 'cat /root/node-setup-report.txt' > "$OUT/report.txt"
    check "... it has the whole story" test "$(wc -l < "$OUT/report.txt")" -gt 60
    same "... and no address, name of this machine, of the white list or of a container" "" "$(grep -vE '  Пакет [a-z0-9][a-z0-9+.-]*: ' "$OUT/report.txt" | grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}|([0-9a-fA-F]{1,4}:){3}|2001:|server-1|(^|[^[:alnum:]])(web|again|nobody)([^[:alnum:]]|$)|@')"
    ;;
  undo)
    create static
    state $OLD > "$OUT/state-before.txt"
    checklist $OLD "" o:a s:a
    stays=$(swap_stays $OLD)
    restart $OLD $NEW
    question $NEW
    sleep 60
    id=$(boot_id $NEW)
    reset
    if wait_boot $NEW "$id" 300; then ok "a reset while the changes are open: the server starts with the new settings"; else bad "a reset while the changes are open"; finish; fi
    contains "... and with the new kernel" "$(vm $NEW uname -r)" xanmod
    question $NEW
    sleep 240
    same "the undo is due 10 minutes after the start, and a reload of systemd some minutes later does not move it" "10min 10min" "$(due $NEW) $(due $NEW "systemctl daemon-reload")"
    undone_by_timer $NEW $OLD "$(started $NEW)"
    as_before "after the undo everything is as before" new "$stays"
    id=$(boot_id $OLD)
    menu $OLD; appears "main page tells about the undo" 60 "не подтверждены"
    same "... and leaves the swap file alone" "$stays" "$(swap $OLD)"
    sleep $((700 - ($(date +%s) - $(started $OLD))))
    same "no second undo after another 10 minutes" "$id" "$(boot_id $OLD)"
    ;;
  goback)
    create dhcp
    state $OLD > "$OUT/state-before.txt"
    checklist $OLD TERM=xterm s:13
    contains "IPv6 is on, but the provider gives no address: the first page says so" "$(script $OLD ipv6_now)" "▲ включён, адреса от провайдера нет"
    restart $OLD $NEW
    contains "IPv6 stays as it was, it was not ticked" "$(vm $NEW 'ip -6 addr show scope link')" fe80
    question $NEW
    id=$(boot_id $NEW)
    keys 2 Enter
    if wait_boot $OLD "$id" 300; then ok "'go back' restarts the server into the old state"; else bad "'go back' restarts the server into the old state"; finish; fi
    as_before "after going back everything is as before" old 0
    checklist $OLD "" s:2 o:1
    restart $OLD $OLD
    question $OLD
    kept $OLD
    same "IPv6 and settings alone: SSH and firewall stay as they were" "yes no-table" "$(vm $OLD 'sshd -T | awk "\$1 == \"passwordauthentication\" { print \$2 }"; nft list table inet sysfilter > /dev/null 2>&1 || echo no-table' | paste -sd ' ')"
    same "... no IPv6 address outside lo" "" "$(vm $OLD 'ip -6 addr | grep inet6 | grep -v ::1/128')"
    checklist $OLD "" s:3
    restart $OLD $OLD
    question $OLD
    kept $OLD
    checklist $OLD "" s:1
    restart $OLD $NEW
    question $NEW
    kept $NEW
    in_effect "the firewall alone, then SSH alone, on top of the others, with the old kernel" 22 # the settings came first, with this port: what is reserved stays reserved
    ;;
  interrupt)
    create dhcp
    vm $OLD 'printf "#!/bin/sh\ntruncate -s 100000 /boot/initrd.img-\$1\n" > /etc/kernel/postinst.d/zz-damage; chmod +x /etc/kernel/postinst.d/zz-damage' # after the start file is written, and also when it is written once more
    menu $OLD; see 60 "0. Выход"; tick o:2 3; changes
    appears "a new kernel with a damaged start file: not taken" 900 "его стартовый файл не читается. Оно удалено" "0. Отмена"
    same "... it is really gone, and the old one starts" "0 no" "$(vm $OLD 'ls /boot | grep -c xanmod; awk "\$1 == \"linux\" { print \$2; exit }" /boot/grub/grub.cfg | grep -q xanmod && echo yes || echo no' | paste -sd ' ')"
    vm $OLD 'rm /etc/kernel/postinst.d/zz-damage'
    if vm $OLD 'grep -q GRUB_TOP_LEVEL /usr/sbin/grub-mkconfig'; then # GRUB 2.12 and newer. The older one does not know this word
      vm $OLD 'mkdir -p /etc/default/grub.d; echo "GRUB_TOP_LEVEL=/boot/vmlinuz-$(uname -r)" > /etc/default/grub.d/99-provider.cfg'
      menu $OLD; see 60 "0. Выход"; tick o:2 3; changes
      appears "a file of the provider says that another kernel starts: not taken" 900 "GRUB сам выбирает другое. Оно удалено" "0. Отмена"
      same "... it is really gone" 0 "$(vm $OLD 'ls /boot | grep -c xanmod')"
      vm $OLD 'rm /etc/default/grub.d/99-provider.cfg; update-grub 2> /dev/null'
    fi
    checklist $OLD "" o:a
    vm $OLD 'systemctl mask --runtime reboot.target' # the undo does not need this target
    id=$(boot_id $OLD)
    keys 1 Enter
    appears "the server refuses the restart: the menu ends" 90 ENDED
    contains "... and says so" "$SCREEN" "Перезагрузка не началась"
    menu $OLD
    appears "... opened again, it says that there was no restart" 90 "ещё не перезагрузился"
    see 30 "2. Вернуть"
    lacks "... and does not offer to keep" "$SCREEN" "Оставить всё"
    same "... there really was none" "$id" "$(boot_id $OLD)"
    text=$(vm $OLD 'systemd-analyze timespan "$(tail -n 1 /run/systemd/system/node-setup-undo.timer.d/first.conf | cut -d = -f 2)s" | sed -n "s/.*Human: //p"')
    same "... the undo is due 10 minutes after the changes, and a reload of systemd does not move it" "${text:=unknown} $text" "$(due $OLD) $(due $OLD "systemctl daemon-reload")"
    # the tuning of the card is held up, and then the card refuses it
    vm $OLD 'mkdir -p /etc/systemd/system/node-setup-tune.service.d; printf "[Service]\nTimeoutStartSec=15min\nExecStartPre=/bin/sh -c \"until [ -e /run/go ]; do sleep 1; done\"\n" > /etc/systemd/system/node-setup-tune.service.d/hold.conf'
    put "$HERE/stand-in-ethtool.sh" /usr/local/sbin/ethtool 755
    vm $OLD 'systemctl unmask --runtime reboot.target'
    restart_machine $OLD "... restarted by hand"
    contains "... with the new kernel" "$(vm $OLD uname -r)" xanmod
    menu $OLD
    appears "the card is still being tuned: the page says what it waits for" 150 "ждёт node-setup-tune.service"
    see 30 "2. Вернуть"
    lacks "... and does not offer to keep yet" "$SCREEN" "Оставить всё"
    vm $OLD 'touch /run/go'
    question $OLD "не действует: Буферы карты, настройка сетевой карты"
    kept $OLD
    ;;
  repeat)
    create static
    state $OLD > "$OUT/state-before.txt"
    checklist $OLD "" s:a o:1
    stays=$(swap_stays $OLD)
    restart $OLD $NEW
    question $NEW
    vm $NEW 'mkdir -p /run/systemd/system/node-setup-undo.service.d; printf "[Service]\nExecStartPre=/bin/sleep infinity\n" > /run/systemd/system/node-setup-undo.service.d/hang.conf; systemctl daemon-reload'
    id=$(boot_id $NEW) began=$EPOCHSECONDS
    vm $NEW systemctl start --no-block node-setup-undo.service
    if wait_boot $NEW "$id" 360; then ok "an undo that hangs: systemd restarts the server after its time limit ($((EPOCHSECONDS - began)) seconds with the start)"; else bad "an undo that hangs: systemd restarts the server"; finish; fi
    vm $NEW 'chattr +i /etc/nftables.conf'
    id=$(boot_id $NEW)
    vm $NEW systemctl start --no-block node-setup-undo.service
    if wait_boot $OLD "$id" 300; then ok "an undo that cannot restore one path: the server restarts, the other paths are restored"; else bad "an undo that cannot restore one path: the server restarts, the other paths are restored"; finish; fi
    same "... the timer is still on" "enabled active" "$(timer $OLD)"
    vm $OLD 'chattr -i /etc/nftables.conf'
    undone_by_timer $OLD $OLD "$(started $OLD)"
    as_before "after the next try everything is as before" old "$stays"
    ;;
  nonet)
    create static
    state $OLD > "$OUT/state-before.txt"
    checklist $OLD "" s:12
    restart $OLD $NEW
    # by the address of the card, not by its name: Ubuntu 26.04 gives DHCP to every card that no file names
    vm $NEW 'for plan in /etc/netplan/*.yaml; do printf "network: {version: 2, ethernets: {any: {match: {macaddress: \"52:54:00:12:34:56\"}, addresses: [192.0.2.77/24]}}}\n" > "$plan"; done; sync'
    id=$(boot_id $NEW)
    reset; began=$EPOCHSECONDS
    if wait_boot $NEW "$id" 120; then bad "without network nobody can log in"; else ok "without network nobody can log in"; fi
    undone_by_timer "" $OLD "$began"
    as_before "after the undo everything is as before" old 0
    ;;
  items)
    create dhcp
    menu $OLD; see 60 "0. Выход"; keys 6 Enter; see 30 "0. Назад"; keys 2 Enter; appears "device registration without a node: it says what to do first" 30 "Сначала поставь ноду"
    keys Enter; see 60 "0. Выход"; keys 5 Enter; appears "self-steal without Docker: the page says that it comes by itself" 30 "нет, поставится сам"
    keys 2 Enter; appears "self-steal: the own website does not run, so it says what to do first" 30 "Сначала загрузи на сервер папку с сайтом"
    same "... nothing is changed, Docker has not come" "no no" "$(vm $OLD 'for path in /opt/caddy /usr/bin/docker; do if [ -e $path ]; then echo yes; else echo no; fi; done' | paste -sd ' ')"
    vm $OLD 'mkdir -p /srv/site; echo hello > /srv/site/index.html; systemd-run -q --unit=site python3 -m http.server 3090 --bind 127.0.0.1 --directory /srv/site'
    keys Enter; see 60 "0. Выход"; keys 5 Enter; see 30 "0. Назад"; keys 2 Enter; see 30 "Домен ["; keys site.example Enter
    appears "self-steal: this domain does not exist, and it says so" 60 "У домена нет записи A"; keys 2 Enter
    appears "self-steal: then Docker comes without a question, but no certificate, and it says so" 1300 "Let's Encrypt отказал по другой причине" "Нажми Enter"
    same "... Caddy runs with these files" "running caddy_caddy_data" "$(vm $OLD "docker inspect -f '{{.State.Status}}' caddy; docker volume ls -q" | paste -sd ' ')"
    same "... port 80 sends visitors to https" "301 https://site.example/a" "$(vm $OLD "curl -s -o /dev/null -w '%{http_code} %{redirect_url}' -H 'Host: site.example' http://127.0.0.1/a")"
    # the stand-in writes the same settings file as the real installer and starts a small SOCKS server
    for version in 2.7 2.8 2.9; do sed "s/^VERSION=.*/VERSION=$version/" "$HERE/stand-in-installer.sh" > "$WORK/$version"; done
    vm $OLD "mkdir -p /root/stand-in/first /root/stand-in/main"
    put "$HERE/stand-in-socks.py" /root/stand-in/socks.py 755
    put "$WORK/2.7" /root/stand-in/first/psiphon_install.sh 644; put "$WORK/2.7" /root/stand-in/main/psiphon_install.sh 644
    vm $OLD "sed -i -e 's|^TUNNEL=.*|TUNNEL=file:///root/stand-in|' -e 's|^TUNNEL_FIRST=[^ ]*|TUNNEL_FIRST=first|' -e 's|^TUNNEL_SHA256=.*|TUNNEL_SHA256=$(sha256sum < "$WORK/2.7" | cut -d' ' -f1)|' /usr/local/sbin/node-setup"
    menu $OLD; see 60 "0. Выход"; keys 6 Enter; see 30 "0. Назад"; keys 1 Enter; appears "tunnel: installed, a page opens through it" 300 "Адрес для панели (SOCKS): 172.17.0.1:1080" "не работает:"
    put "$WORK/2.8" /root/stand-in/main/psiphon_install.sh 644 # this version does not work
    menu $OLD; appears "tunnel: the main page names the new version" 60 "НОВАЯ ВЕРСИЯ 2.8"
    keys 6 Enter; see 30 "2. WARP"; keys 1 Enter; see 30 "1. Обновить"; keys 1 Enter
    appears "tunnel: a new version that does not work is noticed, the old one is offered" 300 "Вернуть версию 2.7"
    keys Enter; appears "tunnel: the old version works again" 300 "Версия 2.7 снова работает"
    put "$WORK/2.9" /root/stand-in/main/psiphon_install.sh 644
    menu $OLD; see 60 "НОВАЯ ВЕРСИЯ 2.9"; keys 6 Enter; see 30 "2. WARP"; keys 1 Enter; see 30 "1. Обновить"; keys 1 Enter
    appears "tunnel: a good update" 300 "Psiphon 2.9 работает"
    sed 's/^VERSION=.*/VERSION=9.9/' "$HERE/../node-setup.sh" > "$WORK/new"
    vm $OLD "mkdir -p /root/stand-in/github; sed -i 's|^GITHUB=.*|GITHUB=file:///root/stand-in/github|' /usr/local/sbin/node-setup"
    put "$WORK/new" /root/stand-in/github/node-setup.sh 644
    now=$(sed -n 's/^VERSION=//p' "$HERE/../node-setup.sh")
    menu $OLD; appears "a new version of the script: the main page announces it" 60 "▲ НОВАЯ ВЕРСИЯ 9.9"
    see 30 "0. Выход"; keys 10 Enter; appears "... it opens by itself" 60 "✔ $now → 9.9, обновлён"
    contains "... with its number above" "$SCREEN" "v9.9"
    back=$(tmux capture-pane -p -S - | grep -A1 "Если новая версия не запустится" | tail -n 1)
    keys 0 Enter; appears "... it ends as usual" 30 ENDED
    vm $OLD "$back"; menu $OLD; see 60 "0. Выход"
    contains "... the line for the way back, as it stood in the window: the version before opens" "$SCREEN" "v$now"
    ;;
  site) # no public authority gives a certificate for these names, so a second Caddy is one. Its address stands only in this machine's copy of the script
    create dhcp
    checklist $OLD "" s:a
    restart $OLD $NEW
    question $NEW
    kept $NEW
    contains "site: the IPv6 address of a domain is found, although IPv6 is off here" "$(script $NEW 'DOMAIN=one.one.one.one; domain_fault')" "запись AAAA"
    vm $NEW 'printf "%s\n" "10.0.2.15 site.example new.example" "192.0.2.1 none.example" "127.0.0.1 ca.example" >> /etc/hosts; ip route add unreachable 192.0.2.0/24; mkdir -p /root/source'
    tar -C "$HERE/.." -cf "$WORK/sites.tar" sites
    put "$WORK/sites.tar" /root/sites.tar 644 $NEW; put "$HERE/stand-in-github.py" /root/github.py 755 $NEW; put "$HERE/../live-check.sh" /root/live-check.sh 644 $NEW
    vm $NEW 'tar -C /root/source -xf /root/sites.tar; systemd-run -q --unit=github python3 /root/github.py 8090 /root/source'
    script $NEW 'printf "%s\n" "${SITES[@]}"' > "$WORK/table"
    russian=$(grep -c '|ru|' "$WORK/table") english=$(grep -m1 '|en|' "$WORK/table" | cut -d '|' -f 1)

    item5() { # its page, in a new login. Like a user: first the shell, which passes a broken connection on to everything that runs in it
      tmux kill-server 2> /dev/null; sleep 1; tmux new-session -d -x 110 -y 50 "${SSH[*]} -tt -p $NEW root@127.0.0.1"
      see 60 "~#"; keys "NODE_SETUP_SOURCE=http://127.0.0.1:8090 node-setup" Enter; see 60 "0. Выход"; keys 5 Enter; see 90 "0. Назад"
    }
    domain() { item5; keys 2 Enter; see 30 "Домен ["; keys "$@" Enter; if [ "$#" != 0 ]; then see 60 "После смены новые подключения"; keys 1 Enter; fi; } # [new one]: "Сменить домен". Without one Enter keeps the old one
    visit() { vm $NEW "curl -s -m 10 --resolve $1:9443:127.0.0.1 ${*:2} https://$1:9443/"; } # <domain> [option of curl] ...
    ours() { vm $NEW "curl -s -m 10 --resolve $1:9443:127.0.0.1 https://$1:9443/ | cmp -s - /opt/caddy/www/current/index.html && echo ours"; } # <domain>: is the page the chosen one?
    files() { vm $NEW 'cd /opt/caddy; sha256sum .env docker-compose.yml Caddyfile'; }
    caddy() { vm $NEW 'docker inspect -f "{{.Id}} {{.State.StartedAt}}{{println}}{{range .Mounts}}{{.Name}}{{end}}" caddy; find /var/lib/docker/volumes/caddy_caddy_data/_data -name "*.example.crt" -exec sha256sum {} + | sort'; } # the container, then its volume and the certificates in it
    web() { vm $NEW 'docker inspect -f "{{.Id}} {{.State.Status}} {{.State.StartedAt}}" web'; }
    rows() { LIMIT=180 vm $NEW 'bash /root/live-check.sh' | sed '/^== Итог/,$d' | tr -s '\n ' ' '; } # only some rows of it are right here: this copy of the script is another one
    damage() { vm $NEW "cp /usr/local/sbin/node-setup /root/good; sed -i '$1' /usr/local/sbin/node-setup"; } # <order for sed>
    ended() { wait_for "$1" vm $NEW 'flock -n /run/node-setup.lock true'; } # <seconds>: the menu that was cut off is gone
    repair() { vm $NEW 'cp /root/good /usr/local/sbin/node-setup'; }
    still() { # <name>: after a change that was taken back or stopped
      same "$1" "SITE_DOMAIN=new.example ours" "$(vm $NEW 'cat /opt/caddy/.env') $(ours new.example)"
      item5; contains "... the page of the item says so" "$SCREEN" "● отвечает, сертификат действует"
    }

    damage 's|quiet docker pull|quiet sleep 30; &|' # so that the connection is cut before the image is there
    item5; keys 1 Enter; see 30 "Домен ["; keys site.example Enter; see 60 "1. Случайный"; keys 1 Enter
    if see 900 "Скачиваю Caddy"; then ok "site: Docker comes, the pages are made"; else bad "site: Docker comes, the pages are made" "$SCREEN"; fi
    tmux kill-server; ended 60; repair
    same "... the connection is cut there: only the pages are left" www "$(vm $NEW 'ls -A /opt/caddy')"
    item5; contains "... and item 5 begins again" "$SCREEN" "2. Свой сайт в Docker"
    keys 1 Enter; see 30 "Домен ["; keys site.example Enter; see 60 "1. Случайный"; keys 3 Enter
    appears "site: the real Let's Encrypt refuses this name, and the item says so" 600 "Let's Encrypt отказал по другой причине" "Нажми Enter"
    contains "... with its word" "$(flat)" "Она названа так: rejectedIdentifier"

    cat > "$WORK/authority" <<'CADDY'
{
	admin off
	persist_config off
	skip_install_trust
	auto_https disable_redirects
	https_port 14000
	http_port 14001
	pki {
		ca local {
			intermediate_lifetime 90d
		}
	}
}
https://ca.example:14000 {
	bind 127.0.0.1
	tls internal
	acme_server {
		lifetime 80d
	}
}
CADDY
    put "$WORK/authority" /root/authority 644 $NEW
    issuer='cert_issuer acme {\n\t\tdir https://ca.example:14000/acme/local/directory\n\t\ttrusted_roots /data/authority.crt'
    vm $NEW "docker run -d --name authority --network host -v /root/authority:/etc/caddy/Caddyfile:ro \$(sed -n 's/^ *image: //p' /opt/caddy/docker-compose.yml) > /dev/null
      cd /usr/local/share/ca-certificates; for _ in {1..30}; do docker cp authority:/data/caddy/pki/authorities/local/root.crt authority.crt > /dev/null && break; sleep 1; done
      update-ca-certificates > /dev/null; cp authority.crt /var/lib/docker/volumes/caddy_caddy_data/_data/; sed -i 's|^\tcert_issuer acme {|\t$issuer|' /usr/local/sbin/node-setup"
    domain
    appears "site: with an authority that gives a certificate, after 'Сменить домен' and Enter" 300 "Сайт отвечает, сертификат действует до" "Нажми Enter"
    vm $NEW 'systemd-run -q --unit=node --socket-property=ListenStream=0.0.0.0:443 /usr/lib/systemd/systemd-socket-proxyd 127.0.0.1:9443' # in place of the node
    same "... visitors get the page that was made" ours "$(ours site.example)"
    text=$(vm $NEW 'curl -s -D - -o /dev/null --resolve site.example:443:127.0.0.1 https://site.example/')
    contains "... Russian letters are named, also through port 443" "$text" "charset=utf-8"
    lacks "... the program is not" "${text,,}" "server:"
    item5; contains "... the page of the item" "$SCREEN" "● порт 443 ведёт к этому сайту"
    contains "... it has the name of the site" "$SCREEN" "$(grep '|ru|' "$WORK/table" | sed -n 2p | cut -d '|' -f 4), с "
    text=$(rows)
    for row in "OK Self-steal: отвечает, сертификат действует ещё" "OK Сайт: готовый, страница та, что выбрана" "OK Сайт через ноду: порт 443 ведёт к нему"; do contains "... live-check.sh" "$text" "$row"; done

    before=$(caddy); contains "... its certificate is in the volume" "$before" "/site.example.crt"
    item5; keys 1 Enter; see 30 "1. Случайный"; keys $((russian + 2)) Enter; see 30 "Русские сайты"; keys 3 Enter
    appears "site: another one, from the English list" 60 "Сайт отвечает, сертификат действует до" "Нажми Enter"
    same "... the same container, the same certificate" "$before" "$(caddy)"
    same "... visitors get the new page" "ours 1" "$(ours site.example) $(visit site.example | grep -cE "<html lang=[\"']?en")"
    before=$(vm $NEW 'readlink /opt/caddy/www/current; ls /opt/caddy/www')
    vm $NEW "touch /root/source/sites/$english.tpl.slow"
    item5; keys 1 Enter; see 30 "Русские сайты"; keys 2 Enter
    if wait_for 60 vm $NEW "test -e /root/source/sites/$english.tpl.half"; then ok "site: the connection is cut in the middle of the download"; else bad "site: the connection is cut in the middle of the download" "$SCREEN"; fi
    tmux kill-server; ended 60
    same "... the old page stays" "$before ours" "$(vm $NEW 'readlink /opt/caddy/www/current; ls /opt/caddy/www') $(ours site.example)"
    vm $NEW 'rm /root/source/sites/*.slow'

    domain new.example
    appears "site: another domain, with the list for the panel" 300 "1. Профиль ноды: serverNames" "Нажми Enter"
    still "... it has its certificate"
    domain none.example
    appears "site: a domain that gets no certificate: the old one is back" 400 "Вернул прежний сайт, он отвечает" "Нажми Enter"
    still "... with its files"
    damage 's|^    network_mode: host|&\n    command: /nothing|'
    domain
    appears "site: the new container does not start, the old one is gone: it is made again" 400 "Новый Caddy не запустился. Вернул прежний сайт, он отвечает" "Нажми Enter"
    repair
    still "... with its files"
    domain; see 120 "Запускаю Caddy"; for _ in 1 2 3; do keys C-c; done
    appears "site: Ctrl+C while Caddy starts does not stop the change" 300 "Сайт отвечает, сертификат действует до" "Нажми Enter"
    still "... nothing is lost"
    domain none.example; see 120 "Запускаю Caddy"; sleep 15; tmux kill-server; sleep 5
    same "site: the connection is cut during the wait: the change goes on" SITE_DOMAIN=none.example "$(vm $NEW 'cat /opt/caddy/.env')"
    ended 400
    still "... and is taken back, as if somebody was there"

    put "$HERE/caddy-1.0/Caddyfile" /root/Caddyfile 644 $NEW; put "$HERE/caddy-1.0/docker-compose.yml" /root/docker-compose.yml 644 $NEW; put "$HERE/caddy-1.0/env" /root/env 644 $NEW
    LIMIT=300 vm $NEW "docker run -d --name web --restart unless-stopped -p 127.0.0.1:3090:80 mirror.gcr.io/library/nginx:alpine > /dev/null
      cd /opt/caddy && docker compose down 2> /dev/null; cd /root; mv /opt/caddy /root/first; mkdir /opt/caddy; mv Caddyfile docker-compose.yml /opt/caddy/; mv env /opt/caddy/.env
      sed -i 's|^\tservers {|\t$issuer\n\t}\n&|' /opt/caddy/Caddyfile; cd /opt/caddy; docker compose up -d 2> /dev/null"
    before=$(files) container=$(web) # the files of 1.0, and its website
    wait_for 120 eval '[[ $(visit site.example) == *nginx* ]]'
    kept=$(caddy | sed 1d); contains "site: the certificate is still in the volume" "$kept" "/site.example.crt"
    item5; contains "site: a server with 1.0 and its own website: everything answers" "$SCREEN" "● свой, в контейнере на 127.0.0.1:3090"
    same "... and looking at it changes nothing" "$before" "$(files)"
    damage 's|root \* /srv/current|root * /srv/nothing|'
    item5; keys 1 Enter; see 30 "1. Случайный"; keys 2 Enter
    appears "site: the change to a ready one shows a wrong page: the own website is back" 300 "Вернул прежний сайт, он отвечает" "Нажми Enter"
    same "... the files of 1.0, its container untouched, the same volume and certificate" "$before $container $kept" "$(files) $(web) $(caddy | sed 1d)"
    contains "... visitors see it" "$(visit site.example)" nginx
    repair
    item5; keys 1 Enter; see 30 "1. Случайный"; keys 2 Enter
    appears "site: the same change without this fault" 300 "Твой сайт в контейнере теперь никто не видит" "Нажми Enter"
    same "... visitors get the page that was made" ours "$(ours site.example)"
    item5; keys 3 Enter
    appears "site: and back to the own website" 300 "Сайт отвечает, сертификат действует до" "Нажми Enter"
    contains "... visitors see it" "$(visit site.example)" nginx
    vm $NEW 'docker stop web > /dev/null'
    before=$(files) container=$(web)
    same "site: the own website stops: an empty answer with 502, which does not name the program" "502 0 0" "$(visit site.example -o /dev/null -w "'%{http_code} %{size_download}'") $(visit site.example -D - | grep -ci '^server:')"
    item5; contains "... the page of the item says so" "$(flat)" "посетители видят ошибку, клиенты ноды работают"
    text=$(rows)
    for row in "OK Self-steal: отвечает, сертификат действует ещё" "BAD Сайт: твой сайт в контейнере не отвечает"; do contains "... live-check.sh" "$text" "$row"; done
    damage 's|^    network_mode: host|&\n    command: /nothing|'
    item5; keys 1 Enter; see 30 "1. Случайный"; keys 2 Enter
    appears "site: now a change whose Caddy does not start: the old files are back" 400 "Вернул прежние настройки" "Нажми Enter"
    contains "... and it does not say that the website answers" "$(flat)" "Сертификат действует, но сам сайт не открывается как надо"
    same "... a valid certificate with 502, the files, the stopped container" "502 $before $container" "$(visit site.example -o /dev/null -w "'%{http_code}'") $(files) $(web)"
    ;;
  noipv6)
    create dhcp
    vm $OLD 'mkdir -p /etc/default/grub.d; echo "GRUB_CMDLINE_LINUX=\"\$GRUB_CMDLINE_LINUX ipv6.disable=1\"" > /etc/default/grub.d/90-test.cfg; update-grub 2> /dev/null'
    restart_machine $OLD "a server whose kernel starts without IPv6"
    same "... the main page says so" "● нет: выключен в самом ядре" "$(script $OLD ipv6_now)"
    checklist $OLD "" s:a o:a
    contains "two settings less, the ones for IPv6" "$SCREEN" "62 значения"
    restart $OLD $NEW
    question $NEW
    kept $NEW
    in_effect "kept"
    ;;
  blocked)
    create dhcp
    vm $OLD 'ip route add unreachable 192.0.2.0/24; for name in get.docker.com download.docker.com registry-1.docker.io auth.docker.io index.docker.io production.cloudflare.docker.com; do echo "192.0.2.1 $name"; done >> /etc/hosts'
    menu $OLD; see 60 "0. Выход"; keys 4 Enter; see 30 "0. Назад"; keys 1 Enter
    appears "Docker's sites are closed: the packages come from a mirror, then the question about the images" 1200 "Брать образы через зеркал" "✘"
    see 10 "2. Нет"; keys 1 Enter
    appears "... yes: Docker works with them" 300 "Docker работает, логи ограничены, пакеты: зеркало" "✘"
    contains "... for both" "$(script $OLD docker_now)" "образы: зеркал"
    contains "... the daemon knows them" "$(vm $OLD "docker info --format '{{.RegistryConfig.Mirrors}}'")" "https://"
    same "... an ordinary image loads, and its container has a log limit" "map[max-file:3 max-size:20m]" "$(LIMIT=300 vm $OLD "docker run -d --name web busybox sleep 1000 > /dev/null; docker inspect -f '{{.HostConfig.LogConfig.Config}}' web")"
    vm $OLD 'sed -i "/^192\.0\.2\.1 /d" /etc/hosts; ip route del unreachable 192.0.2.0/24'
    keys Enter; see 60 "0. Выход"; keys 4 Enter; see 30 "0. Назад"; keys 1 Enter
    appears "the sites are open again: the item takes the mirrors out, without a question" 600 "Docker работает, логи ограничены, пакеты: Docker, образы: Docker Hub" "✘"
    same "... the daemon has none, and the container has run on" "[] running" "$(vm $OLD "docker info --format '{{.RegistryConfig.Mirrors}}'; docker inspect -f '{{.State.Status}}' web" | paste -sd ' ')"
    ;;
  check)
    create static
    look new $OLD ""
    vm $OLD "mkdir -p /etc/node-setup; echo '192.0.2.10 server-1' > /etc/node-setup/addresses"
    checklist $OLD "" s:a o:a
    restart $OLD $NEW
    look open $NEW "BAD Изменения"
    question $NEW
    kept $NEW
    menu $NEW; see 60 "0. Выход"; keys 4 Enter; see 30 "0. Назад"; keys 1 Enter; appears "docker" 900 "Docker работает, логи ограничены" "✘"
    LIMIT=300 vm $NEW 'docker run -d --name web --restart unless-stopped mirror.gcr.io/library/nginx:alpine' > /dev/null
    restart_machine $NEW "a second restart, now with a container"
    look finished $NEW ""
    text=$(cat "$OUT/live-check-finished.txt")
    contains "... the container was found" "$text" "OK   Выход из контейнера: HTTPS работает"
    contains "... the speed of the disk was measured" "$text" "МБ/с"
    contains "... the older kernel can be chosen in the menu of GRUB" "$text" "в меню при старте, 5 секунд"
    # an update, with a package that gives SSH one more port: that is refused
    OLD=$NEW PORT=2200 plant slow port
    update $NEW
    id=$(boot_id $NEW)
    keys 1 Enter
    OLD=$NEW installing "an update comes to the minute of the slow package"
    look running $NEW "LOOK Обновление сервера" busy
    contains "... it says what is being done" "$(cat "$OUT/live-check-running.txt")" "идёт прямо сейчас: Ставлю пакеты"
    if wait_for 900 eval "[[ \$(vm $NEW systemctl show -P ActiveState node-setup-update.service) == inactive ]]"; then ok "the update comes to its end"; else bad "the update comes to its end"; fi
    same "... without a restart" "$id" "$(boot_id $NEW)"
    look refused $NEW "BAD Обновление сервера;LOOK Перезагрузка"
    contains "... it says why" "$(tr -s '\n ' ' ' < "$OUT/live-check-refused.txt")" "порт SSH был $PORT, а теперь"
    vm $NEW 'rm /etc/ssh/sshd_config.d/00-planted.conf; systemctl daemon-reload; systemctl stop ssh.service; if systemctl is-enabled -q ssh.socket 2> /dev/null; then systemctl restart ssh.socket; else systemctl start ssh.service; fi'
    menu $NEW; go_on
    restarted $NEW "$id" "the port is taken back: the update goes on, and the server restarts"
    look updated $NEW "LOOK Обновление сервера"
    contains "... only the last page is missing" "$(cat "$OUT/live-check-updated.txt")" "сделано. Набери node-setup"
    updated $NEW
    # each of these has to be named, and nothing else
    LIMIT=300 vm $NEW 'sysctl -q vm.swappiness=60; systemctl disable -q nftables; echo "192.0.2.99 extra" >> /etc/node-setup/addresses; swapoff -a; docker update --restart=no web
      chmod 644 /var/log/node-setup.log; sed -i -E "s/(set timeout=)5$/\10/" /boot/grub/grub.cfg
      docker network create -o com.docker.network.bridge.name=mine0 mine; docker run -d --name second --network mine --restart unless-stopped mirror.gcr.io/library/nginx:alpine
      systemd-run -q --unit=damaged false; tc qdisc replace dev "$(ip -4 route show default | sed -E "s/.* dev ([^ ]+).*/\1/")" root pfifo' > /dev/null
    look damaged $NEW "LOOK Настройки;BAD Firewall;BAD Автозапуск;BAD Вайт-лист;BAD Подкачка;LOOK После старта;LOOK Службы;LOOK Настройка карты;LOOK Закрытые файлы;LOOK Запасное ядро;LOOK Перезагрузка;BAD Сети Docker;BAD Выход из контейнера"
    contains "... the update is finished" "$(cat "$OUT/live-check-damaged.txt")" "OK   Обновление сервера: от "
    ;;
  size)
    create static
    checklist $OLD "" s:a o:a
    if [ "$SIZE" = 1 ]; then # the swap of the preparation is taken away: the start service has to make a new one, and zram refuses
      vm $OLD 'swapoff -a; rm -f /swapfile-node-setup; sed -i "/swapfile-node-setup/d" /etc/fstab; printf "#!/bin/sh\nexit 1\n" > /usr/local/sbin/zramctl; chmod +x /usr/local/sbin/zramctl'
    fi
    restart $OLD $NEW
    question $NEW
    if [ "$SIZE" = 1 ]; then same "zram is there, but it cannot be switched on: the file is in use" "1 /swapfile-node-setup 1 /swapfile-node-setup" "$(vm $NEW 'grep -c "^zram " /proc/modules') $(swap $NEW)"; fi
    kept $NEW
    in_effect "kept, $SIZE GB"
    restart_machine $NEW "one more restart"
    in_effect "after it, $SIZE GB"
    ;;
  update)
    create static
    plant settings services slow later
    update $OLD
    id=$(boot_id $OLD) before=$(versions)
    vm $OLD '/root/planted.sh offer later 2; apt-get -q update' > "$OUT/later.txt"
    keys 1 Enter
    appears "while the page is open one package more is offered: it stops" 120 "✘ Список пакетов изменился, работа остановлена. Посмотри его ещё раз." "ерезагружается"
    same "... no package has changed, nothing is begun, no restart" "$before no $id" "$(versions) $(vm $OLD 'if [ -e /var/lib/node-setup/update ]; then echo yes; else echo no; fi') $(boot_id $OLD)"
    keys Enter; see 60 "0. Выход"; listed $OLD "... the page once more"
    contains "... now with this package" "$(preview | tr -s ' ')" "planted-later 1 → 2"
    keys 1 Enter
    appears "it runs" 60 "Обновление идёт"
    installing "it comes to the minute of the slow package"
    same "a real installation holds the lock that is asked for before every restart" yes "$(script $OLD 'if busy; then echo yes; else echo no; fi')"
    menu $OLD # this cuts the first connection
    appears "the connection is cut. A new login sees that the update goes on" 60 "Обновление идёт"
    contains "... so does a login at the console" "$(vm $OLD 'env -i TERM=xterm PATH="$PATH" setsid -w script -qc "timeout --foreground 5 node-setup" /dev/null')" "Обновление идёт"
    tmux kill-server
    restarted $OLD "$id" "nobody watches: the update ends, and the server restarts by itself"
    updated $OLD
    same "... the planted packages are the new ones" "2 2 2 2 " "$(vm $OLD 'dpkg-query -W -f "\${Version} " planted-settings planted-services planted-slow planted-later')"
    same "... the settings file is the one of the user, and the question got its usual answer" "changed by the user, true" "$(vm $OLD cat /etc/planted.conf), $(vm $OLD cat /srv/planted/answer)"
    contains "... the journal has the end of it" "$(vm $OLD cat /var/log/node-setup.journal)" "= ✔ Обновить сервер: обновлено"
    same "... nothing is installing now" no "$(script $OLD 'if busy; then echo yes; else echo no; fi')"
    keys 1 Enter
    appears "item 1 once more: nothing is waiting" 400 "● всё свежее"
    lacks "... and it offers no restart" "$SCREEN" "ерезагрузить"
    # what a reset can leave behind: a package is unpacked, and it needs one that is too old and one that is not there
    plant needs base extra plain
    vm $OLD 'dpkg --unpack /srv/planted/repository/planted-needs_2.deb' > "$OUT/cut.txt"
    menu $OLD; see 60 "0. Выход"; keys 1 Enter
    appears "an installation was cut off: first only its repair is offered" 400 "1. Закончить прошлую установку" "1. Обновить и перезагрузить"
    text=$(tr -s ' ' <<< "${SCREEN//│/}")
    for row in " planted-needs" " planted-base 1 → 2" " planted-extra нет → 2"; do contains "... on the page: $row" "$text" "$row"; done
    id=$(boot_id $OLD)
    keys 1 Enter
    appears "... after it the work stops, because nobody has seen the rest yet" 300 "✘ Обновление не закончено"
    same "... repaired, with what was on the page, and nothing else" "2 2 2 1 " "$(vm $OLD 'dpkg-query -W -f "\${Version} " planted-needs planted-base planted-extra planted-plain')"
    same "... no restart" "$id" "$(boot_id $OLD)"
    see 30 "0. В меню"; listed $OLD "... 'continue' shows the rest"
    contains "... that is the last package" "$(tr -s ' ' <<< "$SCREEN")" " planted-plain 1 → 2"
    keys 1 Enter
    restarted $OLD "$id" "... a yes installs it, and the server restarts"
    updated $OLD
    same "... everything planted is there" "2 2 2 2 " "$(vm $OLD 'dpkg-query -W -f "\${Version} " planted-needs planted-base planted-extra planted-plain')"
    ;;
  stuck)
    ended="vm $NEW systemctl show -P ActiveState node-setup-update.service"
    create dhcp
    plant slow port
    update $OLD
    id=$(boot_id $OLD)
    keys 1 Enter
    installing "it comes to the minute of the slow package"
    pkill -STOP -x ssh # the connection is not ended, but nobody reads it any more
    if wait_for 900 vm $NEW true; then ok "the client stands still, and the installation goes on: a package changes the port of SSH"; else bad "the client stands still, and the installation goes on"; finish; fi
    if wait_for 400 eval "[[ \$($ended) == inactive ]]"; then ok "... the update comes to its end"; else bad "... the update comes to its end"; fi
    sleep 10
    same "... without a restart" "$id" "$(boot_id $NEW)"
    pkill -KILL -x ssh; sleep 5 # the server ends the old menu, which has the lock
    menu $NEW
    appears "... the next login says why" 90 "а теперь $PORT"
    contains "... with both ports" "$(flat)" "Перезагружать нельзя: порт SSH был 22, а теперь $PORT."
    contains "... and what is done" "$(flat)" "Уже сделано: пакеты установлены"
    see 30 "0. В меню"; keys 0 Enter
    appears "the main page says that it is not finished" 60 "✘ не закончено, пункт 1"
    see 30 "0. Выход"; keys 2 Enter; appears "item 2 waits for the update" 30 "Сначала закончи обновление"
    keys Enter; see 60 "0. Выход"; keys 1 Enter; go_on
    see 60 "Обновление идёт"; wait_for 400 eval "[[ \$($ended) == inactive ]]"
    appears "the second try has nothing to install, and finds the same" 60 "а теперь $PORT"
    same "... without a restart" "$id" "$(boot_id $NEW)"
    vm $NEW 'rm /etc/ssh/sshd_config.d/00-planted.conf; systemctl daemon-reload; systemctl stop ssh.service; if systemctl is-enabled -q ssh.socket 2> /dev/null; then systemctl restart ssh.socket; else systemctl start ssh.service; fi'
    menu $OLD; go_on
    restarted $OLD "$id" "the port is put back: now it restarts"
    updated $OLD
    ;;
  cut)
    create static
    vm $OLD 'mkdir -p /etc/default/grub.d; printf "GRUB_DEFAULT=saved\nGRUB_SAVEDEFAULT=true\n" > /etc/default/grub.d/60-provider.cfg; update-grub 2> /dev/null' # nothing is saved yet: the first entry. From the next start on GRUB saves what has started
    plant settings services slow
    update $OLD
    id=$(boot_id $OLD)
    keys 1 Enter
    installing "it comes to the minute of the slow package"
    reset
    restarted $OLD "$id" "a reset in the middle: the server starts"
    contains "... GRUB has saved its first entry" "$(vm $OLD 'grub-editenv - list')" "saved_entry=gnulinux-simple-"
    menu $OLD
    appears "... and the next login says that the update was broken off" 120 "✘ Обновление прервано"
    id=$(boot_id $OLD)
    go_on
    restarted $OLD "$id" "it goes on, ends, and the server restarts"
    updated $OLD
    same "... the planted packages are the new ones" "2 2 2 " "$(vm $OLD 'dpkg-query -W -f "\${Version} " planted-settings planted-services planted-slow')"
    ;;
  kernel)
    create dhcp
    name=linux-image-6.18.69-x64v3-xanmod1_6.18.69-x64v3-xanmod1-0~20261219.gb7eb64a_amd64.deb
    curl -fsSL --retry 5 --retry-all-errors -o "$WORK/kernel" "https://downloads.sourceforge.net/project/xanmod/releases/lts/6.18.69-xanmod1/6.18.69-x64v3-xanmod1/$name"
    same "the older kernel is the expected file" a63f0b1159c943f62deb32fc684d40e8afe42c5ccf0c3d596a15cca297f15db1 "$(sha256sum < "$WORK/kernel" | cut -d' ' -f1)"
    put "$WORK/kernel" /root/kernel 644
    put "$HERE/planted.sh" /root/planted.sh 755
    LIMIT=300 vm $OLD '/root/planted.sh kernel /root/kernel' > "$OUT/planted.txt"
    # the image has a choice of its own: the kernel that it came with, in the submenu
    vm $OLD "mkdir -p /etc/default/grub.d; echo GRUB_DEFAULT=saved > /etc/default/grub.d/60-provider.cfg; update-grub 2> /dev/null; grub-set-default \"\$(awk -F \"'\" '/^submenu/ { top = \$4 } /^[[:space:]]+menuentry / && !/recovery/ { print top \">\" \$4; exit }' /boot/grub/grub.cfg)\""
    contains "GRUB has another choice saved" "$(vm $OLD 'grub-editenv - list')" "saved_entry=gnulinux-advanced-"
    checklist $OLD "" o:2
    restart $OLD $OLD
    same "the server has the older one" 6.18.69-x64v3-xanmod1 "$(vm $OLD uname -r)"
    vm $OLD 'rm /etc/apt/preferences.d/planted'
    update $OLD
    contains "the page names both kernels" "$SCREEN" "▲ 6.18.69-x64v3-xanmod1 → 6.18."
    id=$(boot_id $OLD)
    keys 1 Enter
    restarted $OLD "$id" "the update restarts the server"
    kernel=$(vm $OLD uname -r)
    if [[ $kernel == *xanmod* && $kernel != 6.18.69-* ]]; then ok "the newer kernel runs: $kernel"; else bad "the newer kernel runs" "$kernel"; fi
    same "... the older one is still there" yes "$(vm $OLD 'test -e /boot/vmlinuz-6.18.69-x64v3-xanmod1 && test -e /boot/initrd.img-6.18.69-x64v3-xanmod1 && echo yes')"
    # the menu of GRUB by keyboard. "home" goes to the first line and stops the countdown, whenever the menu comes
    row=$(vm $OLD "awk '/^submenu/ { inside = 1; next } inside && /^[[:space:]]+menuentry / { if (/6\.18\.69/ && !/recovery/) { print n + 0; exit } n++ }' /boot/grub/grub.cfg")
    id=$(boot_id $OLD)
    reset
    for _ in {1..4}; do monitor "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home" "sendkey home"; done
    monitor "sendkey down" "sendkey ret" "sendkey home"
    for ((i = 0; i < ${row:-0}; i++)); do monitor "sendkey down"; done
    monitor "sendkey ret"
    restarted $OLD "$id" "the older kernel is chosen in the menu of GRUB, line $row"
    same "... it runs" 6.18.69-x64v3-xanmod1 "$(vm $OLD uname -r)"
    menu $OLD
    appears "... the update is not finished then, and it says why" 120 "Работает старое ядро 6.18.69-x64v3-xanmod1"
    see 30 "0. В меню"; keys 0 Enter; see 60 "0. Выход"; keys 3 Enter; appears "... item 3 waits for the update" 30 "Сначала закончи обновление"
    vm $OLD "printf '#!/bin/sh\ntruncate -s 100000 /boot/initrd.img-\$1\n' > /etc/kernel/postinst.d/zz-damage; chmod +x /etc/kernel/postinst.d/zz-damage; /etc/kernel/postinst.d/zz-damage $kernel"
    id=$(boot_id $OLD)
    keys Enter; see 60 "0. Выход"; keys 1 Enter; go_on
    appears "the start file of the next kernel is damaged, and making it again does not help: no restart" 400 "не читается"
    same "... there really was none" "$id" "$(boot_id $OLD)"
    vm $OLD 'rm /etc/kernel/postinst.d/zz-damage'
    go_on
    restarted $OLD "$id" "it can be made again: now the server restarts"
    same "... with the newer kernel" "$kernel" "$(vm $OLD uname -r)"
    updated $OLD
    ;;
  *) echo "unknown scenario: $SCENARIO"; exit 2 ;;
esac
finish
