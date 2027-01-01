#!/usr/bin/env bash
# live-check: looks at a server on which node-setup 1.1 has run, and says what is really in effect. Takes about half a minute.
#
#   bash /root/live-check.sh
#
# Read-only: it writes no file, installs nothing, starts, stops and loads nothing. It does not use the functions of node-setup:
# everything is asked from the kernel and the services themselves.
# The output holds no addresses, domains, keys, container names or host name, so it can be pasted into a chat.
# What it leaves behind: one line in the journal of SSH, because it asks the running SSH which ways of login it offers.
# No "set -e" and no "set -u": a check that fails or finds nothing is a result, and the next one has to run all the same.
shopt -s nullglob
export LC_ALL=C.UTF-8 PATH=$PATH:/usr/sbin:/sbin
if [ -n "${DEBUG:-}" ]; then set -u; else exec 2> /dev/null; fi # DEBUG is for the tests

PROGRAM=/usr/local/sbin/node-setup
FOR=1.1 # the version of node-setup that this check knows
SHA256=6e694eeb4fc31a5659406c3eb0672dbafc919f7450d3612f911fcf69ded4f334 # its node-setup.sh. tests/run.sh compares it with the file next to this one
STATE=/var/backups/node-setup
UNITS=/etc/systemd/system
ADDRESSES=/etc/node-setup/addresses
RULES=/etc/nftables.d/sysfilter.nft
SSH_FILE=/etc/ssh/sshd_config.d/00-local.conf
IPV6_FILE=/etc/sysctl.d/99-zz-no-ipv6.conf
SYSCTL_FILE=/etc/sysctl.d/99-zz-local.conf
GRUB=/boot/grub/grub.cfg
BOOT_MENU=/etc/default/grub.d/97-boot-menu.cfg
WORK=/run/node-setup-update        # what an update of the server is doing now
UPDATE=/var/lib/node-setup/update  # as long as it is there, the update is not finished
UPDATED=/var/lib/node-setup/updated # the last one that is
WINDOW=20 # seconds for the look at packets

if [ "$EUID" != 0 ]; then echo "Запусти от root: sudo bash $0"; exit 1; fi

# ---------- output ----------

HOST=$(hostname -s)
[ "${#HOST}" -ge 4 ] || HOST="" # too short: it would be found inside ordinary words
declare -A COUNT=([OK]=0 [LOOK]=0 [BAD]=0 [NONE]=0)
AGAIN=()

hide() { # nothing below prints addresses or the host name. This is the net under it
  local text
  text=$(sed -E 's/([0-9]{1,3}\.){3}[0-9]{1,3}/[адрес]/g; s/([0-9a-fA-F]{0,4}:){3,}[0-9a-fA-F]*/[адрес]/g')
  [ -z "$HOST" ] || text=${text//"$HOST"/[имя]}
  printf '%s\n' "$text"
}
wrap() { sed -E '/.{73}/ { s/(.{1,68})( +|$)/\1\n     /g; s/\n *$// }'; } # long lines go on below, a little to the right
line() { # <OK, LOOK, BAD or NONE> <name> <text>
  local text
  text=$(printf '%-4s %s: %s\n' "$1" "$2" "$3" | hide | wrap)
  COUNT[$1]=$((COUNT[$1] + 1))
  case $1 in LOOK | BAD) AGAIN+=("$text") ;; esac
  printf '%s\n' "$text"
}
title() { printf '== %s\n' "$1"; }
t() { local limit=$1; shift; timeout -k 1 "$limit" "$@" < /dev/null; } # <seconds> <command>: nothing may hang
active() { [ "$(t 5 systemctl is-active "$1")" = active ]; }
enabled() { [ "$(t 5 systemctl is-enabled "$1")" = enabled ]; }
number() { [[ ${1:-} =~ ^[0-9]+$ ]] && echo "$1" || echo 0; }
part() { awk -v a="$1" -v b="$2" 'BEGIN { printf "%.2f", (b > 0 ? a * 100 / b : 0) }' | tr . ,; } # <part> <all>: percent
out() { printf '%s\n' "$1"; } # into a pipe. "<<<" would do, but bash puts long texts into a file in /tmp first
join() { paste -sd , | sed 's/,/, /g'; }
item() { [ -z "$KNOWN" ] || echo ": node-setup, пункт $1"; } # <number>: where the menu helps. Other versions have other numbers
total() {
  printf '== Итог: OK %s, LOOK %s, BAD %s, NONE %s\n' "${COUNT[OK]}" "${COUNT[LOOK]}" "${COUNT[BAD]}" "${COUNT[NONE]}"
  if [ "${#AGAIN[@]}" = 0 ]; then echo "Замечаний нет."; else printf '%s\n' "${AGAIN[@]}"; fi
  echo "Конец проверки, $SECONDS с."
}

UP=$(cut -d. -f1 /proc/uptime)
BOOTED=$((EPOCHSECONDS - UP))
CARD=$(ip -4 route show default | awk '{ for (i = 1; i < NF; i++) if (!card && $i == "dev") card = $(i + 1) } END { print card }')
CPUS=$(nproc)
MEMORY=$(awk '$1 == "MemTotal:" { print int($2 / 1024) }' /proc/meminfo)
NET=/sys/class/net/$CARD
NOW=$(uname -r)
STOP="" # why this server should not be restarted now

echo "Проверка сервера, только чтение. Около $((WINDOW + 10)) секунд."

# ---------- an update that is under way ----------
# Half of what the rest looks at is changing then, and would look like a fault

title "node-setup"
VERSION=$(sed -n 's/^VERSION=//p' "$PROGRAM" | head -n 1 | tr -cd '0-9.')
KNOWN=""
if [ -z "$VERSION" ]; then line NONE Скрипт "не установлен"
elif [ "$VERSION" != "$FOR" ]; then line LOOK Скрипт "версия $VERSION, а эта проверка для $FOR: вайт-лист с файлом не сравнит"
else
  KNOWN=yes
  if [ "$(sha256sum < "$PROGRAM" | cut -d' ' -f1)" = "$SHA256" ]; then line OK Скрипт "$VERSION, файл не изменён"; else line LOOK Скрипт "$VERSION, но файл не тот, что на GitHub"; fi
fi
case $(t 5 systemctl is-active node-setup-update.service) in
  active | activating | deactivating | reloading)
    STEP=$(tail -n 1 "$WORK/steps" | sed 's/^[0-9:]* *//')
    line LOOK "Обновление сервера" "идёт прямо сейчас${STEP:+: $STEP}. Не перезагружай, он сделает это сам"
    echo "Остальное сейчас не проверить. Запусти проверку ещё раз через 15 минут."
    total
    exit 0 ;;
esac

# ---------- the look at packets, in the background from here on ----------
# The counter "foreign" of node-setup says how many packets were for an address that is not of this server, but not what they
# were. A raw socket with a filter in the kernel gets only these, 24 bytes of each: the header with the ports, no content.

# shellcheck disable=SC2016 # this is Python
LOOK='
import ctypes, os, re, socket, struct, subprocess, sys, time

card, seconds, local = sys.argv[1], float(sys.argv[2]), sys.argv[3:]

def dropped():
    if not os.path.exists("/etc/nftables.d/sysfilter.nft"):  # the question alone would load modules of the kernel
        return {}
    try:
        text = subprocess.run(["nft", "list", "counters", "table", "inet", "sysfilter"], capture_output=True, text=True, timeout=5).stdout
    except OSError:  # there is no nft
        return {}
    return {name: int(n) for name, n in re.findall(r"counter \W?(\w+)\W? \{\s*packets (\d+)", text)}

def steal():
    values = [int(v) for v in open("/proc/stat").readline().split()[1:9]]
    return values[7], sum(values)

