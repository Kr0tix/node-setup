#!/usr/bin/env bash
# The optimization: our values against the ones of node-accelerator, the other files, swap, the network card, the new kernel. See server.sh
#   tests/optimization.sh
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2034,SC2086,SC2317 # sourced files; short checks; variables and stand-ins for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"
sleep() { :; }

# ---------- the values, for seven sizes of memory --------

echo "The kernel settings, compared with node-accelerator 4.5 (author-values.txt). One line for each size of memory and each block."
current() { echo 0; } # so that "only upwards" shows its lowest value
ours=$BASE/ours his=$BASE/his
while read -r gb socket start tcp overcommit known buckets; do
  settings "$(awk "BEGIN { print $gb * 1048576 }")" | grep ' = ' | sed 's/conf\.\*\./conf.default./' > "$ours"
  echo "net.ipv4.ip_local_reserved_ports = none" >> "$ours" # the list itself: see files.sh
  { # his list with the numbers in place of his names
    sed -nE 's|^(\$[A-Z_]+) (.*)|s/\\\1$/\2/|p' "$HERE/author-values.txt"
    printf 's/\\$%s$/%s/\n' SOCK_MAX "$socket" SOCK_DEF "$start" TCP_MAX "$tcp" OVERCOMMIT "$overcommit" CT_MAX "$known" CT_BUCKETS "$buckets"
  } > "$BASE/names"
  sed -n '/^\[/,$p' "$HERE/author-values.txt" | sed -f "$BASE/names" > "$his"
  block="" equal=0 sized="" other="" wrong=""
  while IFS= read -r line; do
    if [[ $line == "["* ]]; then
      if [ -n "$block" ]; then
        check "$gb GB, $block: $equal the same${sized:+ ($sized)}${other:+; on purpose:$other}" test -z "$wrong"
        [ -z "$wrong" ] || echo "      not the same:$wrong"
      fi
      block=${line#[} block=${block%]} equal=0 sized="" other="" wrong=""
      continue
    fi
    name=${line%% = *} value=${line#* = }
    mine=$(sed -n "s/^${name//./\\.} = //p" "$ours")
    case $name in # the three differences that the plan names
      net.ipv4.ip_local_port_range) if [ "$value, $mine" = "10000 65535, 20000 65535" ]; then other+="${other:+,} ip_local_port_range from 20000 instead of 10000"; else wrong+=" $name"; fi; continue ;;
      net.ipv4.ip_forward | net.ipv4.conf.all.forwarding) if [ -z "$mine" ]; then other+="${other:+,} ${name#net.ipv4.} left to Docker"; else wrong+=" $name"; fi; continue ;;
    esac
    if [ "$mine" = "$value" ]; then equal=$((equal + 1)); else wrong+=" $name (his: $value, ours: ${mine:-nothing})"; fi
    case $name in *mem_max | *mem_default | *tcp_?mem | *conntrack_max | *conntrack_buckets | *overcommit_memory) sized+="${sized:+, }${name##*.} ${value##* }" ;; esac
  done < <(cat "$his"; echo "[end]")
  same "$gb GB, all together: 64 settings of ours, none that he does not have" "64 " "$(wc -l < "$ours") $(cut -d ' ' -f 1 "$ours" | grep -vxFf <(cut -d ' ' -f 1 "$his") | paste -sd ' ')"
done < <(grep -E '^[0-9]' "$HERE/author-values.txt")

current() { case $1 in fs.nr_open) echo 1073741816 ;; kernel.panic) echo 15 ;; *) echo 5 ;; esac; }
same "values that the system already has: more stays, less is raised, another kernel.panic stays" "262144 1073741816 15" "$(settings 2097152 | awk '$1 ~ /nr_open|max_map_count|kernel.panic/ { print $3 }' | paste -sd ' ')"
source <(grep '^current()' "$PROGRAM")

server plain; PORT=22 OLD_PORT=22 IPV4="" KERNEL=""; run_once settings
sed -i 's/^kernel.panic = .*/kernel.panic = 12345/' "$SYSCTL_FILE"
same "after writing, the pages compare with the file, not with a new calculation" "64 kernel.panic" "$(wanted | wc -l) $(settings_wrong | grep panic)"
sed -i "s/^kernel.panic = .*/kernel.panic = $(cat /proc/sys/kernel/panic)/" "$SYSCTL_FILE"
same "a value that is in effect is accepted" "" "$(settings_wrong | grep panic)"

same "every setting stands in one group, and the groups are as big as the page says" "11 9 6 15 13 10, 64 different ones" "$(values | awk '/^#/ { if (n) printf "%s ", n; n = 0; next } { n++ } END { printf "%s", n }'), $(values | awk '!/^#/ { print $1 }' | sort -u | wc -l) different ones"

# ---------- the other files ----------