def tracked():  # the statistics of the connection tracking, all processors together
    try:
        rows = [line.split() for line in open("/proc/net/stat/nf_conntrack")]
        return {name: sum(int(row[i], 16) for row in rows[1:]) for i, name in enumerate(rows[0])}
    except OSError:
        if not os.path.exists("/sys/module/nf_conntrack_netlink"):  # asking would load it. Docker needs it, so there it is loaded
            raise
    names = {9: "insert_failed", 10: "drop", 11: "early_drop"}  # as "conntrack -S" does it
    total = dict.fromkeys(names.values(), 0)
    with socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, 12) as link:
        link.settimeout(3)
        link.send(struct.pack("=IHHIIBBH", 20, 0x104, 0x301, 1, 0, 0, 0, 0))
        while True:
            data = link.recv(65536)
            while len(data) >= 16:
                size, kind = struct.unpack_from("=IH", data)
                if kind == 3:
                    return total
                if kind == 2:
                    raise OSError
                at = 20
                while at + 8 <= size:
                    length, name = struct.unpack_from("=HH", data, at)
                    if name in names:
                        total[names[name]] += struct.unpack_from("!I", data, at + 4)[0]
                    at += max(4, (length + 3) & ~3)
                data = data[(size + 3) & ~3:]

def kind(data):
    protocol = data[9]
    names = {1: "ICMP", 2: "IGMP", 89: "OSPF", 103: "PIM", 112: "VRRP"}
    if protocol not in (6, 17):
        return names.get(protocol, "протокол %d" % protocol)
    if data[0] & 15 != 5:
        return "прочее"
    port = struct.unpack_from("!H", data, 22)[0]
    udp = {67: "DHCP", 68: "DHCP", 137: "NetBIOS", 138: "NetBIOS", 1900: "SSDP", 1985: "HSRP", 3702: "WS-Discovery", 5353: "mDNS", 5355: "LLMNR", 5678: "MikroTik"}
    return udp.get(port, "UDP %d" % port) if protocol == 17 else "TCP %d" % port

code = [(0x20, 0, 0, 16)]  # the destination address
for i, address in enumerate(local):
    code.append((0x15, len(local) - i, 0, struct.unpack("!I", socket.inet_aton(address))[0]))
code += [(0x06, 0, 0, 24), (0x06, 0, 0, 0)]  # not one of ours: 24 bytes of it. Ours: nothing
code = b"".join(struct.pack("HBBI", *c) for c in code)
memory = ctypes.create_string_buffer(code)
tap = socket.socket(socket.AF_PACKET, socket.SOCK_DGRAM, 0)
tap.setsockopt(socket.SOL_SOCKET, 26, struct.pack("HP", len(code) // 8, ctypes.addressof(memory)))
first, busy = dropped(), steal()
tap.bind((card, 0x0800))
end = time.monotonic() + seconds
counts, kinds, senders = {"shouted": 0, "ours": 0, "others": 0}, {}, set()
while (left := end - time.monotonic()) > 0:
    tap.settimeout(left)
    try:
        data, about = tap.recvfrom(24)
    except TimeoutError:
        break
    if len(data) < 20 or (len(data) == 24 and data[9] == 17 and data[20:24] == b"\0\x43\0\x44"):
        continue  # answers of DHCP servers pass the firewall before this rule
    counts[{0: "ours", 1: "shouted", 2: "shouted"}.get(about[2], "others")] += 1
    if about[2] in (0, 1, 2):  # the others stop before the firewall
        kinds[kind(data)] = kinds.get(kind(data), 0) + 1
        senders.add(data[12:16])
last, busy2 = dropped(), steal()
for name in ("broken", "foreign"):
    if name in first and name in last:  # one of the two readings can fail
        print(name, max(0, last[name] - first[name]))
for name in counts:
    print(name, counts[name])
print("senders", len(senders))
print("kinds", ", ".join("%s %d" % (k, n) for k, n in sorted(kinds.items(), key=lambda k: -k[1])[:4]))
print("steal %.1f" % ((busy2[0] - busy[0]) * 100 / max(1, busy2[1] - busy[1])))
try:
    after = tracked()
    for name in ("insert_failed", "drop", "early_drop"):
        print(name, after.get(name, 0))
except (OSError, ValueError):
    pass
print("done yes")
'
LOCAL=()
for address in $(ip -4 -o addr show | awk '{ sub("/.*", "", $4); print $4 }'); do LOCAL+=("$address"); done
exec 3< <(t $((WINDOW + 15)) python3 -I -B -c "$LOOK" "$CARD" "$WINDOW" "${LOCAL[@]}")

# ---------- node-setup ----------

RUN=$STATE/last PENDING=""
ITEMS=$(sed -n 's/^ITEMS=//p' "$RUN/run.conf" | tr -cs 'a-z0-9' '\n' | sed 's/^ssh$/SSH/; s/^ipv6$/IPv6/; s/^settings$/настройки/; s/^kernel$/ядро/' | grep . | join)
NAME=$(readlink "$RUN") NAME=${NAME##*/}
DATE="${NAME:8:2}.${NAME:5:2}"
if [ -L "$UNITS/timers.target.wants/node-setup-undo.timer" ]; then
  LIMIT=$(cat "$UNITS/node-setup-undo.timer" /run/systemd/system/node-setup-undo.timer.d/*.conf | sed -n 's/^OnBootSec=\([0-9][0-9]*\)$/\1/p' | tail -n 1)
  LEFT=$((($(number "$LIMIT") - UP) / 60))
  if [ "$(sed -n 's/^BOOT=//p' "$RUN/run.conf")" = "$(< /proc/sys/kernel/random/boot_id)" ]; then WHEN="записаны, но перезагрузки ещё не было"; else WHEN="не подтверждены: набери node-setup, выбери «Оставить всё»"; fi
  PENDING=yes
  line BAD Изменения "$WHEN. Откат через $((LEFT > 0 ? LEFT : 0)) мин"
elif [ -z "$NAME" ]; then line NONE Изменения "ничего не применялось"
elif [ -e "$RUN/undone" ]; then line LOOK Изменения "от $DATE не подтвердили, старое вернулось само"
elif [ -e "$RUN/kept" ]; then line OK Изменения "от $DATE оставлены: $ITEMS"
else line BAD Изменения "от $DATE оборвались на середине"; fi
if [ "$(t 5 systemctl is-active node-setup-undo.service)" = activating ]; then line BAD "Таймер отката" "сработал: старое возвращается, сервер перезагрузится"
elif [ -L "$UNITS/timers.target.wants/node-setup-undo.timer" ]; then : # said above
elif active node-setup-undo.timer; then line BAD "Таймер отката" "включён, хотя подтверждать нечего"
else line OK "Таймер отката" "выключен"; fi

fact() { sed -n "s/^$2=//p" "$1" | tail -n 1 | tr -d "\\\\'"; } # <file> <name>: "name=value"
UNSEEN=$(sed -n 's/^Не отвечает|.*/один из источников не ответил/p; s/^Нет источника|.*/нет источника исправлений безопасности/p; s/^Не ставится|.*/часть пакетов не ставится/p; s/^apt .*/apt не смог всё посчитать/p' "$UPDATED/unseen" | join)
if [ -e "$UPDATE" ]; then
  FAULT=$(head -n 1 "$UPDATE/fault" | sed 's/ Подробности:.*//') NEXT_BOOT=$(fact "$UPDATE/restart" NEXT_BOOT) EXPECTED=$(fact "$UPDATE/restart" NEXT_KERNEL)
  if [ -n "$FAULT" ]; then :
  elif [ -z "$NEXT_BOOT" ] || [ "$NEXT_BOOT" = "$(< /proc/sys/kernel/random/boot_id)" ]; then FAULT="Оборвалось на середине."
  elif [ "$EXPECTED" != "$NOW" ]; then FAULT="Работает ядро $NOW, а должно $EXPECTED."; fi
  if [ -n "$FAULT" ]; then
    STOP="обновление не закончено"
    line BAD "Обновление сервера" "не закончено. $FAULT Не перезагружай, набери node-setup"
  else line LOOK "Обновление сервера" "сделано. Набери node-setup, он покажет итог и закроет его"; fi
elif [ -s "$WORK/result" ]; then line LOOK "Обновление сервера" "последняя попытка не удалась. $(head -n 1 "$WORK/result")"
elif [ ! -e "$UPDATED/before" ]; then line NONE "Обновление сервера" "ещё не было"
elif [ -n "$UNSEEN" ]; then line LOOK "Обновление сервера" "от $(date -r "$UPDATED/before" +%d.%m), но видно было не всё: $UNSEEN"
else line OK "Обновление сервера" "от $(date -r "$UPDATED/before" +%d.%m), закончено"; fi

if [ -n "$KNOWN" ]; then # these can hold addresses, names from the white list or a key
  PRIVATE=()
  for file in /var/log/node-setup.{log,journal} "$ADDRESSES" "$RULES" "$STATE" "$WORK" "$UPDATE" "$UPDATED" /root/outbound.json; do [ ! -e "$file" ] || PRIVATE+=("$file"); done
  if [ "${#PRIVATE[@]}" != 0 ]; then
    SHOWN=$(find "${PRIVATE[@]}" -maxdepth 0 \( ! -user root -o -perm /077 \) -printf '%p\n' | join)
    if [ -z "$SHOWN" ]; then line OK "Закрытые файлы" "вайт-лист, журналы и копии видит только root"; else line LOOK "Закрытые файлы" "видит не только root: $SHOWN"; fi
  fi
fi

# ---------- the system ----------

title "Система"
line OK Сервер "$(sed -n 's/^PRETTY_NAME=//p' /etc/os-release | tr -d '"'), $(t 5 systemd-detect-virt), CPU $CPUS, $MEMORY МБ"
AGE="$((UP / 86400)) д $((UP % 86400 / 3600)) ч $((UP % 3600 / 60)) мин"

START=$(t 5 systemctl is-system-running)
FAILED=$(t 5 systemctl list-units --state=failed --no-legend --plain | awk '{ print $1 }' | sed -E 's/@.*//; s/\.(service|socket|timer|mount|target|path|scope|slice|swap|device|automount)$//; /\./s/.*/[имя]/' | head -n 4 | join)
case $START in
  running) line OK Службы "запуск закончен, упавших нет" ;;
  degraded) line LOOK Службы "есть упавшие: $FAILED" ;;
  starting | initializing) line LOOK Службы "сервер ещё запускается" ;;
  *) line BAD Службы "состояние ${START:-неизвестно}${FAILED:+, упали: $FAILED}" ;;