same "journal" "[Journal] Storage=persistent SystemMaxUse=300M SystemKeepFree=500M SystemMaxFileSize=50M Compress=yes" "$(paste -sd ' ' /etc/systemd/journald.conf.d/50-local.conf)"
for kind in system user; do same "limits for services: $kind" "[Manager] DefaultLimitNOFILE=1048576 DefaultLimitNPROC=1048576" "$(paste -sd ' ' /etc/systemd/$kind.conf.d/50-local.conf)"; done
same "limits for logins" "* soft nofile 1048576,* hard nofile 1048576,* soft nproc 1048576,* hard nproc 1048576,root soft nofile 1048576,root hard nofile 1048576" "$(paste -sd , /etc/security/limits.d/99-zz-local.conf)"
same "limits for logins: PAM reads them, on a line of its own" "session required pam_unix.so,session required pam_limits.so" "$(paste -sd , /etc/pam.d/common-session)"
same "modules" "tcp_bbr sch_fq nf_conntrack" "$(paste -sd ' ' /etc/modules-load.d/99-zz-local.conf)"
check "no rule for a Realtek card where there is none" test ! -e "$UDEV_FILE"
readlink() { if [[ $1 == */device/driver ]]; then echo ../../bus/pci/drivers/r8169; else command readlink "$@"; fi; }
server plain; realtek_rule
contains "a rule for a Realtek card" "$(cat "$UDEV_FILE")" 'DRIVERS=="r8169", RUN+="/usr/sbin/ethtool -K $name tso off sg off"'
before=$(tree); run_once settings; (undo) > /dev/null
same "... written together with the new kernel, it stays after an undo, like the kernel" "$before" "$(tree)"
unset -f readlink

# ---------- swap ----------

fallocate() { [ ! -e "$BASE/no-fallocate" ] && head -c 1000000 /dev/zero > "$3"; } # small ones here
dd() { [ ! -e "$BASE/disk-full" ] && head -c 1000000 /dev/zero > "$SWAP"; }
df() { printf 'x\n/dev/vda1 9999 1 %s 1%% /\n' "$FREE"; }
memory() { echo $((GB * 1024 * 1000)); }
swapon() { # there is none, until the script switches one on
  if [ "$1" = --noheadings ]; then cat "$BASE/swaps"; return 0; fi
  if [ "$1" = -p ]; then [ ! -e "$BASE/zram-refused" ] && echo "$3 partition 1G" > "$BASE/swaps"; return; fi
  [ "$(tail -c +4087 "$1" | head -c 10)" = SWAPSPACE2 ] && echo "$1 file 2G" > "$BASE/swaps"
}
modprobe() { [ ! -e "$BASE/no-zram" ]; }
udevadm() { :; }
mkswap() { if [[ $1 == /dev/zram* ]]; then return 0; fi; command mkswap "$1"; }
zramctl() { # busy for the first tries, and lz4 can be missing
  echo "$*" >> "$BASE/zramctl"
  [ "$1" = --find ] || return 0
  [ "$(grep -c find "$BASE/zramctl")" -gt "${BUSY:-0}" ] || return 1
  if [ -e "$BASE/no-lz4" ] && [[ $* == *lz4* ]]; then return 1; fi
  echo /dev/zram0
}
swap_try() { # <memory in GB> <free MB on the disk> [stand-in file] ...: the swap afterwards, its lines in /etc/fstab, its files, how it ended
  local file
  GB=$1 FREE=$2; shift 2
  rm -f "$BASE"/{no-fallocate,no-zram,no-lz4,zram-refused,disk-full} "$SWAP"; : > "$BASE/swaps"; : > "$BASE/zramctl"
  printf 'LABEL=root / ext4 defaults 0 1' > /etc/fstab # no line end, as some images have it
  for file; do touch "$BASE/$file"; done
  try make_swap > "$BASE/said"
  echo "$(cut -d ' ' -f 1 "$BASE/swaps") $(grep -c "^$SWAP none swap sw 0 0$" /etc/fstab) $(find "$SWAP" 2> /dev/null | wc -l) $RC"
}
same "swap, 1 GB: compressed in memory" "/dev/zram0 0 0 0" "$(swap_try 1 9000)"
same "swap: ... half of the memory, lz4" "--find --size $((1024 * 1000 * 512)) --algorithm lz4" "$(cat "$BASE/zramctl")"
same "swap: zram is busy at first: tried again until it works, still with lz4" "/dev/zram0 0 0 0, 4 tries, 0 without lz4" "$(BUSY=3; swap_try 1 9000), $(wc -l < "$BASE/zramctl") tries, $(grep -vc lz4 "$BASE/zramctl") without lz4"
same "swap: no lz4: from the sixth try on with the compressor of the kernel" "/dev/zram0 0 0 0, 7 tries, 1 without lz4" "$(swap_try 2 9000 no-lz4), $(wc -l < "$BASE/zramctl") tries, $(grep -vc lz4 "$BASE/zramctl") without lz4"
same "swap: zram never works: after ten tries, five of them with both compressors, the file" "$SWAP 1 1 0, 15 tries" "$(BUSY=99; swap_try 1 9000), $(wc -l < "$BASE/zramctl") tries"
same "swap: zram is there, but cannot be used as swap: given back, then the file" "$SWAP 1 1 0, --reset /dev/zram0" "$(swap_try 1 9000 zram-refused), $(tail -n 1 "$BASE/zramctl")"
same "swap: a kernel without zram: the file" "$SWAP 1 1 0" "$(swap_try 1 9000 no-zram)"
same "swap, 4 GB: the file at once" "$SWAP 1 1 0, 0 tries" "$(swap_try 4 9000), $(wc -l < "$BASE/zramctl") tries"
same "swap: ... only root can read it" 600 "$(stat -c %a "$SWAP")"
same "swap: ... on a line of its own in /etc/fstab" "LABEL=root / ext4 defaults 0 1,$SWAP none swap sw 0 0" "$(paste -sd , /etc/fstab)"
same "swap: a disk that cannot reserve space: written byte by byte" "$SWAP 1 1 0" "$(swap_try 4 9000 no-fallocate)"
same "swap: less than 1 GB would stay free on the disk: none, nothing is left behind" " 0 0 1" "$(swap_try 4 3000)"
contains "swap: ... and it says why" "$(cat "$BASE/said")" "меньше 3 ГБ"
same "swap: the disk fills up on the way: the same" " 0 0 1" "$(swap_try 4 9000 no-fallocate disk-full)"
swap_try 4 9000 > /dev/null; sed -i "\\|^$SWAP |d" /etc/fstab; try make_swap > /dev/null
same "swap: it works, but broken off before its line was written: the next start writes it" 1 "$(grep -c "^$SWAP " /etc/fstab)"
: > "$BASE/swaps"; head -c 5000 /dev/zero > "$SWAP"; try make_swap > /dev/null
same "swap: broken off in the middle of the file: made anew, still one line" "$SWAP 1" "$(cut -d ' ' -f 1 "$BASE/swaps") $(grep -c "^$SWAP " /etc/fstab)"
echo "/other file 1G" > "$BASE/swaps"; sed -i "\\|^$SWAP |d" /etc/fstab; try make_swap > /dev/null
same "swap: the server has another one: nothing is added" 0 "$(grep -c "^$SWAP " /etc/fstab)"
server plain; swap_try 4 9000 > /dev/null; run_once "ssh settings"; (undo) > /dev/null
same "swap: after an undo the file and its line are still there" "yes 1" "$(if [ -e "$SWAP" ]; then echo yes; fi) $(grep -c "^$SWAP " /etc/fstab)"
unset -f fallocate dd df swapon modprobe udevadm mkswap zramctl
source <(grep '^memory()' "$PROGRAM")