esac

# Whole words: "debug:" is no "BUG:", and "Opts: errors=remount-ro" is how some kernels report a mounted disk
SERIOUS='out of memory: kill|oom-kill:|I/O error|EXT4-fs error|BTRFS (error|critical)|XFS .*corrupt|remounting filesystem read-only|soft lockup - |hard LOCKUP on|blocked for more than|\bBUG: |kernel BUG at|\bOops: |general protection fault|Call Trace:|NETDEV WATCHDOG|Unit Hang|\[Hardware Error\]|table full, dropping|detected.* stall'
NO_DRIVE='dev (fd0|sr0)|^floppy|callbacks suppressed' # many virtual servers have a floppy drive in name only
MESSAGES=$(t 10 journalctl -k -b -q --no-pager -o cat)
MINOR=$(t 10 journalctl -k -b -q --no-pager -o cat -p 3 | grep -vE "$NO_DRIVE" | grep -c .)
FOUND=$(out "$MESSAGES" | grep -iE "$SERIOUS" | grep -vE "$NO_DRIVE")
if [ -z "$MESSAGES" ]; then line LOOK "Журнал ядра" "не читается"
elif [ -z "$FOUND" ]; then line OK "Журнал ядра" "серьёзного нет, мелких сообщений $MINOR"
else
  out "$FOUND" | head -n 3 | hide | cut -c 1-300 | sed -E 's/^(.{0,66}).*/     \1/' # first hidden, then cut: half an address would not be found
  line BAD "Журнал ядра" "серьёзных строк $(out "$FOUND" | grep -c .), первые три выше"
fi

# shellcheck disable=SC2016 # the names in ${} are for dpkg
HALF=$(t 10 dpkg-query -W -f '${db:Status-Abbrev}|${Package}\n' | awk -F'|' 'substr($1, 2, 1) !~ /[inc]/ || substr($1, 3, 1) == "R" { print $2 }' | head -n 4 | join)
if [ -n "$HALF" ]; then
  STOP=${STOP:-"не закончена установка пакетов"}
  LOCKS=" $(stat -c %i /var/lib/dpkg/lock* | paste -sd ' ') " # whoever installs holds one of them
  if awk -v files="$LOCKS" '{ sub(/.*:/, "", $6); if ($2 == "POSIX" && index(files, " " $6 " ")) held = 1 } END { exit !held }' /proc/locks; then line LOOK Пакеты "прямо сейчас идёт установка, проверь ещё раз через 5 минут"
  else line BAD Пакеты "установка оборвалась: $HALF"; fi