# ---------- the network card ----------

work() { # <processors> <queues of the card>: what spread says about a card in a folder of its own
  local queue
  rm -rf "$BASE/net"; for ((queue = 0; queue < $2; queue++)); do mkdir -p "$BASE/net/card/queues/rx-$queue"; done
  (nproc() { echo "$1"; }; CPUS=$1; nproc() { echo "$CPUS"; }; source <(declare -f spread | sed "s|/sys/class/net/|$BASE/net/|"); spread card)
}
same "processors: 1: nothing to spread" "0 0" "$(work 1 1)"
same "processors: 2, card with 1 queue" "3 32768" "$(work 2 1)"
same "processors: 4, card with 4 queues: it does it by itself" "0 0" "$(work 4 4)"
same "processors: 8, card with 3 queues: they share the table, as a power of two" "ff 8192" "$(work 8 3)"
same "processors: 40, card with 2 queues: groups of 32" "ff,ffffffff 16384" "$(work 40 2)"
ethtool() { # a card as in $CARD: receive buffers now and at most, send buffers now and at most, GRO, LRO
  echo "$*" >> "$BASE/told"
  local card
  read -ra card <<< "$CARD"
  case $1 in
    -g) [ -n "$CARD" ] && printf 'Ring parameters for x:\nPre-set maximums:\nRX:\t\t%s\nRX Mini:\tn/a\nTX:\t\t%s\nCurrent hardware settings:\nRX:\t\t%s\nTX:\t\t%s\n' "${card[1]}" "${card[3]}" "${card[0]}" "${card[2]}" ;;
    -k) [ -n "$CARD" ] && printf 'generic-receive-offload: %s\nlarge-receive-offload: %s\n' "${card[4]}" "${card[*]:5}" ;;
    *) [ -z "${REFUSES:-}" ] ;;
  esac
}
ip() { echo "ip $*" >> "$BASE/told"; }
tc() { if [ "$2" = show ]; then echo "$QUEUE"; else echo "tc $*" >> "$BASE/told"; [ -z "${REFUSES:-}" ]; fi; } # the queue of the card as in $QUEUE
QUEUE="qdisc fq 0: root refcnt 2 limit 10000p"
card() { : > "$BASE/told"; CARD=$1; (set +e; tune_card eth9 > /dev/null 2>&1; echo "$? $(grep -vE '^-[gk]|^ip' "$BASE/told" | paste -sd ';')"); } # how it ended, and what the card was told
same "card: buffers up to 4096, GRO on, LRO off" "0 -G eth9 rx 4096 tx 4096;-K eth9 gro on;-K eth9 lro off" "$(card "256 8192 256 4096 off on")"
same "card: not above its own maximum" "0 -G eth9 rx 1024 tx 511" "$(card "256 1024 256 511 on off")"
same "card: never down, and nothing at all if it is right already" "0 " "$(card "8192 8192 4096 4096 on off")"
same "card: what the driver has fixed is left alone" "0 " "$(card "256 256 256 256 on on [fixed]")"
same "card: one that has no such switches" "0 " "$(card "")"
same "card: one that refuses is reported" "1 -G eth9 rx 1024 tx 1024" "$(REFUSES=yes; card "256 1024 256 1024 on off")"
new="0 tc qdisc replace dev eth9 root handle 1: fq;tc qdisc del dev eth9 root" # ours for a moment. When it goes, the kernel makes its own anew, now of the kind that the settings name
same "card: it went up before our settings were read, so it has the queue of the system: exchanged" "$new" "$(QUEUE="qdisc fq_codel 0: root refcnt 2 limit 10240p"; card "")"
same "card: ... one with several queues stays one" "0 tc qdisc replace dev eth9 root handle 1: mq;tc qdisc del dev eth9 root" "$(QUEUE=$'qdisc mq 0: root \nqdisc fq_codel 0: parent :2 limit 10240p\nqdisc fq_codel 0: parent :1 limit 10240p'; card "")"
same "card: ... not if each of them has the right one" "0 " "$(QUEUE=$'qdisc mq 0: root \nqdisc fq 0: parent :2 limit 10000p\nqdisc fq 0: parent :1 limit 10000p'; card "")"
same "card: ... a bond or a bridge has no queue, and gets none" "0 " "$(QUEUE="qdisc noqueue 0: root refcnt 2"; card "")"
same "card: ... and not if somebody has chosen another one" "0 " "$(QUEUE="qdisc tbf 8001: root refcnt 2 rate 100Mbit"; card "")"
same "card: ... refused: reported" "1 tc qdisc replace dev eth9 root handle 1: fq" "$(QUEUE="qdisc pfifo_fast 0: root refcnt 2" REFUSES=yes; card "")"
contains "card: the queue is 10000 long" "$(cat "$BASE/told")" "ip link set dev eth9 txqueuelen 10000"

# ---------- the table of what will change ----------

main_card() { echo eth9; }
swapon() { [ -z "${SWAPS:-}" ] || echo "$SWAPS"; }
line() { rest | grep "^Остальное|$1|" | cut -d '|' -f 3-; } # <name>: "now|afterwards|yes"
memory() { echo $((GB * 1024 * 1000)); }
same "table: swap on a small server: what it will be depends on the kernel" "нет|в сжатой памяти, а если не выйдет, то файл 2 ГБ|" "$(GB=2; line Подкачка)"
same "table: ... on a bigger one the file" "нет|файл 2 ГБ|" "$(GB=4; line Подкачка)"
same "table: ... there is some: it stays" "файл 2 ГБ|yes в сжатой памяти|yes своя|yes" "$(GB=2; for SWAPS in "$SWAP file 2G" "/dev/zram0 partition 1G" "/other file 1G"; do line Подкачка | cut -d '|' -f 1,3; done | paste -sd ' ')"
GB=4 CARD="256 1024 256 1024 on off"
same "table: buffers that the card has refused are not 'already so'" "256|1024, если карта примет|" "$(line "Буферы карты")"
same "table: ... only if they are" "1024|1024, если карта примет|yes" "$(CARD="1024 1024 1024 1024 on off"; line "Буферы карты")"
same "table: the queue of the card" "fq_codel|fq|" "$(QUEUE="qdisc fq_codel 0: root refcnt 2"; line "Очередь карты")"
same "table: ... a bond or a bridge has none: no line" "" "$(QUEUE="qdisc noqueue 0: root refcnt 2"; line "Очередь карты")"
same "table: open files: the limit of this very login counts" "4096|1048576|" "$(ulimit -n 4096; line "Открытые файлы")"
start() { # <how it ends for the card>: what the journal says about the start of the server. Nothing is written into the real /sys
  : > "$JOURNAL"
  (HOW=$1; spread_work() { :; }; tune_card() { return "$HOW"; }; make_swap() { :; }; source <(declare -f tune | sed "s|/sys/|$BASE/sys/|g"); tune)
  echo "$? $(cut -c 19- "$JOURNAL")"
}
same "start of the server: its result is in the journal" "0 При старте сервера: сетевая карта настроена, подкачка: файл 2 ГБ" "$(SWAPS="$SWAP file 2G"; start 0)"
same "... also if the card has refused something" "1 При старте сервера: сетевая карта настроена не полностью, подкачка: нет" "$(start 1)"
unset -f ethtool ip tc swapon main_card
source <(grep '^memory()' "$PROGRAM")