fi
# The same question as item 1 of the menu asks, so the numbers are the same. The two empty names: otherwise apt would write its cache anew. -s only reckons
if [ -n "$HALF" ]; then line NONE "Ждёт обновления" "не посчитать, пока не закончена установка"
elif ! LIST=$(t 25 apt-get -s -o Debug::NoLocking=1 -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache= -o APT::Get::Remove=false upgrade --with-new-pkgs); then line LOOK "Ждёт обновления" "apt не может посчитать"
else
  read -r WAITING URGENT < <(out "$LIST" | awk '$1 == "Inst" { all++; if (substr($0, index($0, "(")) ~ /-security[, )]/) safe++ } END { print all + 0, safe + 0 }')
  SINCE=$(stat -c %Y /var/lib/apt/lists/*Release | sort -n | tail -n 1)
  DAYS=$(((EPOCHSECONDS - $(number "$SINCE")) / 86400))
  if [ -z "$SINCE" ]; then line LOOK "Ждёт обновления" "список пакетов ещё не скачан, поэтому не видно$(item 1)"
  elif [ "$URGENT" -gt 0 ]; then line LOOK "Ждёт обновления" "пакетов $WAITING, из них безопасность $URGENT$(item 1)"
  elif [ "$DAYS" -gt 14 ]; then line LOOK "Ждёт обновления" "список пакетов старый, дней $DAYS, поэтому не видно$(item 1)"
  else line OK "Ждёт обновления" "пакетов $WAITING, исправлений безопасности среди них нет"; fi
fi

# ---------- kernel and next start ----------

title "Ядро и следующий старт"
KERNELS=(/boot/vmlinuz-*xanmod*) ALL_KERNELS=(/boot/vmlinuz-*)
NEWEST=$(printf '%s\n' "${KERNELS[@]#/boot/vmlinuz-}" | sort -V | tail -n 1)
# What GRUB starts by itself. Certain is only its first entry: with no choice, with 0, or with the name of this entry. GRUB 2.14 can keep a part of its choice outside of the file
CHOSEN=$(t 5 grub-editenv /boot/grub/grubenv list || sed 's/^env_block=.*/next_entry=?/' /boot/grub/grubenv) # if its own program does not show that part, it can hold a one-time choice
read -r SURE NEXT < <(awk -v saved="$(out "$CHOSEN" | sed -n 's/^saved_entry=//p' | tail -n 1)" -v once="$(out "$CHOSEN" | grep -c '^next_entry=.')" -v quote="'" '
  /set default=/ && !/next_entry/ { sub(/^[^"]*"/, ""); sub(/"[^"]*$/, ""); choice[++n] = ($0 == "${saved_entry}" ? saved : $0); next }
  /^[ \t]*menuentry / && !entry { entry = 1; name = $0 }
  entry == 1 && /^}/ { entry = 2 }
  entry == 1 && !kernel && $1 ~ /^linux(16|efi)?$/ { kernel = $2; sub(/.*vmlinuz-/, "", kernel) }
  END { sure = once ? "no" : "yes"; for (i in choice) if (choice[i] !~ /^0?$/ && (choice[i] ~ /^[ \t]*[0-9]/ || !index(name, quote choice[i] quote))) sure = "no"; print sure, kernel }' "$GRUB")
SPARE=$(awk '$1 ~ /^linux(16|efi)?$/ { sub(/.*vmlinuz-/, "", $2); print $2 }' "$GRUB" | sort -uV | while read -r name; do [ "$name" = "$NEXT" ] || [ ! -s "/boot/vmlinuz-$name" ] || [ ! -s "/boot/initrd.img-$name" ] || echo "$name"; done | tail -n 1)
MODULE=$(readlink "$NET/device/driver/module" || readlink "$NET/device/driver") MODULE=${MODULE##*/}

if [[ $NOW == *xanmod* ]]; then line OK Ядро "$NOW, новое"
elif [ -z "$NEWEST" ]; then line NONE Ядро "$NOW, новое не ставилось"
elif [ "$(cat /var/lib/node-setup/kernel)" = "$NEWEST" ]; then line OK Ядро "$NOW, а новое $NEWEST ещё не запущено"
else STOP=${STOP:-"новое ядро встало не до конца"}; line BAD Ядро "новое $NEWEST встало не до конца$(item 3)"; fi

if [ -z "$NEXT" ] || [ "$SURE" != yes ]; then
  if [ -z "$NEWEST" ]; then line NONE "Следующий старт" "ядро выбирает настройка провайдера"; else line LOOK "Следующий старт" "какое ядро, решает не наш порядок"; fi
  NEXT=""
elif [ ! -s "/boot/vmlinuz-$NEXT" ] || [ ! -s "/boot/initrd.img-$NEXT" ]; then STOP=${STOP:-"у следующего ядра нет файлов"}; line BAD "Следующий старт" "нет файлов ядра $NEXT"
elif [ "$NEXT" != "$NOW" ] && [ -n "$MODULE" ] && ! modinfo -k "$NEXT" "$MODULE" > /dev/null; then STOP=${STOP:-"в следующем ядре нет драйвера сетевой карты"}; line BAD "Следующий старт" "в ядре $NEXT нет драйвера сетевой карты"
elif [ -n "$NEWEST" ] && [ "$NEXT" != "$NEWEST" ]; then line LOOK "Следующий старт" "запустится $NEXT, а не новое $NEWEST"
elif [ "$NEXT" = "$NOW" ]; then line OK "Следующий старт" "то же ядро, файлы на месте"
else line OK "Следующий старт" "ядро $NEXT, файлы на месте"; fi

# If the next kernel does not start, somebody has to choose this one in the menu of GRUB, in the web console
SHOWS=$(sed -nE 's/^[ \t]*set timeout=(-?[0-9]+)$/\1/p' "$GRUB" | sort -n | head -n 1)
if [ ! -e "$BOOT_MENU" ]; then line NONE "Запасное ядро" "меню при старте настроил провайдер"
elif [ -z "$SPARE" ] && [ -z "$NEWEST" ]; then line NONE "Запасное ядро" "на диске только одно"
elif [ -z "$SPARE" ]; then line LOOK "Запасное ядро" "его нет: если новое не запустится, поможет только снимок или переустановка"
elif [ "$(number "$SHOWS")" = 0 ] || grep -qE 'set timeout_style=(hidden|countdown)' "$GRUB"; then line LOOK "Запасное ядро" "$SPARE, но меню при старте не видно"
else line OK "Запасное ядро" "$SPARE, в меню при старте, $SHOWS секунд"; fi

# The best proof for the next start: it reads the same files as the last one, which has worked
CHANGED=$(find "/boot/vmlinuz-$NEXT" "/boot/initrd.img-$NEXT" "$GRUB" /etc/fstab /etc/nftables.conf "$RULES" /etc/ssh/sshd_config /etc/ssh/sshd_config.d /etc/sysctl.conf /etc/sysctl.d /etc/netplan /etc/network \
  /etc/modules-load.d /etc/udev/rules.d "$UNITS"/node-setup-tune.service "$UNITS"/nftables.service.d -type f -newermt "@$((BOOTED + 5))" -printf '%f\n' | sed 's/^initrd.img-.*/стартовый файл ядра/; s/^vmlinuz-.*/ядро/' | sort -ru | head -n 4 | join) # in reverse the Russian words come first, so the kernel is never cut off
if [ -n "$STOP" ]; then line NONE "Файлы старта" "проверять рано, $STOP"
elif [ -n "$NEXT" ] && [ "$NEXT" != "$NOW" ]; then line NONE "Файлы старта" "с этим ядром сервер ещё не запускался"
elif [ -z "$CHANGED" ]; then line OK "Файлы старта" "те же, с которыми сервер уже запустился"
elif [[ $CHANGED == *ядр* ]]; then line LOOK "Файлы старта" "обновились после последнего старта: $CHANGED"
else line OK "Файлы старта" "новее последнего старта: $CHANGED"; fi

if command -v grub-script-check > /dev/null && ! t 10 grub-script-check "$GRUB"; then STOP=${STOP:-"ошибка в файле GRUB"}; line BAD GRUB "ошибка в его файле"
else line OK GRUB "файл без ошибок, ядер на диске ${#ALL_KERNELS[@]}, из них новых ${#KERNELS[@]}"; fi

LOST=""
enabled ssh.service || enabled ssh.socket || enabled sshd.service || LOST+=" SSH"
[ ! -e "$RULES" ] || enabled nftables || LOST+=" firewall"
[ ! -e "$SYSCTL_FILE" ] || enabled node-setup-tune.service || LOST+=" настройка-карты"
! command -v docker > /dev/null || enabled docker || LOST+=" Docker"
if [ -z "$LOST" ]; then line OK Автозапуск "всё нужное включится само"; else STOP=${STOP:-"не всё включится само"}; line BAD Автозапуск "не включится:$LOST"; fi
if t 5 findmnt --verify > /dev/null; then line OK "Диски при старте" "/etc/fstab без ошибок"; else STOP=${STOP:-"ошибка в /etc/fstab"}; line LOOK "Диски при старте" "ошибка в /etc/fstab"; fi
HOW=$(item 1)
[ -z "$PENDING" ] || HOW="" # then the menu has only one question
if [ -n "$STOP" ]; then line LOOK Перезагрузка "пока нельзя: $STOP"
elif [ -n "$NEXT" ] && [ "$NEXT" != "$NOW" ]; then line LOOK Перезагрузка "нужна, ждёт ядро $NEXT$HOW"
elif [ -e /run/reboot-required ]; then line LOOK Перезагрузка "нужна после обновлений$HOW"
else line OK Перезагрузка "не нужна, работает $AGE"; fi

# ---------- security ----------

title "Безопасность"
SESSION="" PID=$$
while [ -z "$SESSION" ] && [ "$PID" -gt 1 ]; do # also behind sudo
  SESSION=$(tr '\0' '\n' < "/proc/$PID/environ" | sed -n 's/^SSH_CONNECTION=//p')
  PID=$(awk '$1 == "PPid:" { print $2 }' "/proc/$PID/status")
  [ -n "$PID" ] || break
done
read -r CLIENT _ _ LOGIN_PORT <<< "$SESSION"

CONFIG=$(t 5 sshd -T)
says() { out "$CONFIG" | awk -v key="$1" '$1 == key { print $2 }' | sort -un | paste -sd ' '; }
OPEN=$(ss -Hltnp | grep '"sshd"' | awk '{ print $4 }' | grep -vE '^(127\.|\[::1\])' | sort -u)
PORTS=$(out "$OPEN" | awk -F: '{ print $NF }' | sort -un | paste -sd ' ')
PORT=${PORTS%% *} PORT=${PORT:-${LOGIN_PORT:-22}}
# The running SSH itself lists its ways of login when it refuses "none". Only this one looks at the service, not at its files
WAYS=$(t 8 ssh -F none -n -o BatchMode=yes -o PreferredAuthentications=none -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=4 -p "$PORT" root@127.0.0.1 true 2>&1 | sed -n 's/.*Permission denied (\(.*\)).*/\1/p')
if [ -z "$WAYS" ]; then WAYS=$([ "$(says passwordauthentication)$(says kbdinteractiveauthentication)" = nono ] && echo publickey || echo password); fi
OWNER=$(getent passwd "$(cat /proc/self/loginuid)" | cut -d: -f6)
KEYS=$(ssh-keygen -lf "${OWNER:-/root}/.ssh/authorized_keys" | wc -l)
if [ "$WAYS" != publickey ]; then
  if [ -e "$SSH_FILE" ]; then line BAD SSH "порт $PORTS, вход по паролю ещё разрешён"; else line NONE SSH "порт $PORTS, пароль разрешён, скрипт его не менял"; fi
elif [ "$KEYS" = 0 ]; then line BAD SSH "порт $PORTS, только ключ, но ключей 0: не закрывай окно"
elif [ -n "$CONFIG" ] && [ "$(says port)" != "$PORTS" ]; then line LOOK SSH "открыт порт $PORTS, а в файлах порт $(says port)"
else line OK SSH "порт $PORTS, служба пускает только по ключу, ключей $KEYS"; fi
if [ -z "$LOGIN_PORT" ]; then line LOOK "Твой вход" "не через SSH, проверить его нельзя"; else line OK "Твой вход" "через SSH, порт $LOGIN_PORT"; fi

if [ ! -d /proc/sys/net/ipv6 ]; then line OK IPv6 "выключен в самом ядре"
else
  SIX=$(ip -6 -o addr show | awk '$2 != "lo"' | grep -c .) WAYS6=$(ip -6 route show table all | grep -vcE ' dev lo( |$)')
  CARDS6=0
  for file in /proc/sys/net/ipv6/conf/*/disable_ipv6; do [[ $file == */lo/* ]] || [ "$(< "$file")" = 1 ] || CARDS6=$((CARDS6 + 1)); done
  if [ "$SIX$WAYS6$CARDS6" = 000 ]; then line OK IPv6 "выключен: адресов 0, маршрутов 0"
  elif [ -e "$IPV6_FILE" ]; then line BAD IPv6 "остался: адресов $SIX, маршрутов $WAYS6, карт $CARDS6"
  else line NONE IPv6 "включён, скрипт его не менял"; fi
fi

LISTED=$(awk 'NF && $1 !~ /^#/ { print $1 }' "$ADDRESSES" | sort -u) # first the address, then a name with any words
MIXED=$(out "$LISTED" | grep . | grep -vcE '^([0-9]{1,3}\.){3}[0-9]{1,3}$')
OWN=$(ip -4 route get 1.1.1.1 | sed -nE 's/.* src ([0-9.]+).*/\1/p') # what the kernel would take as the sender. Nothing is sent
TABLE=""
if [ -e "$RULES" ] || grep -q "^nf_tables " /proc/modules; then TABLE=$(t 5 nft -t list table inet sysfilter); fi
if [ -z "$TABLE" ] && [ ! -e "$RULES" ]; then line NONE Firewall "не включался"
else
  WHY=""
  [[ $TABLE == *"hook prerouting"* && $TABLE == *"hook output"* ]] || WHY+=", правила не загружены"
  active nftables || WHY+=", служба не работает"
  enabled nftables || WHY+=", после старта сам не включится"
  [ -z "$(t 5 systemctl show -P ExecStop nftables)" ] || WHY+=", остановка службы сотрёт правила"
  grep -q "$RULES" /etc/nftables.conf || WHY+=", после старта не загрузится"
  t 10 nft -c -f /etc/nftables.conf || WHY+=", файл правил с ошибкой"
  if [ -n "$WHY" ]; then line BAD Firewall "${WHY#, }"; else line OK Firewall "действует, после старта загрузится снова"; fi
  if grep -qsx 'ENABLED=yes' /etc/ufw/ufw.conf; then line LOOK UFW "включён второй фаервол"; fi
  LOADED=$(t 5 nft list set inet sysfilter allowed | grep -oE '[0-9]+(\.[0-9]+){3}' | sort -u)
  WHO="" SIZE=$(out "$LOADED" | grep -c .)
  if out "$LOADED" | grep -qxF "${CLIENT:-none}"; then WHO=", твой среди них"; fi
  if out "$LOADED" | grep -qxF "${OWN:-none}"; then WHO=${WHO:+", твой и этого сервера среди них"} WHO=${WHO:-", этого сервера среди них"}; fi
  if [ -n "$KNOWN" ] && [ "$MIXED" != 0 ]; then line BAD Вайт-лист "строк не с адреса: $MIXED, а нужно сначала адрес, потом название$(item 7)"
  elif [ -n "$KNOWN" ] && [ "$LISTED" != "$LOADED" ]; then line BAD Вайт-лист "в файле $(out "$LISTED" | grep -c .), действуют $SIZE, они разные$(item 7)"
  elif [ -n "$CLIENT" ] && [[ $WHO != *твой* ]]; then line BAD Вайт-лист "адресов $SIZE, ТВОЕГО нет: не закрывай окно$(item 7)"
  else line OK Вайт-лист "адресов $SIZE, действуют все$WHO"; fi
fi

# ---------- network ----------

title "Сеть и карта"
DRIVER=$(readlink "$NET/device/driver") DRIVER=${DRIVER##*/}
QUEUES=("$NET"/queues/rx-*)
CHANNELS=$(t 5 ethtool -l "$CARD" | awk '$1 == "Combined:" && $2 ~ /^[0-9]+$/ { print $2; exit }')
line OK Карта "${DRIVER:-без драйвера}, MTU $(cat "$NET/mtu"), очередей ${#QUEUES[@]}${CHANNELS:+ из $CHANNELS}"

read -r RX_MOST TX_MOST RX TX < <(t 5 ethtool -g "$CARD" | awk '$1 == "RX:" || $1 == "TX:" { printf "%s ", $2 } END { print "" }')
if ! [[ ${RX_MOST:-} =~ ^[0-9]+$ && ${RX:-} =~ ^[0-9]+$ ]]; then line NONE Буферы "карта их не показывает"
elif [ "$RX" -lt $((RX_MOST < 4096 ? RX_MOST : 4096)) ] && [ -e "$SYSCTL_FILE" ] && [ "$DRIVER" != hv_netvsc ]; then line LOOK Буферы "приём $RX из $RX_MOST, отдача $TX из $TX_MOST"
else line OK Буферы "приём $RX из $RX_MOST, отдача $TX из $TX_MOST"; fi

FEATURES=$(t 5 ethtool -k "$CARD")
feature() { out "$FEATURES" | awk -v name="$1:" '$1 == name { print $2 }'; }
fits() { out "$FEATURES" | awk -v name="$1:" -v want="$2" '$1 == name && ($2 == want || $3 == "[fixed]") { ok = 1 } END { exit !ok }'; } # <feature> <on or off>: or the card does not let anybody change it
if [ -z "$FEATURES" ]; then line NONE "Функции карты" "ethtool их не показывает"
elif [ ! -e "$SYSCTL_FILE" ] || { fits generic-receive-offload on && fits large-receive-offload off; }; then line OK "Функции карты" "GRO $(feature generic-receive-offload), LRO $(feature large-receive-offload), TSO $(feature tcp-segmentation-offload), GSO $(feature generic-segmentation-offload)"
else line LOOK "Функции карты" "GRO $(feature generic-receive-offload) (нужно on), LRO $(feature large-receive-offload) (нужно off)"; fi

if [ ! -e "$SYSCTL_FILE" ]; then line NONE "Настройка карты" "не применялась"
else
  WHY=""
  active node-setup-tune.service || WHY+=", служба не отработала"
  REFUSED=$(t 5 journalctl -u node-setup-tune -b -q --no-pager -o cat | sed -n 's/.*refused: \([0-9]*\).*/\1/p' | tail -n 1)
  [ "$(number "$REFUSED")" = 0 ] || WHY+=", карта приняла не всё"
  QUEUE=$(tc qdisc show dev "$CARD" | awk '$2 ~ /^(fq|noqueue)$/ { print $2; exit }') # a bond or a bridge has none, its cards do
  [ -n "$QUEUE" ] || WHY+=", очередь не fq"
  [ "$(cat "$NET/tx_queue_len")" = 10000 ] || WHY+=", длина очереди $(cat "$NET/tx_queue_len")"
  SPREAD=$(tr -d '0,\n' < "$NET/queues/rx-0/rps_cpus")
  if [ "$CPUS" -le 1 ]; then SPREAD="CPU один"; elif [ "${#QUEUES[@]}" -ge "$CPUS" ]; then SPREAD="делит сама карта"; elif [ -n "$SPREAD" ]; then SPREAD="на все CPU"; else WHY+=", работа на одном CPU"; fi
  if [ -z "$WHY" ]; then line OK "Настройка карты" "очередь $QUEUE, длина 10000, работа: $SPREAD"; else line LOOK "Настройка карты" "${WHY#, }"; fi
fi

stat_of() { number "$(cat "$NET/statistics/$1")"; }
RECEIVED=$(stat_of rx_packets)
ERRORS=$(($(stat_of rx_errors) + $(stat_of tx_errors) + $(stat_of rx_missed_errors) + $(stat_of rx_fifo_errors)))
if [ "$ERRORS" -gt $(((RECEIVED + $(stat_of tx_packets)) / 10000)) ]; then line LOOK "Ошибки карты" "$ERRORS на $RECEIVED принятых пакетов"
else line OK "Ошибки карты" "$ERRORS, принято пакетов $RECEIVED, пропущено ненужных $(stat_of rx_dropped)"; fi

LATE=0 SQUEEZED=0 WORKED=0
while read -r a b c _; do WORKED=$((WORKED + 16#$a)) LATE=$((LATE + 16#$b)) SQUEEZED=$((SQUEEZED + 16#$c)); done < /proc/net/softnet_stat
if [ "$LATE" -gt 0 ] || [ "$SQUEEZED" -gt $((WORKED / 1000 + 10)) ]; then line LOOK "Разбор пакетов" "потеряно $LATE, не успел за раз $SQUEEZED из $WORKED"
else line OK "Разбор пакетов" "потеряно 0, не успел за раз $SQUEEZED из $WORKED"; fi

snmp() { awk -v group="$1:" -v key="$2" '$1 == group { if (!seen) { for (i = 2; i <= NF; i++) if ($i == key) at = i; seen = 1 } else if (at) { print $at; exit } }' /proc/net/snmp /proc/net/netstat; }
SENT=$(number "$(snmp Tcp OutSegs)") REPEATED=$(number "$(snmp Tcp RetransSegs)") FULL=$(number "$(snmp TcpExt ListenOverflows)")
if [ "$FULL" -gt 100 ] || { [ "$SENT" -gt 10000 ] && [ $((REPEATED * 20)) -gt "$SENT" ]; }; then MARK=LOOK; else MARK=OK; fi
line $MARK TCP "повторов $(part "$REPEATED" "$SENT") %, отказов из-за полной очереди $FULL"
LIVE=$(ss -Htin state established)
WITH=$(out "$LIVE" | grep -cE '(^|[[:space:]])bbr( |$)')
ALL=$(out "$LIVE" | grep -c 'rto:')
if [ ! -e "$SYSCTL_FILE" ] || [ "$ALL" = 0 ]; then MARK=NONE; elif [ "$WITH" = 0 ]; then MARK=LOOK; else MARK=OK; fi
if [ $MARK = NONE ]; then line NONE "BBR на деле" "не включён или нет соединений"; else line $MARK "BBR на деле" "у $WITH из $ALL соединений"; fi

if t 5 getent ahostsv4 ubuntu.com > /dev/null; then line OK DNS "работает"; else line BAD DNS "сервер не находит адреса сайтов"; fi
SITES=("Google|https://www.google.com/generate_204" "GitHub|https://github.com/" "Docker|https://download.docker.com/" "Docker-Hub|https://registry-1.docker.io/v2/")
visit() { # <name|address>: its name, and by how many seconds the clock here differs from the clock there
  local answer date
  answer=$(t 9 curl -sI -m 8 "${1#*|}") || return
  date=$(out "$answer" | sed -n 's/^[Dd]ate: //p' | tr -d '\r' | head -n 1)
  echo "${1%%|*} $((EPOCHSECONDS - $(date -d "$date" +%s)))"
}
if ! command -v curl > /dev/null; then line NONE "Выход в интернет" "нет curl, проверить нечем"; ANSWERS=""
else
  ANSWERS=$(for site in "${SITES[@]}"; do visit "$site" & done; wait)
  SILENT=$(for site in "${SITES[@]}"; do out "$ANSWERS" | grep -q "^${site%%|*} " || echo "${site%%|*}"; done | join)
  if [ -z "$ANSWERS" ]; then line BAD "Выход в интернет" "по HTTPS не ответил никто"
  elif [ -n "$SILENT" ]; then line LOOK "Выход в интернет" "HTTPS работает, но не ответили: $SILENT"
  else line OK "Выход в интернет" "HTTPS: Google, GitHub, Docker, Docker Hub"; fi
fi
SYNC=""
if [ -e /run/systemd/timesync/synchronized ] || t 5 chronyc -n tracking | grep -q 'Leap status *: Normal'; then SYNC=yes; fi
OFF=$(out "$ANSWERS" | awk 'NF == 2 { d = $2 < 0 ? -$2 : $2; if (best == "" || d < best) best = d } END { print best }')
if [ "$(number "$OFF")" -gt 30 ]; then line BAD Время "часы ушли на $OFF с"
elif [ -z "$SYNC" ] || [ "$(number "$OFF")" -gt 3 ]; then line LOOK Время "синхронизации не видно, разница ${OFF:-?} с"
else line OK Время "синхронизируется, разница ${OFF:-?} с"; fi

# ---------- settings and memory ----------

title "Настройки и память"
if [ ! -e "$SYSCTL_FILE" ]; then line NONE Настройки "не применялись"
else
  ALL=1 WRONG=""
  while read -r name _ value; do
    [[ $name == [a-z]* ]] || continue # the headings of the groups begin with #
    ALL=$((ALL + 1))
    for file in /proc/sys/${name//.//}; do # a * in the name stands for every card
      now=()
      read -ra now < "$file"
      [ "${now[*]}" = "$value" ] || { WRONG+="$name"$'\n'; break; }
    done
  done < "$SYSCTL_FILE"
  # The kernel writes neighbours as 1080-1081, so every port is looked for in its ranges. One of SSH below the range of outgoing connections needs no protection
  read -r LOW _ < /proc/sys/net/ipv4/ip_local_port_range
  for port in 1080 3090 9443 10899 $(out "$PORTS" | tr ' ' '\n' | awk -v low="$LOW" '$1 >= low + 0'); do
    tr ',' '\n' < /proc/sys/net/ipv4/ip_local_reserved_ports | awk -F- -v port="$port" 'NF && port + 0 >= $1 + 0 && port + 0 <= $NF + 0 { found = 1 } END { exit found ? 0 : 1 }' || { WRONG+="ip_local_reserved_ports"$'\n'; break; }
  done
  BADLY=$(out "$WRONG" | grep -c .)
  if [ "$BADLY" = 0 ]; then line OK Настройки "действуют $ALL из $ALL"; else line LOOK Настройки "$((ALL - BADLY)) из $ALL, нет: $(out "$WRONG" | grep . | head -n 3 | join)"; fi
  LIMITS="$(ulimit -Hn) $(t 5 systemctl show -P DefaultLimitNOFILE) $(t 5 systemctl show -P DefaultLimitNPROC)"
  if [ "$LIMITS" = "1048576 1048576 1048576" ]; then line OK Лимиты "файлов и процессов: 1048576"; else line LOOK Лимиты "вход и службы: $LIMITS, нужно 1048576"; fi
fi
read -r SWAP USED KIND < <(awk 'NR > 1 { all += $3; used += $4; kind = $1 ~ /zram/ ? "сжатая-память" : "файл-на-диске" } END { print int(all / 1024), int(used / 1024), kind }' /proc/swaps)
if [ "$SWAP" -gt 0 ]; then line OK Подкачка "$SWAP МБ, занято $USED, ${KIND//-/ }"; elif [ -e "$SYSCTL_FILE" ]; then line BAD Подкачка "её нет"; else line NONE Подкачка "её нет, скрипт её не делал"; fi

info() { awk -v key="$1:" '$1 == key { print int($2 / 1024) }' /proc/meminfo; }
FREE=$(info MemAvailable) KILLED=$(number "$(awk '$1 == "oom_kill" { print $2 }' /proc/vmstat)")
if [ "$KILLED" -gt 0 ]; then line BAD Память "не хватило, убито программ $KILLED, свободно $FREE МБ"
elif [ $((FREE * 100)) -lt $((MEMORY * 15)) ]; then line LOOK Память "свободно мало: $FREE из $MEMORY МБ"
else line OK Память "свободно $FREE из $MEMORY МБ"; fi
BUCKETS=$(number "$(cat /proc/sys/net/netfilter/nf_conntrack_buckets)") MOST=$(number "$(cat /proc/sys/net/netfilter/nf_conntrack_max)") TRACKED=$(number "$(cat /proc/sys/net/netfilter/nf_conntrack_count)")
SOCKETS=$(awk '{ for (i = 1; i < NF; i++) if ($i == "mem") pages += $(i + 1) } END { print int(pages * 4 / 1024) }' /proc/net/sockstat)
line OK "Память под сеть" "таблица соединений $((BUCKETS * 8 / 1048576)) МБ, сокеты $SOCKETS МБ"
if [ "$MOST" = 0 ]; then line NONE Соединения "счётчика нет"
elif [ $((TRACKED * 10)) -gt $((MOST * 8)) ]; then line LOOK Соединения "$TRACKED из $MOST, скоро не хватит"
else line OK Соединения "$TRACKED из $MOST возможных"; fi

# ---------- disk ----------

title "Диск"
read -r SIZE SPACE < <(df -Pm / | awk 'NR == 2 { print $2, $4 }')
INODES=$(number "$(df -Pi / | awk 'NR == 2 { sub("%", "", $5); print $5 }')")
if [ "$SPACE" -lt 1024 ] || [ "$INODES" -gt 95 ]; then MARK=BAD; elif [ "$SPACE" -lt 3072 ] || [ "$INODES" -gt 80 ]; then MARK=LOOK; else MARK=OK; fi
line $MARK Место "свободно $((SPACE / 1024)) из $((SIZE / 1024)) ГБ, файлов занято $INODES %"
BOOT=$(df -Pm /boot | awk 'NR == 2 { print $4 }')
if [ "$(number "$BOOT")" -lt 200 ]; then line LOOK /boot "свободно $BOOT МБ, для нового ядра мало"; else line OK /boot "свободно $BOOT МБ"; fi
FAULTS=0
for file in /sys/fs/ext4/*/errors_count; do FAULTS=$((FAULTS + $(number "$(cat "$file")"))); done
if [[ ,$(findmnt -no OPTIONS /), == *,ro,* ]]; then line BAD "Файловая система" "только чтение: диск повреждён"
elif [ "$FAULTS" -gt 0 ]; then line BAD "Файловая система" "записанных ошибок $FAULTS"
else line OK "Файловая система" "$(findmnt -no FSTYPE /), ошибок 0"; fi
DEVICE=$(findmnt -no SOURCE /) DEVICE=${DEVICE%%\[*}
if [ -b "$DEVICE" ]; then # reads 256 MB past the cache, writes nothing. Not with dd: the one of Ubuntu 26.04 cannot do it
  BEGAN=$SECONDS SPEED=$(t 6 python3 -I -B -c '
import mmap, os, sys, time
buffer = mmap.mmap(-1, 1 << 20)  # O_DIRECT wants an aligned place in the memory
disk = os.open(sys.argv[1], os.O_RDONLY | os.O_DIRECT)
began, done = time.monotonic(), 0
while done < 256 << 20 and (got := os.readv(disk, [buffer])):
    done += got
print(int(done / (1 << 20) / (time.monotonic() - began)))' "$DEVICE")
  if [ -n "$SPEED" ]; then
    if [ "$SPEED" -lt 80 ]; then line LOOK "Чтение с диска" "$SPEED МБ/с, медленно"; else line OK "Чтение с диска" "$SPEED МБ/с"; fi
  elif [ $((SECONDS - BEGAN)) -ge 5 ]; then line LOOK "Чтение с диска" "256 МБ не прочитались за 6 секунд"
  else line NONE "Чтение с диска" "не измерить"; fi
else line NONE "Чтение с диска" "не измерить"; fi
JOURNAL=$(t 5 journalctl --disk-usage | grep -oE '[0-9.]+[KMGT]' | head -n 1 | sed 's/K/ КБ/; s/M/ МБ/; s/G/ ГБ/; s/T/ ТБ/')
if [ -d /var/log/journal ]; then line OK "Журнал системы" "хранится на диске, занимает ${JOURNAL:-?}"
elif [ -e "$SYSCTL_FILE" ]; then line LOOK "Журнал системы" "не хранится после перезагрузки"
else line NONE "Журнал системы" "не хранится после перезагрузки, скрипт это не менял"; fi

# ---------- services ----------

title "Docker и сервисы"
listens() { [ -n "$(ss -Hln "$1" "sport = :$2")" ]; } # <-t or -u> <port>
if ! command -v docker > /dev/null; then line NONE Docker "не установлен"
elif ! active docker; then line BAD Docker "установлен, но не работает"
else
  ENGINE=$(t 8 docker version -f '{{.Server.Version}}') DRIVER=$(t 8 docker info -f '{{.LoggingDriver}}')
  if [ -z "$ENGINE" ]; then line BAD Docker "служба есть, но не отвечает"
  elif grep -qs max-size /etc/docker/daemon.json || [ "$DRIVER" = local ]; then line OK Docker "$ENGINE, логи ограничены"
  else line LOOK Docker "$ENGINE, логи без ограничения"; fi
  BOXES=$(t 8 docker ps -aq | xargs -r timeout 10 docker inspect -f '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{else}}-{{end}} {{.RestartCount}} {{with .HostConfig.RestartPolicy.Name}}{{.}}{{else}}no{{end}} {{.HostConfig.NetworkMode}} {{.State.Pid}}')
  if [ -z "$BOXES" ]; then line NONE Контейнеры "пока ни одного"
  else
    read -r RUNNING STOPPED ILL AGAINS FORGOTTEN < <(out "$BOXES" | awk '{ if ($1 == "running") run++; else stop++; if ($1 == "restarting" || $2 == "unhealthy") ill++; again += $3; if ($1 == "running" && $4 == "no") lost++ } END { print run + 0, stop + 0, ill + 0, again + 0, lost + 0 }')
    if [ "$ILL" -gt 0 ]; then MARK=BAD; elif [ "$STOPPED" -gt 0 ] || [ "$AGAINS" -gt 5 ]; then MARK=LOOK; else MARK=OK; fi
    line $MARK Контейнеры "работают $RUNNING, стоят $STOPPED, больны $ILL, падений $AGAINS"
    [ "$FORGOTTEN" = 0 ] || line LOOK "После старта" "сами не поднимутся контейнеры: $FORGOTTEN"
  fi
  # From the network of a container that runs already, with curl of the server: nothing is started inside
  INSIDE=$(out "$BOXES" | awk '$1 == "running" && $5 != "host" && $5 != "none" && $5 !~ /^container:/ && $6 > 1 { print $6; exit }')
  GOAL=$(t 5 getent ahostsv4 github.com | awk '{ print $1; exit }')
  if [ -z "$INSIDE" ] || [ -z "$GOAL" ]; then line NONE "Выход из контейнера" "нет подходящего, проверить не на чем"
  elif t 10 nsenter -t "$INSIDE" -n curl -sI -m 8 -o /dev/null --resolve "github.com:443:$GOAL" https://github.com/; then line OK "Выход из контейнера" "HTTPS работает"
  else line BAD "Выход из контейнера" "HTTPS не работает"; fi
  if [ -n "$TABLE" ]; then # the firewall knows docker0 and br-*, whatever else a bridge is called is a strange card for it
    CLOSED=$(t 8 docker network ls -q --filter driver=bridge | xargs -r timeout 10 docker network inspect -f '{{index .Options "com.docker.network.bridge.name"}} {{len .Containers}}' | awk 'NF == 2 && $1 !~ /^(docker0$|br-)/ && $2 > 0' | grep -c .)
    [ "$CLOSED" = 0 ] || line BAD "Сети Docker" "без выхода в интернет: $CLOSED. Имя их моста должно начинаться с br-"
  fi
  if [ "$(t 8 docker inspect -f '{{.State.Status}}' remnanode)" = running ]; then
    if listens -t 443; then line OK Нода "контейнер работает, порт 443 занят"; else line LOOK Нода "контейнер работает, но 443 никто не слушает"; fi
  else line NONE Нода "ещё не поставлена"; fi
fi
CADDY=/opt/caddy DOMAIN=$(sed -n 's/^SITE_DOMAIN=//p' /opt/caddy/.env)
visit_site() { t 8 curl -s -m 6 --resolve "$DOMAIN:$1:127.0.0.1" "${@:3}" "https://$DOMAIN:$1$2"; } # <port> <path> [option of curl] ...
certified() { [[ $(visit_site "$1" / -H "Host: localhost" -o /dev/null -w '%{time_appconnect}') == *[1-9]* ]]; } # <port>: the handshake alone shows it, whatever the website behind it does
if [ -z "$DOMAIN" ]; then line NONE Self-steal "ещё не поставлен"
elif ! certified 9443; then line BAD Self-steal "не отвечает или нет сертификата$(item 5)"
else
  ENDS=$(visit_site 9443 / -v -H "Host: localhost" -o /dev/null 2>&1 | sed -n 's/^\* *expire date: //p' | head -n 1) # Caddy gets a new one weeks before
  if [ -n "$ENDS" ] && ENDS=$((($(date -d "$ENDS" +%s) - EPOCHSECONDS) / 86400)) && [ "$ENDS" -lt 7 ]; then line LOOK Self-steal "отвечает, но сертификат кончится через $ENDS дн., а новый не пришёл"
  else line OK Self-steal "отвечает, сертификат действует${ENDS:+ ещё $ENDS дн.}"; fi
  FAULTS=""
  if grep -q reverse_proxy $CADDY/Caddyfile; then
    KIND="свой, в контейнере"
    visit_site 9443 / -f -o /dev/null || FAULTS+=", твой сайт в контейнере не отвечает"
  else
    KIND="готовый, страница та, что выбрана, выдуманный адрес даёт 404"
    visit_site 9443 / -f | cmp -s - $CADDY/www/current/index.html || FAULTS+=", открывается не та страница"
    [ "$(visit_site 9443 "/$RANDOM-$RANDOM" -o /dev/null -w '%{http_code}')" = 404 ] || FAULTS+=", выдуманный адрес не даёт 404"
  fi
  [ "$(t 8 curl -s -m 6 -o /dev/null -w '%{http_code} %{redirect_url}' -H "Host: $DOMAIN" http://127.0.0.1/)" = "301 https://$DOMAIN/" ] || FAULTS+=", порт 80 не ведёт на https"
  t 8 curl -sk -m 6 -o /dev/null -H "Host: localhost" https://127.0.0.1:9443/ || FAULTS+=", без имени в запросе соединение не выходит" # an address as the name: curl sends none
  [ "$(ss -Hltn 'sport = :9443' | awk '{ print $4 }' | sort -u)" = 127.0.0.1:9443 ] || FAULTS+=", порт 9443 открыт не только внутри сервера"
  if [ -n "$FAULTS" ]; then line BAD Сайт "${FAULTS#, }$(item 5)"; else line OK Сайт "$KIND"; fi
  if ! listens -t 443; then line NONE "Сайт через ноду" "порт 443 никто не слушает, ноды ещё нет"
  elif certified 443; then line OK "Сайт через ноду" "порт 443 ведёт к нему"
  else line LOOK "Сайт через ноду" "на порту 443 отвечает не он: проверь target в профиле ноды"; fi
fi
BIND=$(sed -n 's/^BIND=//p' /etc/default/vps-psiphon) SOCKS=$(sed -n 's/^SOCKS_PORT=//p' /etc/default/vps-psiphon)
if [ -z "$SOCKS" ]; then line NONE Psiphon "ещё не поставлен"
elif [ -n "$KNOWN" ] && [ -e /var/lib/node-setup/tunnel.sh ] && [ -e /var/lib/node-setup/tunnel.failed ]; then line BAD Psiphon "обновление не удалось$(item 6)"
elif ! [[ $BIND =~ ^(127|10|172|192\.168)\. ]]; then line BAD Psiphon "его порт открыт наружу"
elif t 12 curl -fs -m 10 -o /dev/null --socks5-hostname "$BIND:$SOCKS" https://www.google.com/generate_204; then line OK Psiphon "страница через него открывается"
else line BAD Psiphon "страница через него не открывается"; fi

# ---------- what the firewall has dropped ----------

title "Что отброшено"
if [ -t 1 ]; then printf 'Досматриваю пакеты, до %s секунд…' "$WINDOW"; fi
declare -A SEEN=()
while read -r key value; do SEEN[$key]=$value; done <&3
if [ -t 1 ]; then printf '\r\e[K'; fi
seen() { local value=${SEEN[$1]:-0}; [[ $value =~ ^-?[0-9]+$ ]] && echo "$value" || echo 0; }
if [ -z "$TABLE" ]; then line NONE Счётчики "firewall выключен"
else
  declare -A DROPPED=()
  while read -r key packets; do DROPPED[$key]=$packets; done < <(t 5 nft list counters table inet sysfilter | awk '$1 == "counter" { name = $2 } $1 == "packets" { print name, $2 }')
  LIMITED=$((${DROPPED[tcp_rate]:-0} + ${DROPPED[tcp_open]:-0} + ${DROPPED[udp_rate]:-0})) BROKEN=${DROPPED[broken]:-0} FOREIGN=${DROPPED[foreign]:-0}
  # They begin at 0 when the rules are loaded: with the service, or with a new white list
  BEGAN=$((BOOTED + $(number "$(t 5 systemctl show -P ActiveEnterTimestampMonotonic nftables)") / 1000000)) EDITED=$(number "$(stat -c %Y "$RULES")")
  [ "$EDITED" -le "$BEGAN" ] || BEGAN=$EDITED
  PAST=$((EPOCHSECONDS - BEGAN))
  [ "$PAST" -gt 0 ] || PAST=1
  if [ "$PAST" -lt 120 ]; then SPAN="$PAST с"; else SPAN="$((PAST / 60)) мин"; fi
  if [ "${#DROPPED[@]}" = 0 ]; then line NONE Счётчики "прочитать не вышло"; else
    if [ "$LIMITED" -gt 1000 ]; then MARK=LOOK; else MARK=OK; fi
    line $MARK "Лимиты firewall" "задели пакетов: $LIMITED (сюда мог попасть и клиент)"
    line OK "Закрытые порты" "${DROPPED[other]:-0}, ping ${DROPPED[ping]:-0}, отражённый UDP ${DROPPED[udp_reflected]:-0}, IPv6 ${DROPPED[ipv6]:-0}"
    if [ "$BROKEN" -gt 10000 ] && [ $((BROKEN * 100)) -gt "$RECEIVED" ]; then MARK=LOOK; else MARK=OK; fi
    line $MARK "Обрывки соединений" "$BROKEN за $SPAN, это $(part "$BROKEN" "$RECEIVED") % принятых пакетов"
    line OK "Не этому серверу" "$FOREIGN за $SPAN, это $((FOREIGN * 60 / PAST)) в минуту"
  fi
  if [ "${SEEN[done]:-}" != yes ]; then line NONE "Из чего они" "посмотреть не вышло"
  else
    SHOUTED=$(seen shouted) OURS=$(seen ours)
    if [ "$OURS" -gt 5 ] && [ "$OURS" -gt "$SHOUTED" ]; then MARK=LOOK; else MARK=OK; fi
    line $MARK "За $WINDOW секунд" "${SEEN[broken]+${SEEN[foreign]+обрывков $(seen broken), не этому серверу $(seen foreign): }}рассылки $SHOUTED, на чужой адрес $OURS"
    [ -z "${SEEN[kinds]:-}" ] || line OK "Что рассылают" "${SEEN[kinds]}; соседей $(seen senders)"
    line OK "Чужое мимо нас" "$(seen others) за $WINDOW секунд, до firewall не доходит"
    if [ -z "${SEEN[insert_failed]:-}" ]; then line NONE "Учёт соединений" "ядро его не показывает"
    else
      LOST=$(($(seen insert_failed) + $(seen drop) + $(seen early_drop)))
      if [ "$(seen early_drop)" -gt 0 ] || [ "$LOST" -gt $((RECEIVED / 1000 + 100)) ]; then MARK=LOOK; else MARK=OK; fi
      line $MARK "Учёт соединений" "не записано $(seen insert_failed), отказано $(seen drop), вытеснено $(seen early_drop)"
    fi
  fi
fi
LOAD=$(cut -d' ' -f1 /proc/loadavg) STEAL=${SEEN[steal]:-}
if [ "${STEAL%%.*}" -ge 10 ]; then line LOOK Процессор "нагрузка $LOAD, провайдер забирает $STEAL %"; else line OK Процессор "нагрузка $LOAD на $CPUS CPU, провайдер забирает ${STEAL:-?} %"; fi

total