names="net.ipv4.conf.*.send_redirects" ports=net.ipv4.ip_local_reserved_ports
echo 0 | tee /proc/sys/net/ipv4/conf/*/send_redirects > /dev/null
one() { (LINE=$1; values() { printf '# Группа: зачем\n%s\n' "$LINE"; }; compared) | cut -d '|' -f 2-; } # <line of the settings>: "name|now|wanted|yes"
same "table: a setting of every card: all of them have it" "$names|0|0|yes" "$(one "$names = 0")"
echo 1 > /proc/sys/net/ipv4/conf/all/send_redirects
same "table: ... one of them does not" "$names|1|0|" "$(one "$names = 0")"
echo 22,1080-1081,12340 > /proc/sys/net/ipv4/ip_local_reserved_ports
same "table: reserved ports: the kernel writes them in another way" "yes" "$(one "$ports = 1080,1081,12340,22" | cut -d '|' -f 4)"
same "table: ... one is missing" "" "$(one "$ports = 1080,1082,12340,22" | cut -d '|' -f 4)"
server plain; PORT=12340 OLD_PORT=22 PLANNING=yes
same "table: both pages, in any order: the same table" "$(ITEMS="ssh settings "; table)" "$(ITEMS="settings ssh "; table)"
same "table: ... with the new port, although nothing is written yet" "1080,3090,9443,10899,12340" "$(ITEMS="settings ssh "; table | grep "|$ports|" | cut -d '|' -f 4)"
same "table: ... the optimization alone keeps the old one" "1080,3090,9443,10899,22" "$(ITEMS="settings "; table | grep "|$ports|" | cut -d '|' -f 4)"
PLANNING=""

# ---------- what GRUB starts by itself ----------

head='if [ "${next_entry}" ]; then\n  set default="${next_entry}"\nelse\n  set default="0"\nfi\n' old=6.8.0-90-generic
kernel() { printf '\tlinux\t/boot/vmlinuz-%s root=x\n' "$1"; }
entry() { printf "menuentry '%s' --class os \$menuentry_id_option 'gnulinux-%s' {\n%s\n}\n" "${2:-Ubuntu}" "${3:-simple-1111}" "$1"; } # <its lines> [title] [id]
boots() { rm -f "$GRUB" /boot/grub/grubenv; [ -z "$1" ] || printf '%b%s\n' "$1" "$2" > "$GRUB"; [ -z "${3:-}" ] || echo "$3" > /boot/grub/grubenv; next_kernel; } # <head> <entries> [saved by GRUB]
start=$'\n\tinitrd\t/boot/microcode.cpio /boot/initrd.img-'
same "GRUB: the first entry" "$old" "$(boots "$head" "$(entry "$(kernel $old)$start$old")$(entry "$(kernel 7.0)${start}7.0")" "next_entry=")"
same "GRUB: a cloud image tries it without the start file first" "$old" "$(boots "$head" "$(entry "$(kernel $old)"$'\n'"$(kernel $old)$start$old")")"
same "GRUB: not certain: a one-time choice" "" "$(boots "$head" "$(entry "$(kernel $old)$start$old")" "next_entry=2")"
two="$(entry "$(kernel $old)$start$old")$(entry "$(kernel 7.0)${start}7.0" Another advanced-1111)"
for case in "nothing saved||$old" "nothing saved, in a file with other things|recordfail=1|$old" "0 saved|saved_entry=0|$old" "the id of the first entry|saved_entry=gnulinux-simple-1111|$old" "its title|saved_entry=Ubuntu|$old" \
  "another entry|saved_entry=gnulinux-advanced-1111|" "one inside of a submenu|saved_entry=gnulinux-advanced-1111>gnulinux-7.0|" "a number|saved_entry=1|" "only a part of the first title|saved_entry=Ubu|"; do
  IFS='|' read -r name saved expected <<< "$case"
  same "GRUB: the default is the saved entry: $name" "$expected" "$(boots "${head/\"0\"/\"\$\{saved_entry\}\"}" "$two" "$saved")"
done
same "GRUB: a fixed entry that is the first one, by its id" "$old" "$(boots "${head/\"0\"/\"gnulinux-simple-1111\"}" "$two")"
same "GRUB: 2.14 keeps a one-time choice outside of its file: only its own program shows it" "" "$(grub-editenv() { printf '%s\n' env_block=512+1 next_entry=2; }; boots "$head" "$two" "env_block=512+1")"
same "GRUB: ... its own program fails, and the file says that there is another place: not certain" "" "$(grub-editenv() { return 1; }; boots "$head" "$two" "env_block=512+1")"
same "GRUB: ... without another place the file has all" "$old" "$(grub-editenv() { return 1; }; boots "$head" "$two" "recordfail=1")"
digit="$(entry "$(kernel $old)$start$old" "2 Linux" digit)$(entry "$(kernel 7.0)${start}7.0" Another advanced-1111)"
same "GRUB: not certain: a title that begins with a digit, for GRUB that is the number of an entry" "-" "$(boots "${head/\"0\"/\"2 Linux\"}" "$digit")$(boots "${head/\"0\"/\"\$\{saved_entry\}\"}" "$digit" "saved_entry=2 Linux")-"
same "GRUB: ... its id is none, and 0 is the first entry" "$old $old" "$(boots "${head/\"0\"/\"\$\{saved_entry\}\"}" "$digit" "saved_entry=gnulinux-digit") $(boots "$head" "$digit")"
certain() { # the same question in live-check.sh, for the files that "boots" has left
  (t() { shift; "$@" 2> /dev/null; }; out() { echo "$1"; }; source <(sed -n '/^CHOSEN=/,/^  END { sure/p' "$HERE/../live-check.sh"); echo "$SURE")
}
while IFS='|' read -r expected default saved name; do
  boots "${head/\"0\"/\"$default\"}" "$digit" "$saved" > /dev/null
  same "GRUB: live-check.sh answers the same: $name" "$expected" "$(grub-editenv() { return 1; }; certain)"
done <<'END'
yes|0|recordfail=1|nothing chosen
yes|gnulinux-digit||the id of the first entry
no|2 Linux||a title that begins with a digit
no|${saved_entry}|saved_entry=2 Linux|... saved
no|0|next_entry=1|a one-time choice
no|0|env_block=512+1|another place that nobody can read
END
same "GRUB: not certain: a fixed entry" "" "$(boots "${head/\"0\"/\"2\"}" "$(entry "$(kernel $old)$start$old")")"
same "GRUB: not certain: nothing about a default" "" "$(boots "#\n" "$(entry "$(kernel $old)$start$old")")"
same "GRUB: not certain: two kernels in one entry" "" "$(boots "$head" "$(entry "$(kernel 7.0)"$'\n'"$(kernel $old)$start$old")")"
same "GRUB: the start file of another kernel" "" "$(boots "$head" "$(entry "$(kernel $old)${start}7.0")")"
same "GRUB: no start file" "" "$(boots "$head" "$(entry "$(kernel $old)")")"
same "GRUB: there is none" "" "$(boots "")"

# ---------- the new kernel ----------

NEW=6.18.60-x64v3-xanmod1 OS=ubuntu CODENAME=noble
gpg() { echo key; }; gpgconf() { :; }; curl() { :; }; modinfo() { [ ! -e "$BASE/no-driver" ]; }
uname() { if [ "$1" = -m ]; then echo x86_64; else echo "${RUNS:-6.8.0-90-generic}"; fi; }
main_card() { echo eth9; }
readlink() { if [[ $1 == */device/driver* ]]; then echo x/virtio_net; else command readlink "$@"; fi; }
kernel_source() { echo "$1" >> "$BASE/sources"; [ "$1" = "${ANSWERS:-noble}" ]; }
apt-cache() { :; }
apt() {
  echo "apt $*" >> "$BASE/apt"
  case $* in
    "install ethtool") [ ! -e "$BASE/no-ethtool" ] ;;
    install*) cp "$NAMES_FILE" "$BASE/start-file"; touch "/boot/vmlinuz-$NEW" "/boot/initrd.img-$NEW"; [ ! -e "$BASE/apt-fails" ] ;;
    purge*) [ -e "$BASE/stuck" ] || rm -f /boot/*xanmod* ;;
  esac
}
command() { if [ "$*" = "-v ethtool" ]; then return 1; fi; builtin command "$@"; } # it is not there, and item 2 was not chosen
dpkg-query() { if [ -n "$(new_kernel)" ]; then echo "linux-image-$NEW installed"; fi; }
dpkg-reconfigure() { rm -f "$BASE/bad-start"; touch "/boot/initrd.img-$NEW"; echo reconfigured >> "$BASE/apt"; }
lsinitramfs() { [ -e "$1" ] && [ ! -e "$BASE/bad-start" ] && [ ! -e "$BASE/always-bad" ] && printf '%s\n' . bin init; }
timeout() { while [[ $1 == -* ]]; do if [ "$1" = -s ]; then shift; fi; shift; done; shift; "$@"; }
same "kernel: no card to be seen: that is not 'all drivers are there'" 1 "$(readlink() { return 1; }; try driver_ok x; echo "$RC")"
cards() { # <driver or none> ...: is every driver in the new kernel? Only "gone" is missing there. "none" is a card without hardware, such as docker0
  local name
  rm -rf "$BASE/net"
  for name; do mkdir -p "$BASE/net/card-$name/device/driver"; if [ "$name" = none ]; then rm -r "$BASE/net/card-none/device"; else ln -s "/sys/module/$name" "$BASE/net/card-$name/device/driver/module"; fi; done
  (unset -f readlink; modinfo() { [ "$3" != gone ]; }; source <(declare -f driver_ok | sed "s|/sys/class/net/|$BASE/net/|"); driver_ok x && echo yes || echo no)
}
same "kernel: two cards and docker0, all drivers are there" yes "$(cards e1000e none virtio_net)"
same "kernel: ... the first or the last card has none" "no no" "$(cards gone virtio_net) $(cards e1000e gone)"
same "kernel: ... only docker0: no card to be seen" no "$(cards none)"
install_kernel() { # [stand-in file] ...: how it ended, what the pages say, what starts first
  local file
  server plain; rm -f "$BASE"/{no-driver,no-ethtool,apt-fails,stuck,bad-start,always-bad,apt,sources,start-file}
  for file; do touch "$BASE/$file"; done
  if [ -n "${PROVIDER:-}" ]; then # "<number of its file> <GRUB_DEFAULT>": the image has a choice of its own, and an old one is still saved
    echo "GRUB_DEFAULT=${PROVIDER#* }" > "/etc/default/grub.d/${PROVIDER% *}-provider.cfg"; echo "saved_entry=gnulinux-advanced-1111>gnulinux-6.8.0-90-generic-advanced-1111" > /boot/grub/grubenv; command update-grub
  fi
  try prepare_kernel > "$BASE/said"
  echo "$RC, $(kernel_now), $(awk '$1 == "linux" { print $2; exit }' "$GRUB")"
}
STAYS="○ 6.8.0-90-generic, из дистрибутива, /boot/vmlinuz-6.8.0-90-generic"
same "kernel: installed, checked, and the default at once" "0, ▲ установлено, ждёт перезагрузки, /boot/vmlinuz-$NEW" "$(install_kernel)"
same "kernel: ... alone it brings ethtool, which the rule for Realtek cards calls, before itself" "ethtool linux-xanmod" "$(sed -nE 's/^apt install (ethtool|linux-xanmod).*/\1/p' "$BASE/apt" | paste -sd ' ')"
check "kernel: ... the names of the cards are fixed before it, so its start file has them too" test -s "$BASE/start-file"
touch /boot/vmlinuz-7.0.0-10-generic; update-grub
same "kernel: ... also after an update of the other kernel, with a higher number" "▲ установлено, ждёт перезагрузки" "$(kernel_now)"
touch /boot/initrd.img-7.0.0-10-generic "$CALLS.old-grub"; update-grub
same "kernel: ... an old GRUB that takes the higher number: named" "▲ установлено, но сервер сам выбирает старое" "$(kernel_now)"
rm "$CALLS.old-grub"; echo GRUB_DEFAULT=2 > /etc/default/grub.d/99-provider.cfg; update-grub
same "kernel: somebody has changed the choice in the boot menu: named too" "▲ установлено, но не видно, какое ядро запустится" "$(kernel_now)"
rm /etc/default/grub.d/99-provider.cfg; update-grub; touch "/boot/vmlinuz-${NEW/.60/.61}"
same "kernel: a newer one came by another way, nobody has checked it" "✘ новое установлено не до конца, не перезагружай сервер" "$(kernel_now)"
same "kernel: it runs" "● $NEW, новое" "$(RUNS=$NEW; kernel_now)"
same "kernel: its start file is damaged: built once more" "0, ▲ установлено, ждёт перезагрузки, /boot/vmlinuz-$NEW reconfigured" "$(install_kernel bad-start) $(tail -n 1 "$BASE/apt")"
same "kernel: ... still damaged: removed, the old one starts" "1, $STAYS" "$(install_kernel always-bad)"
contains "kernel: ... and it says why" "$(cat "$BASE/said")" "стартовый файл не читается. Оно удалено"
same "kernel: no driver for the card: removed" "1, $STAYS" "$(install_kernel no-driver)"
same "kernel: GRUB would start it without its start file: removed" "1, $STAYS" "$(update-grub() { command update-grub; sed -i "\|initrd.*$NEW|d" "$GRUB"; }; install_kernel)"
same "kernel: GRUB does not take the new menu: removed" "1, $STAYS" "$(update-grub() { return 1; }; install_kernel)"
contains "kernel: ... and it says why" "$(cat "$BASE/said")" "GRUB не принимает новое меню, причина только в node-setup.log. Оно удалено"
for choice in saved 2; do for age in new old; do
  same "kernel: the image of the provider has GRUB_DEFAULT=$choice, with a GRUB that is $age: the new one is the default all the same" "0, ▲ установлено, ждёт перезагрузки, /boot/vmlinuz-$NEW" "$(PROVIDER="60 $choice"; [ $age = new ] || touch "$CALLS.old-grub"; install_kernel)"
done; done
rm -f "$CALLS.old-grub"
same "kernel: ... this choice counts again when the kernel is gone" 'yes 1 set default="${saved_entry}"' "$(PROVIDER="60 saved"; install_kernel > /dev/null; try remove_kernel; echo "$([ -e "$BOOT_ORDER" ] || echo yes) $((1 - RC)) $(grep -o 'set default="${saved.*' "$GRUB")")"
same "kernel: a later file of the provider wins, so nobody can tell what GRUB would start: removed" "1, $STAYS" "$(PROVIDER="99 saved"; install_kernel)"
contains "kernel: ... and it says why" "$(cat "$BASE/said")" "не видно, какое ядро выберет GRUB. Оно удалено"
contains "kernel: removed, but GRUB keeps the menu that starts it: the state says so" "$(update-grub() { [ ! -e "$BASE/once" ] || return 1; touch "$BASE/once"; command update-grub; sed -i "\|initrd.*$NEW|d" "$GRUB"; }; install_kernel)" "1, ✘ новое установлено не до конца, не перезагружай сервер"
contains "kernel: ... the message too" "$(cat "$BASE/said")" "Не перезагружай сервер"
same "kernel: a later file of the provider names another kernel as the first one: removed" "1, $STAYS" "$(PROVIDER="99 0"$'\n'"GRUB_TOP_LEVEL=/boot/vmlinuz-6.8.0-90-generic"; install_kernel)"
contains "kernel: ... and it says why" "$(cat "$BASE/said")" "Новое ядро не подходит: GRUB сам выбирает другое. Оно удалено, остаётся старое."
same "kernel: no temporary folder: no new kernel" "1, $STAYS" "$(export TMPDIR=$BASE/none; install_kernel)"
contains "kernel: ... and it says why, without a promise about the rest" "$(cat "$BASE/said")" "✘ Временная папка не создаётся. Подробности: $LOG"
install_kernel > /dev/null
again() { (RUNS=$NEW ITEMS="" KERNEL=""; menu() { CHOICE=1 TICKS=2; }; fresh() { :; }; optimization) 2>&1; }
contains "kernel: it runs, and is ticked again" "$(again)" "✔ Новое ядро уже работает."
contains "kernel: ... GRUB does not take the menu then: it says so" "$(update-grub() { return 1; }; again)" "✘ Новое ядро работает, но GRUB не принимает новое меню"
same "kernel: the menu at the start can be seen for five seconds" "GRUB_TIMEOUT=5 GRUB_TIMEOUT_STYLE=menu GRUB_RECORDFAIL_TIMEOUT=5" "$(grep -v '^#' "$BOOT_MENU" | paste -sd ' ')"
same "kernel: ethtool cannot be installed: no new kernel" "1, $STAYS, 0" "$(install_kernel no-ethtool), $(grep -c linux-xanmod "$BASE/apt")"
contains "kernel: ... and it says why" "$(cat "$BASE/said")" "Не ставится пакет ethtool"
same "kernel: the installation breaks off: removed" "1, $STAYS" "$(install_kernel apt-fails)"
contains "kernel: it cannot even be removed: the state says so" "$(install_kernel apt-fails stuck)" "✘ новое установлено не до конца, не перезагружай сервер"
contains "kernel: ... the message too" "$(cat "$BASE/said")" "Не перезагружай сервер"
lacks "kernel: ... and no page offers a restart then" "$(security() { ITEMS="ssh "; }; restart_page() { echo "RESTART PAGE"; CHOICE=0; }; apply security 2>&1)" "RESTART PAGE"
rm "$BASE"/{apt-fails,stuck}; server plain; apt install x
contains "kernel: installed, but the script was killed before the checks: the same state" "$(kernel_now)" "✘ новое установлено не до конца"
try prepare_kernel > /dev/null
same "kernel: ... ticked again, it is finished" "0 ▲ установлено, ждёт перезагрузки" "$RC $(kernel_now)"
(CODENAME=jammy ANSWERS=bookworm; install_kernel > /dev/null)
same "kernel: Ubuntu 22.04 takes the source for Debian 12" "bookworm" "$(paste -sd ' ' "$BASE/sources")"
(CODENAME=trixie ANSWERS=bookworm; install_kernel > /dev/null)
same "kernel: a source that does not answer: the one for Debian 12" "trixie bookworm" "$(paste -sd ' ' "$BASE/sources")"
same "kernel: none answers: the server stays as it is" "1, $STAYS" "$(ANSWERS=none; install_kernel)"
same "kernel: ... nothing was installed" "" "$(grep -s "install linux" "$BASE/apt")"

# Ubuntu 26.04: lsinitramfs calls 3cpio, which never ends where the file breaks off. And its "timeout" (uutils 0.10) is not like the one of GNU:
# a signal that is ignored stays ignored for the command, KILL does not reach the children of the command, and then it waits without a limit
cat > "$BASE/bin/timeout" <<'STUB'
#!/usr/bin/env python3
import os, signal, subprocess, sys
args, kind = sys.argv[1:], signal.SIGTERM
if args[0] == "-s":
    args, kind = args[2:], signal.Signals["SIG" + args[1]]
os.setpgid(0, 0)
command = subprocess.Popen(args[1:])
try:
    sys.exit(command.wait(1))
except subprocess.TimeoutExpired:
    command.send_signal(kind)
    if kind != signal.SIGKILL:
        signal.signal(kind, signal.SIG_IGN)
        os.kill(0, kind)
    command.wait()
    sys.exit(124)
STUB
printf '#!/bin/sh\n3cpio --list "$1"\n' > "$BASE/bin/lsinitramfs"
printf '#!/bin/sh\nfor i in 1 2 3 4 5 6 7; do sleep 1; done\n' > "$BASE/bin/3cpio"
chmod +x "$BASE"/bin/{timeout,lsinitramfs,3cpio}
unset -f timeout lsinitramfs
BEGAN=$SECONDS
same "kernel: its start file has a reader that never ends: damaged, and not a word about it on the page" "damaged" "$(trap '' INT TERM HUP; if initrd_ok x; then echo fine; else echo damaged; fi 2>&1)"
check "kernel: ... given up when its time is over, with a window that nobody can close" test $((SECONDS - BEGAN)) -lt 5

same "nothing private in the journal" "" "$(leaked "$JOURNAL")"

summary optimization
