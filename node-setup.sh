#!/usr/bin/env bash
# node-setup: a menu that sets up a fresh server with Ubuntu 22.04, 24.04, 26.04 or Debian 12, 13.
#
# Security and optimization (items 2 and 3) only write files. They take effect with one restart, one for both if wanted.
# Until somebody has logged in again and chosen "keep", a timer is armed: after 10 minutes it puts the old files back and
# restarts the server once more. The new kernel stands outside of this: once it is installed, it stays.
#
#   node-setup          the menu, the only thing to type
#
# The optimization and the way to the new kernel follow node-accelerator 4.5: its values, its formulas, its checks.
# Copyright (c) 2026 d.tretyakovskiy, MIT License. The full text: LICENSE-node-accelerator in the repository of this script
# Item 5 is partly adapted from selfsteal.sh of remnawave-scripts: the setup of Caddy, the check of the domain, the list of sites.
# Copyright (c) 2025-2026 DigneZzZ (https://gig.ovh), MIT License. The full text: LICENSE-remnawave-scripts
# shellcheck disable=SC1091 # the files it reads with "source" are its own
set -euo pipefail
shopt -s inherit_errexit nullglob
umask 022
export LC_ALL=C.UTF-8 # so that ${#text} counts letters, also Russian ones
export PATH=$PATH:/usr/sbin:/sbin # "su" leaves them out on Debian

VERSION=1.1
PROGRAM=/usr/local/sbin/node-setup # systemd starts it there, the update replaces it there
GITHUB=${NODE_SETUP_SOURCE:-https://raw.githubusercontent.com/SlopMole/node-setup/main} # the tests name the commit that they look at
STATE=/var/backups/node-setup      # one folder per run with the old files, never deleted. "last" points to the newest
LOG=/var/log/node-setup.log        # what other programs have said. It can hold addresses and stays on the server
JOURNAL=/var/log/node-setup.journal # what this script has done, only in its own words: the report is made of it
LIB=/var/lib/node-setup            # installers of other projects that are in use
ADDRESSES=/etc/node-setup/addresses # who may reach every port: an address and a name per line
UNDO=node-setup-undo               # .timer and .service
TUNE=node-setup-tune.service       # card, processors and swap, at every start of the server
UNITS=/etc/systemd/system
ARMED=$UNITS/timers.target.wants/$UNDO.timer # as long as this link exists, the last run is not confirmed
BEFORE_RESTART=/run/systemd/system/$UNDO.timer.d/first.conf # when the undo comes, as long as the server has not restarted
SSH_FILE=/etc/ssh/sshd_config.d/00-local.conf # the first file: sshd takes the first value it finds
SYSCTL_FILE=/etc/sysctl.d/99-zz-local.conf   # the last files: here the last value counts, also after 99-sysctl.conf
PORTS_FILE=/etc/sysctl.d/99-zz-ports.conf
IPV6_FILE=/etc/sysctl.d/99-zz-no-ipv6.conf
NAMES_FILE=/etc/udev/rules.d/70-local-names.rules # before 80: there every card without a rule gets its name
UDEV_FILE=/etc/udev/rules.d/95-local.rules   # after 80: from there on the card has its final name
RULES=/etc/nftables.d/sysfilter.nft
SWAP=/swapfile-node-setup
BOOT_ORDER=/etc/default/grub.d/98-kernel-order.cfg
BOOT_MENU=/etc/default/grub.d/97-boot-menu.cfg
WORKER=node-setup-update.service   # the update. No file of it stays on the disk
WORK=/run/node-setup-update        # what it is doing now
UPDATE=$LIB/update                 # the state from before the update. As long as it is there, the update is not finished
UPDATED=$LIB/updated               # the same of the last update that is finished
BOOT_ID=/proc/sys/kernel/random/boot_id # another one after every start
GRUB=/boot/grub/grub.cfg
KERNEL_KEY=D38D7D1DA1349567ADED882D86F7D09EE734E623 # who signs the packages of the new kernel
KERNEL_OK=$LIB/kernel              # the version that has passed all checks
DOCKER_FILE=/etc/docker/daemon.json
DOCKER_LIST=/etc/apt/sources.list.d/docker.list
DOCKER_KEY=/etc/apt/keyrings/docker.asc
DOCKER_KEY_SHA256=1500c1f56fa9e26b9b8f42452a553675796ade0807cdce11975eb98170b3a570 # apt trusts every key in this file, so it has to be this very file
DOCKER_SCRIPT=https://get.docker.com
DOCKER_SITE=https://download.docker.com
DOCKER_MIRRORS=(https://mirror.yandex.ru/mirrors/download.docker.com https://mirrors.tuna.tsinghua.edu.cn/docker-ce)
DOCKER_HUB=registry-1.docker.io    # by this name Docker never asks a mirror
HUB_MIRRORS=(mirror.gcr.io dockerhub.timeweb.cloud)
SITE_PORT=3090                     # where the container of the website answers on this server
PORTS=1080,$SITE_PORT,9443,10899   # Psiphon, website, Caddy, test of WARP: no outgoing connection may take them
TUNNEL=https://raw.githubusercontent.com/Chara-Freedom/vps-psiphon
TUNNEL_FIRST=0316bf69192e5839b5cb9d1731625d136f51a40e # version 2.7, read before it was chosen
TUNNEL_SHA256=e69398c7d4be94e02f822899a05a475b9bbef6d6ea29b57a8c963c9a13c05b17
TUNNEL_ENV=/etc/default/vps-psiphon
TUNNEL_GOOD=$LIB/tunnel.sh         # the last installer after which a page opened
TUNNEL_FAILED=$LIB/tunnel.failed   # exists from the beginning of a change of version until a page has opened
CADDY=/opt/caddy                   # in www a folder for every ready site that was ever chosen. "current" points to the one that is shown
CADDY_FILES=(.env docker-compose.yml Caddyfile) # in this order they get their names
CADDY_IMAGE=caddy:2.11.9@sha256:ba5419d52b77fc3e52d78418342ed27f009d9d36dbae790d12a5dfbbde1b4ab7
# sites/fill.sh makes a site out of sites/<name>.tpl, with other names, texts and colours on every server
FILL_SHA256=2a752733651b012d1a11210354fdedf69533badbad4bdb88f46cc17d21a91363
SITES=(                            # "<name>|<SHA256 of its .tpl>|<ru or en>|<in the menu>|<a few words>", two to ten of each language
  "zerkalo|5b489bb0fafe179576ed54c3ed7fc171fa681a65250c17e056d6deb69f9c67ed|ru|Зеркало для классов|копии свободных систем для школ"
  "yacheyki|ab735aee2b536b4a6ed23d453663d4094471202691daf730157a6bda9a91c1dd|ru|Камера хранения|ячейки для очень больших файлов"
  "korovnik|4c9f25c57658d2e86733dbf687faca436cac7e254f1f082a1255fa76b62a832f|ru|Камеры в коровнике|ночное дежурство перед отёлом"
  "glubina|3f95334f3d9d5a4e9788c2770dd1af60b5e976246adeeb181ff7e6449b267a29|ru|Карты озёр|глубины, снятые эхолотами с лодок"
  "kadry|fdf4d198d183b5bd4ad0837cf07f8aa3afa61aa504ce1b1527c276c193a889ca|ru|Ферма кадров|общий расчёт кадров для мультфильмов"
  "sruby|b1e3944d8306861c6c722c2bbd7ebc85b5017342dd8c5a6cef41428cfec12ecf|ru|Старые срубы|объёмные модели деревянных построек"
  "zhmem|4e7e48aa52a3593f93f9719cfdb3d681a1113ea6eb24bfdd91257e585a6b2f71|ru|Весы для фото|уменьшает снимки прямо в браузере"
  "vagon|9e2e5bd39c43d0fd45aae18e71c05f75cb34d46efb275b8bcfb723f06eaaf2f5|ru|Звук поезда|круглосуточный эфир со стуком колёс"
  "cache|cb2217e06455903d6250e3b015f017667b13b2f4f92cb82b92f557af42987d15|en|Кэш сборок|готовые сборки для машин с Nix"
  "line|7849ae331d4f4d4f228572b6848554c95dc67b69a92a51d6451f4bd4c935eb7e|en|Самописец линии|ловит ночные обрывы связи"
  "meteor|06127dc8b2378ffa28bfb0577db5d92720354d368b471077ab623647744ae343|en|Метеорные камеры|камеры на крышах и карта неба"
  "drift|f0b9edd152b57e4ffab7454c6deef7c335a1af81ab8c252b796b1c5f1c9e5118|en|Дрейф находок|откуда море принесло вещи"
  "nights|9bc8169024f69dbac40bd1f498d60aade71b559a822b18f687f4ff6addbb19d8|en|Летучие мыши|ночные голоса, замедленные в 10 раз"
  "rehearsal|ea7c7cc7289fbf56b5b82978b207e968f54601e41eda4a892e6832208085a73a|en|Репетиция онлайн|комнаты для игры вместе по сети"
)
CFREG_SHA256=552ac831070c13aafef5a31d7fe0efcf8d58d8e5c280e2d3fe8a9d471b488459
BLOCK=/root/outbound.json          # the result of WARP, to be pasted into the panel
ALL=(ssh ipv6 firewall settings)   # all that a run can write, in this order
IDLE=1800                          # seconds without a key, then the menu ends by itself
ITEMS=""                           # what the next restart brings: words of ALL, and "kernel"
KERNEL=""                          # the new kernel that waits for the next restart
BOXES="" TICKS=""                  # see menu
SESSION=""                         # see find_session
ROWS=() TINT=""
NEW_SCRIPT=""                      # see script_news
GUARD=""                           # see protect
REASON=""                          # why the last program has failed, see quiet
PRIVATE='^(10|127|0)\.|^192\.168\.|^172\.(1[6-9]|2[0-9]|3[01])\.|^169\.254\.|^100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.' # addresses that only exist behind NAT
LOCKED="занято другой установкой"  # one of these reasons
BEGAN=""                           # lines of the journal before the present item, see outcome
PLANNING=""                        # see values
LIST="" SHOWN=""                   # what the page of the update has shown: in the form of NEWS, and as "agreed" compares it
STRICT=""                          # see mend

# ---------- the screen ----------

face() { # colours, frame and cursor only in a terminal that can show them. Everywhere else the same words come as plain lines
  local rows columns
  FACE="" R="" G="" Y="" C="" D="" B="" SEL="" N=""
  if ! [ -t 0 ] || ! [ -t 1 ] || [ "${TERM:-dumb}" = dumb ]; then return; fi
  read -r rows columns < <(stty size)
  if [ "$rows" -lt 16 ] || [ "$columns" -lt 40 ]; then return; fi
  FACE=$columns N=$'\e[0m' SEL=$'\e[7m'
  if [ -z "${NO_COLOR:-}" ]; then R=$'\e[31m' G=$'\e[32m' Y=$'\e[33m' C=$'\e[36m' D=$'\e[90m' B=$'\e[1m' SEL=$'\e[42;30m'; fi
}

wrap() { # <text> [columns]: longer lines are broken at a space. In a column of a box a word that is wider is cut
  local wide=${2:-}
  if [ -z "${FACE:-}" ] || [ "${#1}" -le "${wide:-0}" ]; then echo "$1"; return; fi
  if [ -n "$wide" ]; then sed -E "/.{$((wide + 1))}/ { s/[^ ]{$wide}/& /g; s/(.{1,$wide})( +|$)/\1\n/g; s/\n$// }" <<< "$1"; return; fi
  wide=$((FACE < 100 ? FACE - 5 : 95))
  sed -E "/.{$((wide + 1))}/ { s/(.{1,$wide})( +|$)/\1\n/g; s/\n$//; /^  /s/\n/\n    /g }" <<< "$1"
}

show() { # <text>: only on the screen, for what is private. After "protect" no window can end the work by closing or stop it by standing still
  # Without --foreground "timeout" would kill itself too, and bash would hang telling that to the terminal that nobody reads
  if [ -z "$GUARD" ]; then wrap "$1"; else wrap "$1" | timeout --foreground -s KILL 2 cat; fi || true
}

say() { note "$1"; show "  $C•$N $1"; }
good() { note "✔ $1"; show "  $G✔$N $1"; }
wrong() { note "✘ $1"; show "  $R✘$N $1"; }
die() { wrong "$1"; exit 1; } # ends only the function that try() has started
protect() { trap '' INT TERM HUP; GUARD=yes; } # from here on it does not depend on this window

note() { # <text>: one line of the journal, and the only way into it. Only words of this script, numbers, versions and names of packages go in, so the report needs no filter. The barrier for mistakes: no line with something like an address
  local text=${1//$'\n'/ } address='(^|[^[:alnum:].])([0-9]{1,3}\.){3}[0-9]{1,3}([^[:alnum:].]|\.?$|\.[^0-9])' package='^Пакет [a-z0-9][a-z0-9+.-]*:( [0-9][0-9A-Za-z.+~:-]* →)? [0-9][0-9A-Za-z.+~:-]*$'
  while [[ $text =~ $'\e'\[[0-9\;]*m ]]; do text=${text/"${BASH_REMATCH[0]}"/}; done # the colours
  if [[ $text =~ $address ]] && ! [[ $text =~ $package ]]; then text="строка не записана: в ней что-то похожее на адрес"; fi
  printf '%(%d.%m.%Y %H:%M)T  %s\n' -1 "$text" >> "$JOURNAL" || true
} 2> /dev/null

quiet() { # <program> ...: its words go into the log, its name, time and end into the journal, and a line on the screen shows that it is at work
  local began=$EPOCHSECONDS from code=0 clock="" word name=${1##*/}
  from=$(stat -c %s "$LOG" 2> /dev/null) || from=0
  echo "\$ $*" 2> /dev/null >> "$LOG" || true
  if [ -n "${FACE:-}" ]; then running "$began" 2> /dev/null & clock=$!; fi
  "$@" >> "$LOG" 2>&1 || code=$?
  [ -z "$clock" ] || { kill -KILL "$clock"; wait "$clock"; } 2> /dev/null || true
  for word in "${@:2}"; do if [[ $word =~ ^[a-z]{3,}$ ]]; then name+=" $word"; break; fi; done # "apt-get install", "systemctl enable"
  if [ $code = 0 ]; then note "    $name: ок, $((EPOCHSECONDS - began)) с"; else REASON=$(why "$from"); note "    $name: код $code, $((EPOCHSECONDS - began)) с, $REASON"; fi
  return $code
}

running() { # <when it began>: a process of its own that only reads the log. It is killed, so nothing in it can stop or delay the program
  TOLD="" TOLD_AT=$1
  exec 7<> <(:) # nothing ever comes from there: "read" as a clock, without a program that would be left over
  read -rt 2 -u 7 || true
  while true; do progress "$1" > /dev/tty; read -rt 1 -u 7 || true; done
}

progress() { # <when it began>: how long it runs and what the program has said last, cut to the window. Our own line with the command does not count, and nothing in the first two seconds
  local line past=$((EPOCHSECONDS - $1))
  if [ "$past" -lt 2 ]; then return 0; fi
  line=$(tail -c 2000 "$LOG" | tr '\r' '\n' | tr -d '\000-\011\013-\037\177' | awk '/^\$ / { last = ""; next } NF { last = $0 } END { print last }')
  if [ "${line:-$TOLD}" = "$TOLD" ] && [ $((EPOCHSECONDS - TOLD_AT)) -lt 10 ]; then return 0; fi
  TOLD=$line TOLD_AT=$EPOCHSECONDS line=${line:-ещё работает}
  printf '%s    %d:%02d  %s%s\n' "$D" $((past / 60)) $((past % 60)) "${line:0:FACE-13}" "$N"
}

why() { # <where its output begins in the log>: why a program has failed, in words of ours
  local said text pattern
  said=$(tail -c +"$(($1 + 1))" "$LOG" 2> /dev/null | tail -n 60 | tr -d '\000') || true
  while IFS='=' read -r text pattern; do if grep -qiE -- "$pattern" <<< "$said"; then echo "$text"; return; fi; done <<EOF
на диске нет места=No space left on device
не хватило памяти=Out of memory|Cannot allocate memory|^Killed
$LOCKED=Could not get lock|Unable to acquire the dpkg|Unable to lock|lock was locked by
подпись не сходится=NO_PUBKEY|EXPKEYSIG|is not signed|invalid signature|signatures? (were|was|couldn't)
файл пришёл повреждённым=Hash Sum mismatch|did NOT match|: FAILED$
файла там нет, ошибка 404=404
имя сайта не находится (DNS)=resolv(e|ing)
сайт не отвечает=Could not connect|timed out|refused|unreachable|Connection reset|Failed to connect
EOF
  if [[ $said =~ dpkg:\ error\ processing\ package\ ([a-z0-9][a-z0-9+.-]*) ]]; then echo "не настраивается пакет ${BASH_REMATCH[1]}"
  elif grep -qiE 'unmet dependencies|held broken|Packages need to be removed|unable to correct' <<< "$said"; then echo "мешают зависимости пакетов"
  else echo "причина только в node-setup.log"; fi
}

APT=(apt-get -y -o DPkg::Lock::Timeout=300 -o DPkg::Options::=--force-confold -o Dpkg::Use-Pty=0) # a changed settings file: the one of the server stays, nobody is asked
packager() { DEBIAN_FRONTEND=noninteractive NEEDRESTART_SUSPEND=1 UCF_FORCE_CONFFOLD=1 quiet "$@" < /dev/null; }
unfinished() { { dpkg-query -W -f '${db:Status-Abbrev}|${Package}\n' 2> /dev/null || echo "  R|dpkg"; } | awk -F'|' 'substr($1, 2, 1) !~ /[inc]/ || substr($1, 3, 1) == "R" { print $2 }' || true; } # packages of an installation that was broken off
mend() { # such an installation blocks all others
  local updates=(/var/lib/dpkg/updates/[0-9]*)
  if [ -z "$(unfinished)" ] && [ "${#updates[@]}" = 0 ]; then return 0; fi
  if [ -n "$STRICT" ]; then repair; return; fi # the update has a page with a list, and nothing else may come
  packager dpkg --force-confold --configure -a || true
  [ -z "$(unfinished)" ] || packager "${APT[@]}" -o APT::Get::Remove=false install -f || true # what it needs was perhaps not unpacked yet
}
apt() { # <command> ...: reading the lists changes nothing on the server, and only "purge" may remove something
  case $1 in update) ;; purge) mend || return 1 ;; *) mend || return 1; set -- -o APT::Get::Remove=false "$@" ;; esac
  packager "${APT[@]}" "$@"
}
apt_source() { apt update -o Dir::Etc::sourcelist="$1" -o Dir::Etc::sourceparts=- -o APT::Get::List-Cleanup=0 -o APT::Update::Error-Mode=any; } # <file>: reads only this source, and fails if it does not answer
need() { command -v "$1" > /dev/null || { apt update && apt install "$2"; } || die "Не ставится пакет $2: $REASON."; } # <command> <package>

try() { # <function> ...: any failing command ends the function. RC = how it ended. Never call it after "if", "&&" or "||"
  set +e
  (set -e; "$@")
  RC=$?
  set -e
}

tint() { case $1 in "●"* | "✔"*) TINT=$G ;; "▲"*) TINT=$Y ;; "✘"*) TINT=$R ;; "○"*) TINT=$D ;; *) TINT="" ;; esac; } # <text>: its first sign gives the colour: good, look here, fault, not there
row() { tint "$2"; ROWS+=("$1" "$2" "${3-$TINT}"); } # <name, or "|heading"> <value> [colour]: one line of the next box

box() { # <title> [explanation]: both and the rows in a frame. Values wider than the window go on in the next line
  local i left=0 wide=$((${#1} + 3 + ${#VERSION})) length side="" end="" bar name text title="  v$VERSION"
  for ((i = 0; i < ${#ROWS[@]}; i += 3)); do if [[ ${ROWS[i]} != \|* ]] && [ "${#ROWS[i]}" -gt "$left" ]; then left=${#ROWS[i]}; fi; done
  for ((i = 0; i < ${#ROWS[@]}; i += 3)); do
    length=$((left + 2 + ${#ROWS[i + 1]}))
    if [[ ${ROWS[i]} == \|* ]]; then length=$((${#ROWS[i]} - 1)); fi
    if [ "$length" -gt "$wide" ]; then wide=$length; fi
  done
  if [ -n "$FACE" ]; then
    if [ -n "${2:-}" ] && [ "$wide" -lt 76 ]; then wide=76; fi
    if [ "$wide" -gt "$((FACE - 4))" ]; then wide=$((FACE - 4)); fi
    side="${G}│$N " end=" ${G}│$N"
    printf -v bar '%*s' "$((wide + 2))" ""; bar=${bar// /─}
  fi
  tint "$1"
  [ -z "$side" ] || echo "${G}╭$bar╮$N"
  if [ $((${#1} + ${#title})) -gt "$wide" ]; then title=""; fi
  framed "${TINT:-$G}$B${1:0:wide}$N$D$title$N" "$((${#1} + ${#title}))"
  [ -z "$side" ] || echo "${G}├$bar┤$N"
  if [ -n "${2:-}" ]; then
    while IFS= read -r text; do framed "$text" "${#text}"; done < <(wrap "$2" "$wide")
    if [ "${#ROWS[@]}" != 0 ]; then if [ -n "$side" ]; then echo "${G}├$bar┤$N"; else echo; fi; fi
  fi
  for ((i = 0; i < ${#ROWS[@]}; i += 3)); do
    if [[ ${ROWS[i]} == \|* ]]; then framed "$C$B${ROWS[i]:1}$N" "$((${#ROWS[i]} - 1))"; continue; fi
    printf -v name '%s%*s' "${ROWS[i]}" "$((left + 2 - ${#ROWS[i]}))" ""
    while IFS= read -r text; do
      framed "$D$name$N${ROWS[i + 2]}$text$N" "$((${#name} + ${#text}))"
      name=${name//?/ }
    done < <(wrap "${ROWS[i + 1]}" "$((wide - left - 2))")
  done
  [ -z "$side" ] || echo "${G}╰$bar╯$N"
  echo
  ROWS=()
}

framed() { if [ -n "$side" ]; then printf '%s%s%*s%s\n' "$side" "$1" "$((wide - $2))" "" "$end"; else echo "$1"; fi; } # <text> <its letters without the colours>: a line of the box above

tick() { # <key>: a number turns its box over, A ticks all. On a Russian keyboard the same key gives "ф"
  case $1 in
    a | A | ф | Ф) TICKS=$BOXES ;;
    [1-9]) if [[ $TICKS == *"$1"* ]]; then TICKS=${TICKS/$1/}; elif [[ $BOXES == *"$1"* ]]; then TICKS+=$1; fi ;;
  esac
}

menu() { # <number under the cursor> <"number|text|colour|hint", "|heading||hint", or "" for a gap> ...: sets CHOICE. A number only moves the cursor.
  local at=$1 i key keys=() digit="" text colour hint wide=0 pad room drawn="" mark apply="" warn="" help="↑/↓ или цифра, потом Enter" # The numbers in BOXES have a box, TICKS = the ticked ones
  shift
  for i; do
    IFS='|' read -r key text _ hint <<< "$i"
    [ -z "$key" ] || keys+=("$key")
    if [ -n "$key" ] && [ -n "$hint" ] && [ "${#text}" -gt "$wide" ]; then wide=${#text}; fi # all hints begin in one column
    if [ -n "$BOXES" ] && [ -n "$key" ] && [ "$key" != 0 ] && [[ $BOXES != *"$key"* ]]; then apply=$key; fi # the line "Применить"
  done
  [ -z "$BOXES" ] || help="↑/↓ выбор · Пробел галочка · A всё · Enter применить"
  [ -z "$FACE" ] || { stty -echo -icanon; printf '\e[?25l'; }
  while true; do
    [ -z "$drawn" ] || printf '\e[%dA' "$drawn"
    for i; do
      IFS='|' read -r key text colour hint <<< "$i"
      mark=""
      if [ -n "$BOXES" ]; then if [[ $BOXES != *"${key:--}"* ]]; then mark="    "; elif [[ $TICKS == *"$key"* ]]; then mark="[✔] "; else mark="[ ] "; fi; fi
      if [ -n "$key" ] && [ "$key" = "$apply" ]; then if [ -n "$TICKS" ]; then colour=$G$B; else colour=$D; fi; fi
      if [ -n "$FACE" ]; then # a line that wraps would spoil the drawing
        text=${text:0:FACE-8-${#mark}} room=$((FACE - 9 - ${#mark} - wide))
        if [ "$room" -lt 10 ]; then hint=""; elif [ "${#hint}" -gt "$room" ]; then hint=${hint:0:room-1}…; fi
      fi
      tint "$hint"
      printf -v pad '%*s' "$((${#text} < wide ? wide - ${#text} + 1 : 1))" ""
      hint=${hint:+$pad${TINT:-$D}$hint$N}
      if [ -z "$key" ]; then printf '%s%s\n' "${FACE:+$'\r\e[K'}" "${text:+   $C$B$text$N${hint:+    ${mark}$hint}}"; continue; fi
      if [ "${#key}" = 1 ]; then mark=" $mark"; fi # 10 begins one column earlier
      if [ -n "$FACE" ] && [ "$key" = "$at" ]; then printf '\r\e[K%s %s%s. %s %s%s\n' "${G}▸$N" "$SEL" "$mark$key" "$text" "$N" "$hint"
      else printf '%s  %s\n' "${FACE:+$'\r\e[K'}" "${mark/"[✔]"/"$G"[✔]"$N"}$colour$key. $text$N${hint:+ $hint}"; fi
    done
    if [ -z "$FACE" ]; then
      [ -z "$BOXES" ] || printf '\n%s\n' "${warn:-Номер = галочка, A = всё, $apply или Enter = применить отмеченное, 0 = назад}"
      read -rt "$IDLE" -p "Выбери: " CHOICE || exit 1
      warn=""
      if ! grep -qxF -- "$CHOICE" <<< "$(printf '%s\n' "${keys[@]}" ${BOXES:+"" a A ф Ф})"; then drop 0.3; continue; fi # mistyped or pasted: none of it counts
      if [ -z "$BOXES" ] || [ "$CHOICE" = 0 ]; then break; fi
      if [ -n "$CHOICE" ] && [ "$CHOICE" != "$apply" ]; then tick "$CHOICE"; continue; fi
      if [ -n "$TICKS" ]; then break; fi
      warn="Сначала поставь галочку: номер или A"
      continue
    fi
    drawn=$(($# + 2))
    text=$help colour=$D
    if [ -n "$warn" ]; then text=$warn colour=$Y; fi
    printf '\n\r\e[K   %s\n' "$colour${text:0:FACE-4}$N"
    warn=""
    IFS= read -rsN 1 -t "$IDLE" key || exit 1
    IFS= read -rsN 1000 -t 0.03 text || true
    text=$key$text
    while [[ $text == $'\e'[[O][AB]* ]]; do # an arrow, or several while the key is held down
      for ((i = 0; i < ${#keys[@]}; i++)); do [ "${keys[i]}" != "$at" ] || break; done
      if [ "${text:2:1}" = A ]; then i=$((i + ${#keys[@]} - 1)); else i=$((i + 1)); fi
      at=${keys[i % ${#keys[@]}]} text=${text:3} digit=""
    done
    if [[ $text =~ ^[0-9]{1,2}$'\n'?$ ]]; then # a number that is not there takes the cursor away, and Enter does nothing
      while [[ $text == [0-9]* ]]; do
        if [ -n "$digit" ] && [[ " ${keys[*]} " == *" $digit${text:0:1} "* ]]; then at=$digit${text:0:1}; else at=${text:0:1}; fi
        digit=${text:0:1} text=${text:1}
      done
    else
      digit=""
      case $text in
        ' ') tick "$at" ;;
        ??*) drop 0.3; text="" ;; # pasted into the menu: none of it counts
        *) tick "$text" ;;
      esac
    fi
    if [[ $text != *$'\n' || " ${keys[*]} " != *" $at "* ]]; then continue; fi
    if [ -z "$BOXES" ] || [ -n "$TICKS" ] || [ "$at" = 0 ]; then CHOICE=$at; break; fi
    warn="Сначала поставь галочку: Пробел или A"
  done
  if [ -n "$FACE" ]; then stty "$TTY"; printf '\e[?25h\n'; fi
  text="" hint="" # only words of the menu itself, never what was typed
  for i; do
    IFS='|' read -r key pad _ _ <<< "$i"
    if [ -n "$key" ] && [ "$key" = "$CHOICE" ]; then text=$pad; fi
    if [ -n "$key" ] && [[ $BOXES == *"$key"* && $TICKS == *"$key"* ]]; then hint+=", $pad"; fi
  done
  if [ "$CHOICE" != 0 ] && [ -n "$BOXES" ]; then text="применить${hint/,/:}"; fi
  note "Выбор: $text"
}

leave() { # at every end of the menu, also after Ctrl-C: keyboard and cursor are visible again
  [ -z "$BEGAN" ] || note "Меню закрыто"
  stty "$TTY" || true
  [ -z "$FACE" ] || printf '\e[?25h' || true
}

drop() { while read -r -n 1000 -t "$1" _; do :; done; } # <seconds>: forgets what is typed or pasted, until nothing comes for so long

ask() { # <variable> <question>: Enter keeps the old value
  local answer
  read -rp "  $2 [${!1}]: " answer
  if [ -n "$answer" ]; then printf -v "$1" %s "$answer"; fi
}

pause() { # the result stays until an Enter
  drop 0.1
  printf '\n%s' "  Нажми Enter, чтобы вернуться в меню."
  read -rt "$IDLE" _ || exit 0
}

fresh() { # a new page. The old one is pushed up, not wiped: it stays in the history of the terminal
  local rows
  [ -n "$FACE" ] || { echo; return 0; }
  rows=$(stty size)
  printf '\e[%dH' "${rows% *}"; printf '\n%.0s' $(seq "${rows% *}"); printf '\e[H'
}

# ---------- what is true now ----------
# <item>_fault: why it is not as it should be, or nothing. <item>_now: a few words for the pages, with a sign in front, see tint

free_on() { df -Pm "$1" | awk 'NR == 2 { print $4 }'; } # <folder>: free space in MB
joined() { paste -sd , | sed 's/,/, /g'; } # lines to "a, b, c"
release() { sed -n "s/^$1=//p" /etc/os-release | tr -d '"'; }

find_system() { # OS and CODENAME. On a server where this cannot work it ends here
  local number
  OS=$(release ID) CODENAME=$(release VERSION_CODENAME) number=$(release VERSION_ID)
  case "$OS $number" in
    "ubuntu 22.04" | "ubuntu 24.04" | "ubuntu 26.04" | "debian 12" | "debian 13") ;;
    *) echo "Скрипт работает только на Ubuntu 22.04, 24.04, 26.04 и Debian 12, 13. Здесь $OS $number."; exit 1 ;;
  esac
  if systemd-detect-virt -cq; then echo "Это контейнер (LXC, OpenVZ): своего ядра у него нет, настроить его нельзя. Нужен сервер с KVM."; exit 1; fi
}

find_session() { # SESSION = "<client> <port> <server> <port>" of the SSH login this menu runs in, also behind sudo
  local pid=$$
  SESSION=""
  while [ -z "$SESSION" ] && [ "$pid" -gt 1 ]; do
    SESSION=$(tr '\0' '\n' < "/proc/$pid/environ" | sed -n 's/^SSH_CONNECTION=//p')
    pid=$(awk '$1 == "PPid:" { print $2 }' "/proc/$pid/status")
  done
}

sshd_says() { mkdir -p /run/sshd; { sshd -T 2> /dev/null || true; } | awk -v key="$1" '$1 == key { print $2 }' | paste -sd ' '; } # <setting>: its value in effect
key_only() { [ "$(sshd_says passwordauthentication) $(sshd_says kbdinteractiveauthentication)" = "no no" ]; }
ssh_now() {
  local port
  port=$(sshd_says port)
  if [ -z "$port" ]; then echo "✘ не принимает свои настройки"; elif key_only; then echo "● порт $port, вход только по ключу"; else echo "▲ порт $port, пароль разрешён"; fi
}

ssh_fault() { # the login counts in every run: "keep" from the console of the provider could lock out for good
  local port open
  read -r _ _ _ port <<< "$SESSION"
  open=$(ss -Hltnp | awk '/"sshd"/ && $4 !~ /^(127\.|\[::1\])/ { print $4 }' | sort -u | paste -sd ' ') # 127.0.0.1: windows that a client forwards
  if [ "$port" != "$PORT" ]; then echo "ты вошёл не по SSH через порт $PORT, поэтому не видно, работает ли он"
  elif [ -z "$(sshd_says port)" ]; then echo "не принимает свои настройки, строку с ошибкой покажет команда: sshd -t"
  elif ! has ssh; then return
  elif [ "$open" != "0.0.0.0:$PORT" ]; then echo "SSH слушает не только порт $PORT по IPv4"
  elif ! key_only; then echo "вход по паролю ещё разрешён"; fi
}

ipv4() { # the addresses and routes of this server, without the names of the cards: a new kernel may name them differently
  { ip -4 -o addr show scope global | awk '$2 !~ /^(docker|br-|veth)/ { print $4 }'
    ip -4 route show | awk '!/ dev (docker|br-|veth)/' | sed -E 's/ dev [^ ]+//; s/ +$//'; } | sort
}

ipv6_here() { [ -d /proc/sys/net/ipv6 ]; } # not there: the kernel was started without it

ipv6_left() {
  local file card
  ipv6_here || return 0
  if [ -n "$(ip -6 -o addr show | awk '$2 != "lo"')" ]; then echo "остался адрес IPv6"; return; fi
  if [ -n "$(ip -6 route show table all | awk '!/ dev lo( |$)/')" ]; then echo "остался маршрут IPv6"; return; fi
  for file in /proc/sys/net/ipv6/conf/*/disable_ipv6; do
    card=${file%/*} card=${card##*/}
    if [ "$card" != lo ] && [ "$(< "$file")" != 1 ]; then echo "IPv6 не выключен на одной из сетевых карт"; return; fi # its name can hold its address
  done
}

ipv6_fault() {
  local left
  left=$(ipv6_left)
  if [ -n "$left" ]; then echo "$left"
  elif [ "$(ipv4)" != "$IPV4" ]; then echo "адреса или маршруты IPv4 изменились"
  elif ! timeout 15 getent ahostsv4 ubuntu.com > /dev/null; then echo "сервер не находит адреса сайтов (DNS)"; fi
}

ipv6_now() {
  if ! ipv6_here; then echo "● нет: выключен в самом ядре"
  elif [ -z "$(ipv6_left)" ]; then echo "● выключен"
  elif [ -n "$(ip -6 -o addr show scope global | awk '$4 !~ /^f[cd]/')" ]; then echo "▲ включён, адрес есть" # fc and fd: private ones
  else echo "▲ включён, адреса от провайдера нет"; fi
}

listed() { awk 'NF && $1 !~ /^#/ { print $1 }' "${1:-$ADDRESSES}" 2> /dev/null | sort -u; } # [file]: the addresses in the list

firewall_fault() { # it has to be in effect, not only written
  local rules
  rules=$(nft list table inet sysfilter 2> /dev/null) || true
  if ! systemctl is-enabled -q nftables 2> /dev/null || ! systemctl is-active -q nftables; then echo "служба nftables не включена"
  elif [ -n "$(systemctl show -P ExecStop nftables)" ]; then echo "остановка nftables стёрла бы все правила"
  elif [[ $rules != *"chain ingress"*"hook prerouting"* || $rules != *"chain egress"*"hook output"* ]]; then echo "правила не загружены"
  elif [ "$(nft list set inet sysfilter allowed | grep -oE '[0-9]+(\.[0-9]+){3}' | sort -u)" != "$(listed)" ]; then echo "загружены не те адреса, что в вайт-листе"; fi
}

firewall_now() { if [ -z "$(firewall_fault)" ]; then echo "● включён, в вайт-листе: $(listed | wc -l)"; elif [ -e "$RULES" ]; then echo "✘ не работает"; else echo "▲ выключен"; fi; }

port_numbers() { tr ', ' '\n' | awk -F- 'NF { for (n = $1; n <= $NF; n++) print n }' | sort -u; } # "1080,3090-3092": one number per line

compared() { # each setting with what the kernel has now: "group|name|now|wanted|yes if it is already so"
  local name sign value file now group="" so
  while read -r name sign value; do
    if [ "$name" = "#" ]; then group="$sign $value"; continue; fi
    so=yes now=()
    for file in /proc/sys/${name//.//}; do # a * in the name stands for every card
      { read -ra now < "$file"; } 2> /dev/null || true
      if [ "$name" = net.ipv4.ip_local_reserved_ports ]; then # the kernel sorts them and writes neighbours as 1080-1081
        if [ -n "$(comm -23 <(port_numbers <<< "$value") <(port_numbers <<< "${now[*]}"))" ]; then so=""; fi
      elif [ "${now[*]}" != "$value" ]; then so=""; break; fi
    done
    echo "$group|$name|${now[*]:-нет}|$value|$so"
  done < <(values)
}

settings_wrong() { compared | awk -F'|' '$5 == "" { print $2 }'; } # the settings that are not in effect, one per line

rest_wrong() { rest | awk -F'|' '$5 == "" { print $2 }'; systemctl is-active -q "$TUNE" || echo "настройка сетевой карты"; } # the parts of the optimization that are no settings of the kernel

settings_fault() { { rest_wrong; settings_wrong; } | awk 'NR <= 4 { text = text (NR > 1 ? ", " : "") $0 } END { print text (NR > 4 ? " и ещё " NR - 4 : "") }'; }

settings_now() {
  local all wrong rest
  all=$(wanted | wc -l) wrong=$(settings_wrong | wc -l)
  if [ ! -e "$SYSCTL_FILE" ]; then echo "○ $((all - wrong)) из $all"; return; fi
  rest=$(rest_wrong | joined)
  if [ "$wrong" = 0 ] && [ -z "$rest" ]; then echo "● $all из $all, подкачка работает"; else echo "▲ $((all - wrong)) из $all${rest:+, не действует: $rest}"; fi
}

new_runs() { [[ $(uname -r) == *xanmod* ]]; }
new_kernel() { local files=(/boot/vmlinuz-*xanmod*); printf '%s\n' "${files[@]#/boot/vmlinuz-}" | sort -V | tail -n 1; } # the newest one on the disk
new_ready() { local version; version=$(new_kernel) && [ -n "$version" ] && [ "$(cat "$KERNEL_OK" 2> /dev/null)" = "$version" ]; } # it has passed all checks. A newer one that came by another way has not
new_broken() { ! new_runs && ! new_ready && { [ -n "$(new_kernel)" ] || [[ $(grub_entry) == *xanmod* ]]; }; } # it is there, but an installation was broken off, or could not be taken back
new_first() { [[ $(next_kernel) == *xanmod* ]]; } # is it what starts if nobody chooses?

grub_entry() { # "<kernel> <its start file>" of the entry that GRUB starts by itself. Nothing if that is not certain: a one-time choice, a saved or fixed one that is not the first entry, several kernels in one entry, no GRUB
  local file=${GRUB%/*}/grubenv chosen=""
  if [ -s "$file" ]; then chosen=$(grub-editenv "$file" list 2> /dev/null || sed 's/^env_block=.*/next_entry=?/' "$file"); fi # GRUB 2.14 can keep a part of it outside of this file. If its own program does not show that part, it can hold a one-time choice
  if grep -q '^next_entry=.' <<< "$chosen"; then return 0; fi
  awk -v saved="$(sed -n 's/^saved_entry=//p' <<< "$chosen" | tail -n 1)" -v quote="'" '
    /set default=/ && !/next_entry/ { sub(/^[^"]*"/, ""); sub(/"[^"]*$/, ""); choice[++seen] = ($0 == "${saved_entry}" ? saved : $0); next }
    /^[ \t]*menuentry / && !entry { entry = 1; for (i in choice) if (choice[i] !~ /^0?$/ && (choice[i] ~ /^[ \t]*[0-9]/ || !index($0, quote choice[i] quote))) bad = 1; next } # nothing chosen: GRUB takes the first one. Otherwise its name or its id
    entry == 1 && /^}/ { entry = 2 }
    entry == 1 && $1 ~ /^linux(16|efi)?$/ { name = $2; sub(/.*vmlinuz-/, "", name); if (kernel && kernel != name) bad = 1; kernel = name }
    entry == 1 && $1 ~ /^initrd(16|efi)?$/ { for (i = 2; i <= NF; i++) if (sub(/.*initrd\.img-/, "", $i)) start = $i } # the first file can be the one for the processor
    END { if (seen && !bad && kernel) print kernel, start }' "$GRUB" 2> /dev/null || true
}

next_kernel() { local kernel start; read -r kernel start <<< "$(grub_entry)"; if [ "$kernel" = "$start" ]; then echo "$kernel"; fi; }

kernel_now() {
  if new_runs; then echo "● $(uname -r), новое"
  elif [ "$(uname -m)" != x86_64 ]; then echo "○ $(uname -r), нового для ARM нет"
  elif new_broken; then echo "✘ новое установлено не до конца, не перезагружай сервер"
  elif ! new_ready; then echo "○ $(uname -r), из дистрибутива"
  elif new_first; then echo "▲ установлено, ждёт перезагрузки"
  elif [ -n "$(next_kernel)" ]; then echo "▲ установлено, но сервер сам выбирает старое"
  else echo "▲ установлено, но не видно, какое ядро запустится"; fi
}

pending() { [ -L "$ARMED" ]; }
has() { [[ " $ITEMS " == *" $1 "* ]]; } # <item>: does the next restart bring it?

in_effect() { # <security or optimization>: is there nothing left to do on this page?
  local state
  if [ "$1" = security ]; then state=$(ssh_now; ipv6_now; firewall_now); else
    state=$(settings_now)
    if [ -z "$KERNEL" ] && [ "$(uname -m)" = x86_64 ]; then state+=$(kernel_now); fi
  fi
  [[ $state != *[○▲✘]* ]]
}

starting() { # what the server still waits for, as long as its start is not finished. Failed services do not hold it up
  case $(systemctl is-system-running) in
    initializing | starting) systemctl list-jobs --no-legend | awk '$NF == "running" { name = $2; exit } { if (!name) name = $2 } END { print name ? name : "systemd" }' ;;
  esac
}

# ---------- what will change ----------
# A table of everything that is ticked so far: "group|name|now|afterwards|yes if it is already so". The group of a setting has ": what it is good for" behind it

change() { # <group> <name> <now> <afterwards> [yes, or empty]: one line of the table
  local so=${5-}
  if [ $# = 4 ] && [ "$3" = "$4" ]; then so=yes; fi
  echo "$1|$2|$3|$4|$so"
}

table() {
  local now files so=""
  if has ssh; then
    change SSH Порт "$(sshd_says port)" "$PORT"
    change SSH "Вход по паролю" "$(if key_only; then echo нет; else echo да; fi)" нет
    case $(sshd_says permitrootlogin) in yes) now=да ;; no) now=нет ;; *password) now="только по ключу" ;; *) now="только для команд" ;; esac
    change SSH "Вход root" "$now" "только по ключу"
    case $(sshd_says addressfamily) in inet) now="только IPv4" ;; inet6) now="только IPv6" ;; *) now="IPv4 и IPv6" ;; esac
    change SSH Слушает "$now" "только IPv4"
    now=нет
    if port_numbers < /proc/sys/net/ipv4/ip_local_reserved_ports | grep -qx "$PORT"; then now=да; fi
    change SSH "Порт закреплён за SSH" "$now" да
  fi
  if has ipv6; then
    now=$(ip -6 -o addr show 2> /dev/null | awk '$2 != "lo"' | wc -l) || true
    change IPv6 "Адреса IPv6" "${now/#0/нет}" нет
    files=$({ ls /etc/netplan/*.yaml; grep -lE '^[^#]*(inet6|ip +-6)' /etc/network/interfaces /etc/network/interfaces.d/*; } 2> /dev/null | wc -l) || true
    if [ -e "$IPV6_FILE" ]; then now="без IPv6"; else now="перепишет: $files"; fi
    change IPv6 "Сетевые файлы" "$now" "без IPv6"
  fi
  if has firewall; then
    now=всё
    if [ -z "$(firewall_fault)" ]; then so=yes now="80, 443, ping"; fi
    change "Firewall (nftables)" "Открыто всем" "$now" "80, 443, ping"
    change "Firewall (nftables)" "Открыто вайт-листу" "" "все порты, адресов: $(listed | wc -l)" "$so"
    change "Firewall (nftables)" "Лимиты с одного адреса" "" "80/443 до 200 в секунду и 2048 сразу, ping до 10 в секунду" "$so"
  fi
  if has settings; then compared; rest; fi
  if has kernel || [ -n "$KERNEL" ]; then change "Новое ядро" Ядро "$(uname -r)" "${KERNEL:-XanMod LTS, номер будет дальше}" "$(if new_runs; then echo yes; fi)"; fi
}

swap_now() { case $(swapon --noheadings) in "") echo нет ;; *zram*) echo "в сжатой памяти" ;; *"$SWAP "*) echo "файл 2 ГБ" ;; *) echo своя ;; esac; }

rest() { # the parts of the optimization that are no settings of the kernel
  local card now want
  now=$(swap_now) want="файл 2 ГБ"
  if [ $(($(memory) / 1024)) -le 2500 ]; then want="в сжатой памяти, а если не выйдет, то файл 2 ГБ"; fi
  change Остальное Подкачка "$now" "$want" "$(if [ "$now" != нет ]; then echo yes; fi)"
  card=$(main_card)
  if [ -n "$card" ]; then
    now=$(tc qdisc show dev "$card" | awk '$2 !~ /^(mq|clsact|ingress)$/ { print $2 }' | sort -u | paste -sd ' ')
    if [ "$now" != noqueue ]; then change Остальное "Очередь карты" "$now" fq; fi # a bond or a bridge has none, its cards do
    now=$(buffers "$card" | awk '{ print $2 }' | sort -nu | paste -sd /) want=$(buffers "$card" | awk '{ print $3 }' | sort -nu | paste -sd /)
    if ! command -v ethtool > /dev/null; then want="до 4096"; fi # it comes with the settings, only then can the card be asked
    if [ -n "$want" ]; then change Остальное "Буферы карты" "$now" "$want, если карта примет" "$(if [ "$now" = "$want" ]; then echo yes; fi)"; fi
    read -r want _ <<< "$(spread "$card")"
    if [ "$want" != 0 ]; then
      now=$(sed 's/^[0,]*//' "/sys/class/net/$card/queues/rx-0/rps_cpus" 2> /dev/null) || true
      change Остальное Процессоры "$(if [ "$now" = "$want" ]; then echo "сеть на всех, их $(nproc)"; else echo "сеть не на всех"; fi)" "сеть на всех, их $(nproc)"
    fi
  fi
  now=$(ulimit -Sn) want=""
  if [ "$(systemctl show -P DefaultLimitNOFILE) $(systemctl show -P DefaultLimitNPROC) $(ulimit -Hn)" = "1048576 1048576 1048576" ]; then want=yes now=1048576; fi # the last one: of this login
  change Остальное "Открытые файлы" "$now" 1048576 "$want"
  change Остальное "Журнал системы" "$(if [ -e /etc/systemd/journald.conf.d/50-local.conf ]; then echo "до 300 МБ"; else echo "без своего предела"; fi)" "до 300 МБ"
}

change_page() { # before anything is installed or written. Fails if the user does not want it
  local lines name value text="" more=()
  while true; do
    lines=$(table)
    if has settings; then
      text="Настройки ядра: изменится $(grep -c '^[^|]*: .*|$' <<< "$lines" || true) из $(wanted | wc -l), остальные уже такие."
      more=("2|Показать каждую настройку")
    fi
    while IFS=$'\t' read -r name value; do row "$name" "$value" "$(if [[ $value == *"уже так" ]]; then echo "$D"; fi)"; done < <(awk -F'|' '
      function flush() { if (n) print name "\t" (left ? left " из " n ": " what : n " из " n ", уже так"); n = left = 0 }
      $1 != group { flush(); group = $1; settings = split(group, part, ": ") == 2; name = part[1]; what = part[2]
        if (!settings || !inside) print "|" (settings ? "Настройки ядра" : group) "\t"
        inside = settings }
      settings { n++; if ($5 == "") left++; next }
      { print $2 "\t" ($5 != "" ? ($3 == "" ? $4 : $3) ", уже так" : ($3 == "" ? $4 : $3 " → " $4)) }
      END { flush() }' <<< "$lines")
    fresh
    box "Что изменится" "$text"
    menu 1 "1|Применить|$G$B" "${more[@]}" "0|Назад"
    case $CHOICE in
      1) return 0 ;;
      2) details "Каждая настройка" "$(grep '^[^|]*: ' <<< "$lines")" ;;
      *) return 1 ;;
    esac
  done
}

details() { # <title> <lines of a table> [after]: in pages that fit the window. A group that goes on has its name on the next page too. "after" the restart: what is in effect and what is not
  local group name now after so last="" text size used=0 height page pages=("")
  local -A was=()
  if [ -n "${3:-}" ]; then while IFS='|' read -r group name now _; do was[$group$name]=$now; done < "$STATE/last/plan"; fi
  height=$(stty size) height=$((${height% *} - 10))
  while IFS='|' read -r group name now after so; do
    if [ -z "${3:-}" ]; then text="${now:-нет} → $after"; if [ -n "$so" ]; then text="$now, уже так"; fi
    elif [ -z "$so" ]; then text="нужно $after, сейчас ${now:-нет}" name="▲ $name"
    else text=${was[$group$name]:-}; if [ "$text" = "$now" ]; then text=""; fi; text+=${text:+ → }${now:-$after} name="✔ $name"; fi
    text="$name  $text" size=1
    if [ -n "$FACE" ] && [ "${#text}" -gt $((FACE - 8)) ]; then text=${text/"$name"/"$name"$'\n'"  "} size=$(wrap "$text" $((FACE - 6)) | wc -l); fi
    if [ -n "$FACE" ] && [ "$used" != 0 ] && [ $((used + size + 1)) -gt "$height" ]; then pages+=(""); used=0 last=""; fi
    if [ "$group" != "$last" ]; then pages[-1]+="|${group%%: *}"$'\n'; used=$((used + 1)) last=$group; fi
    pages[-1]+=$text$'\n'; used=$((used + size))
  done <<< "$2"
  for ((page = 1; page <= ${#pages[@]}; page++)); do
    while IFS= read -r text; do
      if [[ $text == \|* ]]; then row "$text" ""; elif [[ $text == *"уже так" ]]; then row "" "$text" "$D"; elif [ -n "$text" ]; then row "" "$text"; fi
    done <<< "${pages[page - 1]}"
    fresh
    box "$1"
    if [ $page = ${#pages[@]} ]; then menu 0 "0|Назад"; else menu 1 "1|Дальше ($((page + 1)) из ${#pages[@]})" "0|Назад"; fi
    if [ "$CHOICE" != 1 ]; then return 0; fi
  done
}

# ---------- one run, one restart, one undo ----------

paths() { # everything that a run can change, except what stays on purpose: the swap file with its line in /etc/fstab, the new kernel, the names of the cards, the white list, installed packages
  printf '%s\n' /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf "$SSH_FILE" "$PORTS_FILE" \
    /etc/netplan/*.yaml /etc/network/interfaces /etc/network/interfaces.d/* /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg "$IPV6_FILE" \
    /etc/nftables.conf "$RULES" $UNITS/nftables.service.d/10-keep-rules.conf $UNITS/sysinit.target.wants/nftables.service \
    "$SYSCTL_FILE" /etc/modules-load.d/99-zz-local.conf /etc/systemd/{journald,system,user}.conf.d/50-local.conf \
    /etc/security/limits.d/99-zz-local.conf /etc/pam.d/common-session{,-noninteractive} "$UDEV_FILE" \
    "$UNITS/$TUNE" "$UNITS/multi-user.target.wants/$TUNE" | sort -u
}

arm() { # the old state and the timer are safely on the disk before the first edit
  local path name kind so
  mkdir -p "$RUN/old"
  chmod 700 "$STATE" "$RUN"
  for path in $(paths); do
    if [ -e "$path" ] || [ -L "$path" ]; then mkdir -p "$RUN/old${path%/*}"; cp -a "$path" "$RUN/old$path"; echo "old $path"; else echo "none $path"; fi
  done > "$RUN/paths"
  BOOT=$(< "$BOOT_ID")
  for name in ITEMS PORT OLD_PORT IPV4 KERNEL BOOT; do printf '%s=%q\n' "$name" "${!name}"; done > "$RUN/run.conf"
  { table || true; } > "$RUN/plan" # only for the pages: a mistake in it is no reason to stop
  while IFS='|' read -r _ name path kind so; do [ -n "$so" ] || note "    $name: ${path:+$path → }$kind"; done < "$RUN/plan"
  ln -sfn "$RUN" "$STATE/last"
  # No default dependencies: on a server without network the start may never come to the point where ordinary timers begin.
  # systemd restarts the server however the undo ends, also if it hangs.
  # The time counts from the start of the server: with OnActiveSec= it would begin anew at every "daemon-reload", and any package can bring one
  cat > "$UNITS/$UNDO.service" <<EOF
[Unit]
Description=Put the old settings back and restart
DefaultDependencies=no
SuccessAction=reboot-force
FailureAction=reboot-force
[Service]
Type=oneshot
ExecStart=$PROGRAM undo timer
TimeoutStartSec=2min
EOF
  cat > "$UNITS/$UNDO.timer" <<EOF
[Unit]
Description=Put the old settings back if nobody confirms the new ones
DefaultDependencies=no
[Timer]
OnBootSec=600
AccuracySec=1s
[Install]
WantedBy=timers.target
EOF
  mkdir -p "${BEFORE_RESTART%/*}" # until the restart, which empties /run, it is 10 minutes from now. The empty line takes back the 600
  awk '{ printf "[Timer]\nOnBootSec=\nOnBootSec=%d\n", $1 + 600 }' /proc/uptime > "$BEFORE_RESTART"
  sync
  systemctl daemon-reload
  systemctl enable --now "$UNDO.timer"
  pending
  systemctl is-active "$UNDO.timer"
  sync
}

put_back() { # <old or none> <path>: in one move, so a reset leaves the old or the new file, never half of one
  local copy=${2%/*}/.${2##*/}.new # hidden: nothing reads it if a reset leaves it there
  if [ "$1" = none ]; then rm -f "$2"; return; fi
  rm -f "$copy" && cp -a "$STATE/last/old$2" "$copy" && mv -fT "$copy" "$2"
}

undo() { # started only by systemd, which restarts the server afterwards. An error at one path does not stop the others
  local kind path failed=0
  if ! pending; then echo "nothing to undo: kept, or already done"; exit 0; fi
  set +e
  while read -r kind path; do put_back "$kind" "$path" || { echo "not restored: $path"; failed=$((failed + 1)); }; done < "$STATE/last/paths" || failed=$((failed + 1))
  sync
  if [ $failed != 0 ]; then note "= ✘ Возврат старого состояния: файлов с ошибкой: $failed, следующая попытка через 10 минут после перезагрузки"; exit 1; fi # the timer stays enabled
  note "= ▲ Изменения не подтверждены: старое состояние возвращено, перезагрузка"
  touch "$STATE/last/undone"
  rm -f "$ARMED"
  sync
  exit 0
}

go_back() { say "Возвращаю старое состояние. Сервер сейчас перезагрузится."; systemctl start --no-block "$UNDO.service" || die "Возврат не запустился. Таймер работает: старое состояние вернётся само через $(minutes_left) мин."; exit 0; }

write_ssh() { # other lines with these words are switched off: ports add up, and of the rest the first one counts
  local words='Port|ListenAddress|AddressFamily|PasswordAuthentication|KbdInteractiveAuthentication|ChallengeResponseAuthentication|PubkeyAuthentication|PermitRootLogin'
  sed -Ei "s/^[[:space:]]*($words)[[:space:]=]/#&/I" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf
  grep -Eqi '^[[:space:]]*Include[[:space:]].*sshd_config\.d/\*' /etc/ssh/sshd_config || sed -i '1i Include /etc/ssh/sshd_config.d/*.conf' /etc/ssh/sshd_config
  mkdir -p "${SSH_FILE%/*}"
  cat > "$SSH_FILE" <<EOF
# Login only by key, only over IPv4
Port $PORT
AddressFamily inet
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
EOF
  [ "$(sshd_says port)" = "$PORT" ] # otherwise a file is not read, or sshd refuses it: better now than after the restart
  write_ports
}

write_ports() { # reserved: no outgoing connection may take them, or a service could not open its port after the next restart
  local now ssh
  now=$(cat /proc/sys/net/ipv4/ip_local_reserved_ports) ssh=$(sshd_says port)
  echo "net.ipv4.ip_local_reserved_ports = $PORTS,${ssh// /,}${now:+,$now}" > "$PORTS_FILE"
}

write_ipv6() { # the same files in every case, also if the kernel was started without IPv6: somebody may take that option away
  local plans=(/etc/netplan/*.yaml)
  if [ "${#plans[@]}" != 0 ]; then no_ipv6 "${plans[@]}"; fi
  no_ipv6_ifupdown /etc/network/interfaces /etc/network/interfaces.d/*
  keep_names
  if [ -d /etc/cloud/cloud.cfg.d ]; then echo 'network: {config: disabled}' > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg; fi
  cat > "$IPV6_FILE" <<'EOF'
# No IPv6. Only the server itself keeps ::1, and that line has to be the last one
-net.ipv6.conf.all.disable_ipv6 = 1
-net.ipv6.conf.default.disable_ipv6 = 1
-net.ipv6.conf.lo.disable_ipv6 = 0
EOF
}

keep_names() { # the network files name the card, but a newer kernel can call it differently (enp1s0f0 becomes enp1s0f0np0), or cloud-init no longer names it. The undo leaves this file, as it leaves the new kernel
  local card driver
  for card in /sys/class/net/*; do
    driver=$(readlink "$card/device/driver") || continue # no hardware
    echo "${driver##*/} $(cat "$card"/{bonding_slave/perm_hwaddr,address} 2> /dev/null | head -n 1) ${card##*/}"
  done | awk '
    BEGIN { print "# Every network card keeps this name, whatever the kernel or cloud-init would call it" }
    { n[$1, $2]++; one[NR] = $1 SUBSEP $2; line[NR] = sprintf("SUBSYSTEM==\"net\", ACTION==\"add\", DRIVERS==\"%s\", ATTR{address}==\"%s\", NAME=\"%s\"", $1, $2, $3) }
    END { for (i = 1; i <= NR; i++) if (n[one[i]] == 1) print line[i] }' > "$NAMES_FILE" # two with the same address: the rule could not tell them apart, and the names of the kernel go by the slot
}

no_ipv6_ifupdown() { # <file> ...: takes out the inet6 parts, and from the others the commands with "ip -6"
  local file text
  for file; do
    [ -f "$file" ] || continue
    text=$(awk '
      !more { # a line that ends with \ goes on in the next one
        if ($1 ~ /^(iface|mapping|auto|allow-.*|source|source-directory|no-auto-down|no-scripts|rename|template)$/) six = $1 == "iface" && $3 == "inet6"
        gone = six || $0 ~ /^[ \t]*(pre-|post-)?(up|down)[ \t]+(.*[ \t\/])?ip[ \t]+(-6|-f[ \t]+inet6)[ \t]/
      }
      { more = /\\$/ }
      !gone' "$file")
    echo "$text" > "$file"
  done
}

no_ipv6() { # <netplan file> ...: takes out everything of IPv6. All values stay text (BaseLoader): a hardware address like 52:54:00:12:34:56 would become a number
  python3 - "$@" <<'EOF'
import ipaddress, sys, yaml

def v6(value):
    try:
        return ipaddress.ip_interface(str(value)).version == 6
    except ValueError:
        return False

def clean(card):
    card = {k: v for k, v in (card or {}).items() if k != "gateway6" and not k.startswith("ipv6-") and k != "dhcp6-overrides"}
    if "addresses" in card:  # an address is a text, or {address: options}
        card["addresses"] = [a for a in card["addresses"] if not v6(next(iter(a)) if isinstance(a, dict) else a)]
    for key in ("routes", "routing-policy"):
        if key in card:
            card[key] = [r for r in card[key] if not any(v6(r.get(k)) for k in ("to", "via", "from"))]
    names = card.get("nameservers") or {}
    if "addresses" in names:
        names["addresses"] = [a for a in names["addresses"] if not v6(a)]
    for box in (card, names):
        for key in [k for k in ("addresses", "routes", "routing-policy") if box.get(k) == []]:
            del box[key]
    card.update({"dhcp6": "false", "accept-ra": "false", "link-local": []})
    return card

for path in sys.argv[1:]:
    with open(path) as file:
        data = yaml.load(file, yaml.BaseLoader) or {}
    for kind, cards in (data.get("network") or {}).items():
        if isinstance(cards, dict) and kind != "openvswitch":
            data["network"][kind] = {name: clean(card) for name, card in cards.items()}
    with open(path, "w") as file:
        yaml.safe_dump(data, file, sort_keys=False)
EOF
}

write_firewall() {
  mkdir -p "${RULES%/*}" $UNITS/nftables.service.d
  firewall_rules "$ADDRESSES" > "$RULES"
  chmod 600 "$RULES"
  nft -c -f "$RULES"
  echo "include \"$RULES\"" > /etc/nftables.conf
  printf '%s\n' '# Stopping or restarting this service must not erase the rules of other programs' '[Service]' 'ExecStop=' > $UNITS/nftables.service.d/10-keep-rules.conf
  systemctl enable nftables
}

firewall_rules() { # <address file>. Loading it replaces only this table, in one move
  cat <<EOF
table inet sysfilter {}
delete table inet sysfilter
table inet sysfilter {
  set allowed { type ipv4_addr; elements = { $(listed "$1" | paste -sd ,) }; }
  set tcp_rate { type ipv4_addr; size 65535; flags dynamic,timeout; timeout 1m; }
  set tcp_open { type ipv4_addr; size 65535; flags dynamic; }
  set udp_rate { type ipv4_addr; size 65535; flags dynamic,timeout; timeout 1m; }
  set ping_rate { type ipv4_addr; size 65535; flags dynamic,timeout; timeout 1m; }
  counter tcp_rate {}
  counter tcp_open {}
  counter udp_rate {}
  counter udp_reflected {}
  counter ping {}
  counter other {}
  counter broken {}
  counter foreign {}
  counter ipv6 {}
  chain ingress {
    type filter hook prerouting priority -150; policy accept;
    iifname "lo" accept
    iifname "docker0" accept
    iifname "br-*" accept
    meta nfproto ipv6 counter name ipv6 drop
    udp sport 67 udp dport 68 accept
    # before the next line: after the first answer all pings of a program belong to one connection
    icmp type echo-request ip saddr != @allowed update @ping_rate { ip saddr limit rate over 10/second burst 20 packets } counter name ping drop
    ct state established,related accept
    icmp type { destination-unreachable, time-exceeded, parameter-problem } accept
    ct state invalid counter name broken drop
    fib daddr type != local counter name foreign drop
    ip saddr @allowed accept
    icmp type echo-request accept
    tcp dport { 80, 443 } update @tcp_rate { ip saddr limit rate over 200/second burst 400 packets } counter name tcp_rate drop
    tcp dport { 80, 443 } add @tcp_open { ip saddr ct count over 2048 } counter name tcp_open drop
    tcp dport { 80, 443 } accept
    udp dport 443 udp sport { 17, 19, 53, 123, 161, 389, 1900, 3702, 11211 } counter name udp_reflected drop
    udp dport 443 update @udp_rate { ip saddr limit rate over 200/second burst 400 packets } counter name udp_rate drop
    udp dport 443 accept
    counter name other drop
  }
  chain egress {
    type filter hook output priority 0; policy accept;
    oifname { "lo", "docker0" } accept
    oifname "br-*" accept
    meta nfproto ipv6 meta l4proto tcp reject with tcp reset
    meta nfproto ipv6 reject with icmpv6 type no-route
  }
}
EOF
}

memory() { awk '$1 == "MemTotal:" { print $2 }' /proc/meminfo; } # in kB
current() { cat "/proc/sys/${1//.//}" 2> /dev/null || echo 0; } # <setting>
at_least() { local now; now=$(current "$1"); echo "$1 = $((now > $2 ? now : $2))"; } # <setting> <number>: only upwards, never below what the system already has

settings() { # <memory in kB>: the settings of node-accelerator with his scaling, "name = value". Where he writes "default", * stands for every card: one that is there already keeps its own value otherwise
  local mb=$(($1 / 1024)) socket=134217728 start=2097152 tcp overcommit=1 known page panic
  if [ $mb -le 1200 ]; then socket=16777216 start=524288 overcommit=0
  elif [ $mb -le 2500 ]; then socket=33554432 start=1048576
  elif [ $mb -le 8500 ]; then socket=67108864; fi
  tcp=$socket
  if [ $mb -le 4500 ]; then tcp=16777216; elif [ $mb -le 8500 ]; then tcp=33554432; fi
  known=$(($1 * 1024 / 8 / 320)) # connections: an eighth of the memory, 320 bytes each
  if [ $known -gt 2000000 ]; then known=2000000; elif [ $known -lt 262144 ]; then known=262144; fi
  page=$(($(getconf PAGESIZE) / 8)) # the kernel rounds the table up to whole pages
  panic=$(current kernel.panic)
  if [ "$panic" = 0 ]; then panic=10; fi
  cat <<EOF
# Скорость соединений: меньше падает на плохой связи
net.ipv4.tcp_congestion_control = bbr
net.core.default_qdisc = fq
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_no_metrics_save = 1
net.ipv4.tcp_notsent_lowat = 131072
net.ipv4.tcp_mtu_probing = 1
net.ipv4.tcp_min_snd_mss = 512
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_ecn = 2
net.ipv4.tcp_sack = 1
net.ipv4.tcp_window_scaling = 1
# Память соединений: быстрым и дальним хватает места
net.core.rmem_max = $socket
net.core.wmem_max = $socket
net.core.rmem_default = $start
net.core.wmem_default = $start
net.ipv4.tcp_rmem = 4096 131072 $tcp
net.ipv4.tcp_wmem = 4096 65536 $tcp
net.ipv4.udp_rmem_min = 16384
net.ipv4.udp_wmem_min = 16384
$(at_least net.core.optmem_max 131072)
# Очереди: пики нагрузки проходят без потерь
net.core.netdev_max_backlog = 250000
net.core.somaxconn = 65535
net.ipv4.tcp_max_syn_backlog = 65535
net.core.netdev_budget = 600
net.core.netdev_budget_usecs = 8000
net.core.rps_sock_flow_entries = 32768
# Жизнь соединений: помещается больше, брошенные забываются
net.netfilter.nf_conntrack_max = $known
net.netfilter.nf_conntrack_buckets = $(((known / 4 + page - 1) / page * page))
net.netfilter.nf_conntrack_tcp_timeout_established = 7440
net.ipv4.tcp_keepalive_time = 1200
net.ipv4.tcp_keepalive_intvl = 30
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_rfc1337 = 1
net.ipv4.tcp_max_tw_buckets = 2000000
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_synack_retries = 2
net.ipv4.tcp_syn_retries = 2
net.ipv4.ip_local_port_range = 20000 65535
# Защита сети: чужие не меняют серверу маршруты
net.ipv4.conf.all.rp_filter = 2
net.ipv4.conf.default.rp_filter = 2
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.*.send_redirects = 0
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.*.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
EOF
  if ipv6_here; then printf '%s\n' 'net.ipv6.conf.all.accept_redirects = 0' 'net.ipv6.conf.all.accept_source_route = 0'; fi
  cat <<EOF
# Память и файлы: подкачка только при нужде, больше файлов
vm.swappiness = 10
vm.dirty_ratio = 10
vm.dirty_background_ratio = 5
vm.overcommit_memory = $overcommit
$(at_least vm.max_map_count 262144)
fs.file-max = 9223372036854775807
$(at_least fs.nr_open 2097152)
$(at_least fs.inotify.max_user_watches 524288)
$(at_least fs.inotify.max_user_instances 8192)
kernel.panic = $panic
EOF
}

values() { # what has to be in effect, with a heading for each group: as it was written, or with PLANNING as it would be written now
  local ssh
  ssh=$(if [ -n "$PLANNING" ] && has ssh; then echo "$PORT"; else sshd_says port; fi)
  if [ -e "$SYSCTL_FILE" ] && ! { [ -n "$PLANNING" ] && has settings; }; then cat "$SYSCTL_FILE"; else settings "$(memory)"; fi |
    awk -v ports="net.ipv4.ip_local_reserved_ports = $PORTS,${ssh// /,}" '{ print } $1 == "net.ipv4.ip_local_port_range" { print ports }' # written into a file of its own
}

wanted() { values | grep ' = '; }

write_settings() {
  local file
  settings "$(memory)" > "$SYSCTL_FILE"
  write_ports
  printf '%s\n' tcp_bbr sch_fq nf_conntrack > /etc/modules-load.d/99-zz-local.conf # without the last one its limits are silently not applied
  mkdir -p /etc/systemd/{journald,system,user}.conf.d /etc/security/limits.d
  printf '%s\n' '[Journal]' Storage=persistent SystemMaxUse=300M SystemKeepFree=500M SystemMaxFileSize=50M Compress=yes > /etc/systemd/journald.conf.d/50-local.conf
  for file in /etc/systemd/{system,user}.conf.d/50-local.conf; do printf '%s\n' '[Manager]' DefaultLimitNOFILE=1048576 DefaultLimitNPROC=1048576 > "$file"; done # for services
  printf '%s 1048576\n' '* soft nofile' '* hard nofile' '* soft nproc' '* hard nproc' 'root soft nofile' 'root hard nofile' > /etc/security/limits.d/99-zz-local.conf # for logins. * does not count for root
  for file in /etc/pam.d/common-session{,-noninteractive}; do
    if [ ! -f "$file" ] || grep -q '^session.*pam_limits.so' "$file"; then continue; fi
    [ -z "$(tail -c 1 "$file")" ] || echo >> "$file"
    echo 'session required pam_limits.so' >> "$file"
  done
  realtek_rule
  # Wants=irqbalance: it spreads the interrupts, and it comes and goes with this file
  cat > "$UNITS/$TUNE" <<EOF
[Unit]
Description=Tune the network card and switch on swap
Wants=network-online.target irqbalance.service
After=network-online.target
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$PROGRAM tune
TimeoutStartSec=3min
[Install]
WantedBy=multi-user.target
EOF
  systemctl enable "$TUNE"
}

realtek_rule() { # with TSO some of these cards hang, and the new kernel switches it on by itself
  local card
  for card in /sys/class/net/*; do
    if [[ $(readlink "$card/device/driver") == */r8169 ]]; then
      # shellcheck disable=SC2016 # udev fills in $name
      echo 'ACTION=="add", SUBSYSTEM=="net", DRIVERS=="r8169", RUN+="/usr/sbin/ethtool -K $name tso off sg off"' > "$UDEV_FILE"
    fi
  done
}

write_all() { # what the programs say goes into the log, only the steps come onto the screen
  local item
  local -A steps=([ssh]="Записываю настройки SSH." [ipv6]="Выключаю IPv6 в сетевых файлах." [firewall]="Записываю правила Firewall (nftables)." [settings]="Записываю настройки ядра, лимиты и службу для сетевой карты.")
  for item in "${ALL[@]}"; do if has "$item"; then say "${steps[$item]}"; "write_$item" >> "$LOG" 2>&1; fi; done
  sync
}

# ---------- at every start of the server ----------

tune() { # started by systemd, see write_settings. What this server does not have is left out, and the journal of the service names it
  local card="" file failed=0
  set +e
  for _ in {1..20}; do card=$(main_card); [ -z "$card" ] || break; sleep 1; done # the route can come later than the network
  if [ -n "$card" ]; then
    spread_work "$card"
    tune_card "$card" || failed=1
  else
    echo "no default route: the card is not tuned"; failed=1
    for file in /sys/class/net/*/device; do file=${file%/device}; spread_work "${file##*/}"; done
  fi
  for file in /sys/kernel/mm/transparent_hugepage/{enabled,defrag}; do echo never > "$file"; done
  for file in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo performance > "$file"; done
  try make_swap
  note "При старте сервера: сетевая карта $(if [ $failed = 0 ]; then echo настроена; else echo "настроена не полностью"; fi), подкачка: $(swap_now)"
  exit $failed
}

main_card() { # the network card with the default route
  { ip -4 route show default; ip -6 route show default 2> /dev/null || true; } | awk '{ for (i = 1; i < NF; i++) if (!card && $i == "dev") card = $(i + 1) } END { print card }'
}

spread() { # <card>: which processors take its packets, and how many connections each of its queues remembers. "0 0": the card does it by itself
  local queues=(/sys/class/net/"$1"/queues/rx-*) left mask="" flows=32768 bits
  left=$(nproc)
  if [ "$left" -le 1 ] || [ "${#queues[@]}" -ge "$left" ]; then echo 0 0; return; fi
  while [ $((flows * ${#queues[@]})) -gt 32768 ] && [ $flows -gt 256 ]; do flows=$((flows / 2)); done
  while [ "$left" -gt 0 ]; do # one bit for each processor, in groups of 32
    bits=$((left < 32 ? left : 32))
    printf -v mask '%x%s' $(((1 << bits) - 1)) "${mask:+,$mask}"
    left=$((left - bits))
  done
  echo "$mask $flows"
}

spread_work() { # <card>
  local mask flows queue
  read -r mask flows <<< "$(spread "$1")"
  for queue in /sys/class/net/"$1"/queues/rx-*; do echo "$mask" > "$queue/rps_cpus"; echo "$flows" > "$queue/rps_flow_cnt"; done
  echo "$1: processors $mask, connections per queue $flows"
}

buffers() { # <card>: "rx 256 4096", what it has and what we want, for each direction that can be changed
  if [[ $(readlink "/sys/class/net/$1/device/driver") == */hv_netvsc ]]; then return 0; fi # there it is the memory shared with the host
  { ethtool -g "$1" 2> /dev/null || true; } | awk '$1 == "RX:" || $1 == "TX:" {
    if (!($1 in most)) { most[$1] = $2; next }
    want = most[$1] + 0 > 4096 ? 4096 : most[$1] + 0
    if ($2 ~ /^[0-9]+$/ && most[$1] ~ /^[0-9]+$/) print tolower(substr($1, 1, 2)), $2, ($2 + 0 < want ? want : $2) }'
}

tune_card() { # <card>: only what differs, because some cards go down and up again for it. Fails if the card refuses something
  local side now name short want rings=() failed=0
  while read -r side now want; do if [ "$now" != "$want" ]; then rings+=("$side" "$want"); fi; done < <(buffers "$1")
  if [ "${#rings[@]}" != 0 ]; then ethtool -G "$1" "${rings[@]}" || failed=1; fi
  while read -r name short want; do
    now=$(ethtool -k "$1" 2> /dev/null | awk -v name="$name:" '$1 == name { print $2, $3 }')
    case $now in "" | "$want "* | *fixed*) ;; *) ethtool -K "$1" "$short" "$want" || failed=1 ;; esac
  done <<'EOF'
generic-receive-offload gro on
large-receive-offload lro off
EOF
  case $(tc qdisc show dev "$1") in # a card gets its queue when it goes up, and Ubuntu 26.04 does that before it reads our settings
    *"qdisc fq "* | *"qdisc noqueue "*) ;; # a bond or a bridge has no queue, its cards do
    *"qdisc mq 0: root"*) { tc qdisc replace dev "$1" root handle 1: mq && tc qdisc del dev "$1" root; } || failed=1 ;; # 0: nobody has chosen it. Ours goes at once, then the kernel makes its own anew, one for each queue of the card
    *" 0: root"*) { tc qdisc replace dev "$1" root handle 1: fq && tc qdisc del dev "$1" root; } || failed=1 ;;
  esac
  ip link set dev "$1" txqueuelen 10000 || failed=1
  echo "$1: buffers ${rings[*]:-unchanged}, refused: $failed"
  return $failed
}

make_swap() { # only if there is none: small servers compress a part of their memory, the others get a file. At every start again: another kernel may have no zram
  local memory device="" n
  memory=$(memory)
  if [ -z "$(swapon --noheadings)" ] && [ $((memory / 1024)) -le 2500 ] && quiet modprobe zram; then
    for n in {1..10}; do
      quiet udevadm settle --timeout=5 || true # it may still hold the device that has just been made
      device=$(zramctl --find --size $((memory * 512)) --algorithm lz4 2>> "$LOG") || device=""
      if [ -z "$device" ] && [ "$n" -gt 5 ]; then device=$(zramctl --find --size $((memory * 512)) 2>> "$LOG") || device=""; fi # with the compressor that this kernel has
      [ -z "$device" ] || break
      sleep 0.3
    done
    if [ -n "$device" ] && ! { quiet mkswap "$device" && quiet swapon -p 100 "$device"; }; then quiet zramctl --reset "$device" || true; fi
  fi
  if [ -z "$(swapon --noheadings)" ]; then
    rm -f "$SWAP" # half of one, or it cannot be used
    if [ "$(free_on /)" -lt 3072 ]; then die "Подкачки не будет: на диске свободно меньше 3 ГБ."; fi
    if ! { { quiet fallocate -l 2G "$SWAP" || quiet dd if=/dev/zero of="$SWAP" bs=1M count=2048; } && chmod 600 "$SWAP" && quiet mkswap "$SWAP" && sync && quiet swapon "$SWAP"; }; then
      rm -f "$SWAP"
      die "Подкачки не будет: система её не включает. Подробности: $LOG"
    fi
  fi
  if [[ $(swapon --noheadings) == *"$SWAP "* ]] && ! grep -q "^$SWAP " /etc/fstab; then # named there only while it works
    [ -z "$(tail -c 1 /etc/fstab)" ] || echo >> /etc/fstab
    echo "$SWAP none swap sw 0 0" >> /etc/fstab
    sync
  fi
}

# ---------- the new kernel ----------
# Installed during the preparation, and the default at once. No undo brings the old one back

processor_level() { # 1 to 3: which builds this processor can run
  local flags flag level=1
  flags=" $(grep -m1 '^flags' /proc/cpuinfo | cut -d: -f2) "
  for flag in cx16 lahf_lm popcnt sse4_1 sse4_2 ssse3; do if [[ $flags != *" $flag "* ]]; then echo $level; return; fi; done
  level=2
  for flag in avx avx2 bmi1 bmi2 f16c fma abm movbe xsave; do if [[ $flags != *" $flag "* ]]; then echo $level; return; fi; done
  echo 3
}

initrd_ok() { # <version>: can its start file be read to the end? An unfinished one is there too
  local list tool=(lsinitramfs)
  if ! command -v lsinitramfs > /dev/null; then tool=(3cpio --list); fi # Ubuntu 26.04 without the other one, which only calls this one there
  # 3cpio 0.14 runs for ever where the file breaks off. "timeout" ends it with TERM, which is ignored during the installation, so here it counts again
  list=$(trap - TERM; timeout 60 "${tool[@]}" "/boot/initrd.img-$1" 2>> "$LOG") && grep -qE '^(\.?/)?init$' <<< "$list" # the first part alone, for the processor, has no "init"
}

driver_ok() { # <version>: it has the drivers of all network cards, as modules or built in. No card to be seen is not "all right"
  local card driver seen=""
  for card in /sys/class/net/*; do
    driver=$(readlink "$card/device/driver/module" || readlink "$card/device/driver") || continue # no hardware
    seen=yes
    modinfo -k "$1" "${driver##*/}" > /dev/null 2>&1 || return 1
  done
  [ -n "$seen" ]
}

build_start_file() { packager dpkg-reconfigure "linux-image-$1" || true; } # <version>: once more, by the package itself. The one that is there stays until the new one is complete

remove_kernel() { # fails if it is still there afterwards, or if GRUB would still start it
  local packages
  rm -f "$BOOT_ORDER"
  packages=$(dpkg-query -W -f '${Package} ${db:Status-Status}\n' 'linux-*xanmod*' 2> /dev/null | awk '$2 !~ /^(not-installed|config-files)$/ { print $1 }') || true
  # shellcheck disable=SC2086 # every package is a word of its own
  [ -z "$packages" ] || apt purge $packages || true
  quiet update-grub || true
  [ -z "$(new_kernel)" ] && [[ $(grub_entry) != *xanmod* ]]
}

kernel_source() { # <system>: reads it and nothing else
  echo "deb [signed-by=/etc/apt/keyrings/kernel.gpg] https://deb.xanmod.org $1 main" > /etc/apt/sources.list.d/kernel.list
  apt_source /etc/apt/sources.list.d/kernel.list
}

prepare_kernel() {
  local boot=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c dir system=$CODENAME version name package="" fault="" fetch=(quiet curl -fsSL --connect-timeout 15 -m 45 --retry 2)
  if [ "$(uname -m)" != x86_64 ]; then die "Новое ядро есть только для x86_64."; fi
  say "Проверяю источник нового ядра."
  if [ -r "$boot" ] && [ "$(od -An -t u1 -j4 -N1 "$boot" | tr -d ' ')" = 1 ]; then die "Включён Secure Boot: он не запустит это ядро."; fi
  if [ "$(free_on /boot)" -lt 200 ]; then die "В /boot свободно меньше 200 МБ."; fi
  need gpg gnupg
  need ethtool ethtool # for realtek_rule
  dir=$(mktemp -d 2>> "$LOG") || die "Временная папка не создаётся. Подробности: $LOG"
  "${fetch[@]}" -o "$dir/key" https://dl.xanmod.org/archive.key || "${fetch[@]}" -o "$dir/key" "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${KERNEL_KEY: -16}" || die "Ключ ядра не скачивается."
  quiet gpg --homedir "$dir" --batch --import "$dir/key" || true
  gpg --homedir "$dir" --batch --export "$KERNEL_KEY" > "$dir/ring" 2>> "$LOG" || true # only this key: apt trusts every key in the file
  gpgconf --homedir "$dir" --kill all || true
  [ -s "$dir/ring" ] || die "Ключ ядра не тот, которому можно верить."
  install -D -m 644 "$dir/ring" /etc/apt/keyrings/kernel.gpg
  rm -rf -- "${dir:?}"
  if [ "$system" = jammy ]; then system=bookworm; fi # there is none for Ubuntu 22.04, this one fits
  if ! kernel_source "$system" && ! { [ "$system" != bookworm ] && kernel_source bookworm; }; then
    rm -f /etc/apt/sources.list.d/kernel.list
    die "Источник нового ядра не отвечает."
  fi
  apt update || true
  case $(processor_level) in 3) version="v3 v2" ;; 2) version=v2 ;; *) version=v1 ;; esac
  for name in $version; do if apt-cache show "linux-xanmod-lts-x64$name" > /dev/null 2>&1; then package=linux-xanmod-lts-x64$name; break; fi; done
  [ -n "$package" ] || die "В источнике нет ядра для этого процессора."
  say "Скачиваю и ставлю новое ядро, это несколько минут."
  protect # to the end: a closed window must not leave a kernel behind that nobody has checked
  rm -f "$KERNEL_OK"
  keep_names # before the installation: most systems copy the rules into the start file of the kernel
  if ! apt install "$package"; then fault="оно не ставится, $REASON"; else
    say "Проверяю его стартовый файл и драйверы сетевых карт."
    version=$(new_kernel)
    if ! initrd_ok "$version"; then build_start_file "$version"; fi
    if ! initrd_ok "$version"; then fault="его стартовый файл не читается"
    elif ! driver_ok "$version"; then fault="в нём нет драйвера сетевой карты"
    elif ! kernel_first; then fault="GRUB не принимает новое меню, $REASON"
    elif [ -z "$(grub_entry)" ]; then fault="не видно, какое ядро выберет GRUB"
    elif [[ $(grub_entry) != "$version "* ]]; then fault="GRUB сам выбирает другое"
    elif [ "$(next_kernel)" != "$version" ]; then fault="GRUB запустил бы его без стартового файла"; fi
  fi
  if [ -n "$fault" ]; then
    if remove_kernel; then die "Новое ядро не подходит: $fault. Оно удалено, остаётся старое. Подробности: $LOG"; fi
    die "Новое ядро не подходит: $fault. Удалить его тоже не вышло. Не перезагружай сервер: он может не запуститься. Подробности: $LOG"
  fi
  realtek_rule # it stays with the kernel: the undo puts back what was there before the run, and that includes this file
  mkdir -p "$LIB"
  sync
  echo "$version" > "$KERNEL_OK"
  sync
}

kernel_first() { # every update-grub looks again, so later updates of any kernel keep this order. The old GRUB 2.06 does not know this word and does not need it: all other kernels of its systems have lower numbers. Fails if the new menu is not made
  REASON="файл не записывается"
  mkdir -p "${BOOT_ORDER%/*}" && cat > "$BOOT_ORDER" <<'EOF' && write_boot_menu && quiet update-grub
# The newest of these kernels starts by default, whatever GRUB_DEFAULT says elsewhere. To have the old choice back: delete this file, then update-grub
GRUB_TOP_LEVEL="$(ls -1 /boot/vmlinuz-*xanmod* 2> /dev/null | sort -V | tail -n 1)"
if [ -n "$GRUB_TOP_LEVEL" ]; then GRUB_DEFAULT=0; else unset GRUB_TOP_LEVEL; fi
EOF
}

write_boot_menu() { # server images hide it, but it is the only way to the older kernel if the new one does not start
  mkdir -p "${BOOT_MENU%/*}"
  printf '%s\n' '# At the start the menu can be seen for five seconds' GRUB_TIMEOUT=5 GRUB_TIMEOUT_STYLE=menu GRUB_RECORDFAIL_TIMEOUT=5 > "$BOOT_MENU"
}

# ---------- items 2 and 3: security and optimization ----------

apply() { # <security or optimization>: one page, and if wanted the other one too, then one restart and one "keep" for all of it
  local part=$1 before OTHER PLANNING=yes
  if [ -e "$UPDATE" ]; then wrong "Сначала закончи обновление: пункт 1."; return 0; fi # both would end with a restart
  ITEMS="" KERNEL="" IPV4=$(ipv4)
  if ! new_runs && new_ready; then KERNEL=$(new_kernel); fi # installed on an earlier visit
  read -r OLD_PORT _ <<< "$(sshd_says port)"
  if [ -z "$OLD_PORT" ]; then wrong "SSH не принимает свои настройки, после перезагрузки в него не войти. Сначала исправь их, строку с ошибкой покажет команда: sshd -t"; return 0; fi
  PORT=$OLD_PORT
  while [ -n "$part" ]; do
    before=$ITEMS DONE=yes
    "$part"
    if [ -z "$ITEMS" ]; then return 0; fi # "back", or its last words are on the screen
    if new_broken; then wrong "Новое ядро установлено не до конца, сервер может с ним не запуститься. Не перезагружай его. Открой пункт 3 и поставь галочку у ядра: скрипт поставит его заново или удалит."; return 0; fi
    if [ "$ITEMS" = "$before" ] && [ -n "$DONE" ]; then pause; fi
    restart_page
    if [ "$CHOICE" = 2 ]; then part=$OTHER; else part="" DONE=""; fi
  done
}

items_named() { # the two items by their names, for the journal
  local names=""
  if has ssh || has ipv6 || has firewall; then names=Безопасность; fi
  if has settings || has kernel; then names+="${names:+, }Оптимизация"; fi
  echo "$names"
}

pick() { # <item> ...: the ticked ones of this page get into ITEMS. Nothing was ticked: fails
  local i
  if [ "$CHOICE" = 0 ] || [ -z "$TICKS" ]; then DONE=""; return 1; fi
  for ((i = 1; i <= $#; i++)); do if [[ $TICKS == *$i* ]]; then ITEMS+="${!i} "; fi; done
}

security() {
  local BOXES=123 TICKS="" before=$ITEMS
  while true; do
    fresh
    box "Безопасность" "Закрывает сервер снаружи: всем открыты только порты 80 и 443. SSH переезжает на другой порт, войти можно только по ключу и только с адреса из вайт-листа. IPv6 выключается. Лимиты не дают завалить сервер подключениями с одного адреса."
    menu 1 "|Что применить||сейчас" "1|SSH и вход по ключу||$(ssh_now)" "2|Выключить IPv6||$(ipv6_now)" "3|Firewall (nftables) с лимитами||$(firewall_now)" "" "4|Применить" "0|Назад"
    if ! pick ssh ipv6 firewall; then return 0; fi
    if has firewall && grep -qsx 'ENABLED=yes' /etc/ufw/ufw.conf; then
      wrong "На сервере работает UFW. Два фаервола мешают друг другу: сначала выключи его командой ufw disable или сними эту галочку."
      ITEMS=$before; return 0
    fi
    if has ssh; then
      ask PORT "Порт SSH"
      until [[ $PORT =~ ^[1-9][0-9]{0,4}$ ]] && [ "$PORT" -le 65535 ]; do PORT=$OLD_PORT; ask PORT "Порт SSH"; done # not a port: asked again
    fi
    if has firewall && ! nft list table inet sysfilter > /dev/null 2>&1; then # while it is on, only item 7 changes the list: there it counts at once
      BOXES="" try edit_list
      if [ "$RC" != 0 ]; then ITEMS=$before; return 0; fi
    fi
    if BOXES="" change_page; then break; fi
    ITEMS=$before
  done
  BOXES="" try prepare_security
  if [ "$RC" != 0 ]; then ITEMS=$before; fi
}

prepare_security() { # needs the network, changes nothing that is in effect
  if has firewall; then
    need nft nftables
    say "Проверяю правила Firewall (nftables)."
    firewall_rules "$ADDRESSES" | quiet nft -c -f - || die "nftables на этом сервере не принимает правила. Подробности: $LOG"
  fi
  if has ipv6 && [ -n "$(echo /etc/netplan/*.yaml)" ]; then python3 -c 'import yaml' 2> /dev/null || { apt update && apt install python3-yaml; } || die "Не ставится пакет python3-yaml: $REASON."; fi
}

optimization() {
  local BOXES=12 TICKS="" failed="" before=$ITEMS
  while true; do
    fresh
    box "Оптимизация" "Готовит сервер к большому числу клиентов: на плохой связи скорость падает меньше, соединений помещается больше, забытые не копятся, работа делится между процессорами. Размеры считаются по памяти этого сервера. Подкачка выручает, когда память кончается.
Новое ядро само не откатывается. Если сервер с ним не запустится: в веб-консоли провайдера при запуске 5 секунд видно меню, выбери Advanced options и старое ядро. Не поможет: переустановка."
    menu 1 "|Что применить||сейчас" "1|$(wanted | wc -l) настройки и подкачка||$(settings_now)" "2|Новое ядро||$(kernel_now)" "" "3|Применить" "0|Назад"
    if ! pick settings kernel; then return 0; fi
    if BOXES="" change_page; then break; fi
    ITEMS=$before
  done
  if has settings; then try prepare_settings; if [ "$RC" != 0 ]; then ITEMS=${ITEMS/settings /} failed=yes; fi; fi
  if has kernel; then
    if new_runs; then
      ITEMS=${ITEMS/kernel /}
      if kernel_first; then good "Новое ядро уже работает."; else wrong "Новое ядро работает, но GRUB не принимает новое меню: $REASON."; failed=yes; fi
    elif [ -z "$KERNEL" ]; then
      try prepare_kernel
      if [ "$RC" = 0 ]; then KERNEL=$(new_kernel); else ITEMS=${ITEMS/kernel /} failed=yes; fi
    fi
  fi
  if [ -n "$failed" ] && [ -n "$ITEMS" ] && ! new_broken; then say "Остальное можно применить и без этого."; pause; DONE=""; fi
}

prepare_settings() {
  need ethtool ethtool
  if ! command -v irqbalance > /dev/null; then need irqbalance irqbalance; quiet systemctl disable --now irqbalance || true; fi # our own service starts it after the restart
  if [ "$(swap_now)" = нет ]; then say "Создаю подкачку."; fi
  try make_swap # without it the rest is still worth it, and the pages name what is missing
  if [ "$RC" = 0 ]; then say "Подкачка: $(swap_now)."; fi
}

restart_page() { # CHOICE = 2: the page OTHER shall join this restart
  local server number user=${SUDO_USER:-root} back="старый порт $OLD_PORT" add=() at=1 login offer=""
  has ssh || PORT=$OLD_PORT # it can have been typed on a page that was not finished
  if [ "$PORT" = "$OLD_PORT" ]; then back="тот же порт $OLD_PORT"; fi
  read -r _ _ server _ <<< "$SESSION"
  if [[ ${server:-:} == *:* ]]; then server="<адрес сервера>"; fi
  login="1. Подожди минуту и войди снова: ssh -p $PORT $user@$server"
  if [ "$PORT" != "$OLD_PORT" ]; then
    login="1. Подожди минуту и войди снова, порт теперь $PORT.
     Termius: поменяй порт в настройках этого сервера. Командой: ssh -p $PORT $user@$server"
  fi
  OTHER=""
  if ! has settings && ! has kernel && ! in_effect optimization; then OTHER=optimization at=2 add=("2|Добавить оптимизацию|$G$B") offer="Оптимизация ещё не сделана."
  elif ! has ssh && ! has ipv6 && ! has firewall && ! in_effect security; then OTHER=security at=2 add=("2|Добавить безопасность|$G$B") offer="Безопасность ещё не настроена."; fi
  fresh
  if has ssh; then
    number=$(ssh-keygen -lf "$(getent passwd "$user" | cut -d: -f6)/.ssh/authorized_keys" 2> /dev/null | wc -l) || true
    if [ "$number" = 0 ]; then row SSH "✘ порт $OLD_PORT → $PORT, ключей нет, не войдёшь"; else row SSH "● порт $OLD_PORT → $PORT, вход по ключу, ключей: $number"; fi
  fi
  if has ipv6; then row IPv6 "● будет выключен"; fi
  if has firewall; then row "Firewall (nftables)" "● будет включён, в вайт-листе: $(listed | wc -l)"; fi
  if has settings; then if [ -n "$(swapon --noheadings)" ]; then row Настройки "● $(wanted | wc -l) значения, подкачка уже работает"; else row Настройки "▲ $(wanted | wc -l) значения, но подкачки нет"; fi; fi
  if [ -n "$KERNEL" ]; then if new_first; then row Ядро "● $(uname -r) → $KERNEL"; else row Ядро "$(kernel_now)"; fi; fi
  no_restart
  if [ "$ITEMS" = "kernel " ]; then
    box "Готово к перезагрузке" "Новое ядро включит перезагрузка, она отключит клиентов примерно на минуту."
    echo "$C${B}Что дальше$N"
    wrap "  $login
  Подтверждать ничего не нужно."
  else
    box "Готово к перезагрузке" "Всё из списка включит одна перезагрузка. До неё сервер работает как раньше, она отключит клиентов примерно на минуту."
    echo "$C${B}Что дальше$N"
    wrap "  $login
  2. Набери node-setup и выбери «Оставить всё». Это подтвердит весь список сразу.$(if [ "$PORT" != "$OLD_PORT" ]; then printf '\n%s' "  Если у провайдера есть свой фаервол, он должен пропускать порт $PORT. Старый порт $OLD_PORT там не закрывай, пока не нажмёшь «Оставить всё»: через него вход, если всё вернётся."; fi)"
    echo
    echo "$Y${B}Если войти не получается$N"
    wrap "  Подожди 15 минут и войди через $back: всё вернётся само$(if [ -n "$KERNEL" ]; then echo ", кроме ядра"; fi).
  Не помогло? Нажми reset у провайдера, подожди 15 минут, войди через $back."
  fi
  echo
  [ -z "$offer" ] || wrap "$Y$offer$N Добавь её сейчас, и хватит этой же перезагрузки."
  menu $at "1|Перезагрузить сейчас|$G$B" "${add[@]}" "0|Отмена"
  if [ "$CHOICE" != 1 ]; then return 0; fi
  if [ "$ITEMS" != "kernel " ]; then # the kernel alone: there is nothing to put back
    RUN=$STATE/$(date +%Y-%m-%d_%H-%M-%S)
    protect
    say "Сохраняю старое состояние."
    try arm >> "$LOG" 2>&1
    if [ "$RC" != 0 ]; then
      systemctl disable --now "$UNDO.timer" >> "$LOG" 2>&1 || true
      trap 'exit 130' INT TERM HUP
      GUARD=""
      wrong "Не получилось сохранить старое состояние, поэтому настройки не изменены. Подробности: $LOG"
      pause
      return 0
    fi
    try write_all
    if [ "$RC" != 0 ]; then wrong "Ошибка при записи настроек. Подробности: $LOG"; go_back; fi
  fi
  note "= ✔ $(items_named): записано, перезагрузка"
  good "Перезагружаю. Войди снова через минуту."
  restart_server || die "Перезагрузка не началась: сервер не разрешил её, обычно потому, что ставит обновления. Подожди пару минут и набери reboot."
  exit 0
}

busy() { # does another installation run, or does somebody forbid the restart? If nobody can say it: yes
  local files said
  files=$(stat -c %i /var/lib/dpkg/lock* 2> /dev/null | paste -sd ' ') # it holds one of them from its beginning to its end
  if awk -v files=" $files " '{ sub(/.*:/, "", $6); if ($2 == "POSIX" && index(files, " " $6 " ")) held = 1 } END { exit !held }' /proc/locks; then return 0; fi
  # For root systemd before version 257 would not ask the others. Its own --check-inhibitors=yes also refuses as long as another user is logged in
  if said=$(systemd-inhibit --list --no-legend --no-pager 2>> "$LOG"); then awk '$NF == "block" && /shutdown/ { found = 1 } END { exit !found }' <<< "$said"
  else systemctl is-active -q systemd-logind; fi # without this service nobody can forbid it
}

restart_server() { if busy; then return 1; fi; systemctl reboot; }

no_restart() { # a line of the page about running containers that do not come back by themselves after a restart
  local names
  if ! command -v docker > /dev/null; then return 0; fi
  names=$({ docker ps -q | xargs -r docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' | awk '$2 !~ /^(always|unless-stopped)$/ { print substr($1, 2) }' | joined; } 2> /dev/null) || { row Контейнеры "▲ не видно, Docker не отвечает"; return 0; }
  [ -z "$names" ] || row Контейнеры "▲ сами не поднимутся: $names, у них нет правила перезапуска"
}

minutes_left() { # reckoned like systemd does it: the last OnBootSec= counts, from the start of the server
  awk -F '[= ]' '$1 == "OnBootSec" { limit = $2 } END { left = limit - $1; print (left > 0 ? int(left / 60) + 1 : 0) }' "$UNITS/$UNDO.timer" "${BEFORE_RESTART%/*}"/*.conf /proc/uptime
}

verdict() { if [ -z "$3" ]; then row "$1" "✔ $2"; note "✔ $1: $2"; else row "$1" "✘ $3"; note "✘ $1: $3"; GOOD=""; fi; } # <name> <text if all is well> <fault>

confirm_page() { # nothing else is offered until the changes are kept or taken back
  local GOOD=yes began="" text waits
  source "$STATE/last/run.conf"
  waits=$(starting)
  if [ -n "$waits" ]; then # what comes to its end now can still take the network down for a moment
    row Сервер "▲ ждёт $waits"
    GOOD="" text="Сервер ещё запускается, обычно это минута или две. Подожди и проверь ещё раз."
  else
    if [ "$BOOT" = "$(< "$BOOT_ID")" ]; then verdict Сервер "" "ещё не перезагрузился, новое не действует"; fi
    text=$(ssh_now); verdict SSH "${text#* }" "$(ssh_fault)"
    if has ipv6; then verdict IPv6 "выключен, IPv4 как раньше" "$(ipv6_fault)"; fi
    if has firewall; then verdict "Firewall (nftables)" "включён, в вайт-листе: $(listed | wc -l)" "$(firewall_fault)"; fi
    if has settings; then # these can lock nobody out, so they do not stand in the way
      text=$(settings_fault)
      if [ -z "$text" ]; then text=$(wanted | wc -l); verdict Настройки "$text из $text, подкачка работает" ""; else row Настройки "▲ не действует: $text"; note "▲ Настройки, не действует: $text"; fi
    fi
    if [ -n "$KERNEL" ]; then if new_runs; then verdict Ядро "$(uname -r), новое" ""; else row Ядро "▲ работает старое, $(uname -r)"; note "▲ Ядро: работает старое, $(uname -r)"; fi; fi
    if [ -n "$GOOD" ]; then text="Новое работает. «Оставить всё» подтвердит весь список сразу.$(if [[ ${ROWS[*]} == *▲* ]]; then echo " Строка с ▲ этому не мешает."; fi)"; else text="Строка с ✘ пока мешает оставить изменения. Подожди минуту и проверь ещё раз."; fi
  fi
  began=$(readlink "$STATE/last") began=${began##*/}
  fresh
  box "▲ НЕ ПОДТВЕРЖДЕНО: изменения от ${began:8:2}.${began:5:2}" "$text
Через $(minutes_left) мин. старое состояние вернётся само, с перезагрузкой."
  menu 1 "$(if [ -n "$GOOD" ]; then echo "1|Оставить всё|$G$B"; else echo "1|Проверить ещё раз"; fi)" "2|Вернуть как было: перезагрузка в старое состояние|$R" "3|Подробно: что действует"
  case $CHOICE in
    3) details "Что действует" "$(table)" after ;;
    1) if [ -n "$GOOD" ]; then try keep; pause; fi ;;
    2) go_back ;;
  esac
}

keep() { # only switches the undo off: broken off anywhere, it is either still armed or gone
  protect
  quiet systemctl stop "$UNDO.timer" # still enabled: if the undo has already begun, it keeps its next try
  if [ "$(systemctl is-active "$UNDO.service")" != inactive ]; then die "Время вышло: старое состояние уже возвращается."; fi
  quiet systemctl disable "$UNDO.timer" || die "Таймер не выключается. Подробности: $LOG"
  touch "$STATE/last/kept"
  sync
  note "= ✔ $(items_named): оставлено"
  good "${G}Готово.$N Новое состояние остаётся, таймер выключен."
}

# ---------- item 1: update the server ----------
# The work is done by a service without a terminal: no window that closes or stands still can reach it. Every restart goes through
# the same checks, and they compare with the state from before the first change, however often it is tried

update_runs() { systemctl is-active -q "$WORKER"; }
apt_says() { apt-get -s -o Debug::NoLocking=1 "$@" 2>> "$LOG"; } # what apt would do
patient() { # <command> ...: again as long as another installation is in the way, for five minutes. apt itself waits only for some of its locks
  local end=$((EPOCHSECONDS + ${WAIT:-300}))
  until "$@"; do if [ "$REASON" != "$LOCKED" ] || [ "$EPOCHSECONDS" -ge "$end" ]; then return 1; fi; sleep 10; done
}

need_restart() { local next; next=$(next_kernel); [ -e "$UPDATE" ] || [ -e /run/reboot-required ] || { [ -n "$next" ] && [ "$next" != "$(uname -r)" ]; }; }
update_date() { date -r "$1/before" '+%d.%m.%Y, %H:%M'; }
update_now() {
  if [ -e "$UPDATE" ]; then echo "✘ не закончено, пункт 1"
  elif need_restart; then echo "▲ нужна перезагрузка"
  elif [ ! -e "$UPDATED/before" ]; then echo "○ ещё не было"
  elif [ -s "$UPDATED/unseen" ]; then echo "▲ $(update_date "$UPDATED"), не всё"; else echo "● $(update_date "$UPDATED")"; fi
}

look() { # reads the lists and reckons what waits. Nothing else on the server changes
  local from
  from=$(stat -c %s "$LOG") COUNT_FAULT=""
  patient apt update || COUNT_FAULT=$REASON
  SILENT=$(tail -c +"$((from + 1))" "$LOG" | sed -nE 's#^(Err:[0-9]+|[WE]: Failed to fetch) +[a-z]+://([^/ ]+).*#\2#p; t; s#^Err:[0-9]+ mirror.*#зеркала системы#p; t; s#^Err:[0-9]+ .*#один из источников#p' | sort -u | paste -sd ' ')
  if [ -z "$COUNT_FAULT" ] || { [ -n "$SILENT" ] && [ "$COUNT_FAULT" != "$LOCKED" ]; }; then say "Списки прочитаны, считаю пакеты."; count; else NEWS="" STAGED=0 HELD="" BLOCKED="" NEW_KERNEL="" OLD=""; fi # what does not answer is named, the rest can be installed
}

offers() { # of what apt says: "group|package|old version|new version|" for everything that would come
  awk '$1 == "Inst" { old = ""; i = 3
    if ($3 ~ /^\[/) { old = substr($3, 2, length($3) - 2); i = 4 }
    group = substr($0, index($0, "(")) ~ /-security[, )]/ ? "1|Безопасность" : $2 ~ /^linux-/ ? "2|Ядро" : "3|Остальное"
    print group "|" $2 "|" old "|" substr($i, 2) "|" }' | sort | cut -d '|' -f 2-
}
missing() { local said; said=$(apt_says -o APT::Get::Remove=false install -f) || return 1; offers <<< "$said" | sed '/./s/^[^|]*/Не закончено/'; } # what "mend" would bring in. Fails if apt cannot say it
names() { awk '$1 == "Inst" && $3 ~ /^\[/ { print $2 }' | sort -u; } # of what apt says: installed, and there is something newer

count() { # NEWS: everything that can be installed without removing anything
  local said all more from held
  NEWS="" STAGED=0 HELD="" BLOCKED="" NEW_KERNEL="" OLD="" COUNT_FAULT="" from=$(stat -c %s "$LOG")
  if ! said=$(apt_says -o APT::Get::Remove=false upgrade --with-new-pkgs) ||
    ! more=$(apt_says -o APT::Get::Remove=false -o APT::Get::Always-Include-Phased-Updates=true upgrade --with-new-pkgs | names) ||
    ! all=$(apt_says --ignore-hold -o APT::Get::Always-Include-Phased-Updates=true full-upgrade | names); then COUNT_FAULT=$(why "$from"); return 0; fi
  NEWS=$(offers <<< "$said")
  NEW_KERNEL=$(sed -nE 's/^[^|]*\|linux-image-(unsigned-)?([0-9][^|]*)\|.*/\2/p' <<< "$NEWS") # there can be several, one a line
  held=$(apt-mark showhold | sort -u) all=$(comm -23 <(echo "$all") <(echo "$more")) # left out, although there is something newer
  HELD=$(comm -12 <(echo "$all") <(echo "$held") | paste -sd ' ') BLOCKED=$(comm -23 <(echo "$all") <(echo "$held") | paste -sd ' ')
  STAGED=$(comm -23 <(echo "$more") <(names <<< "$said") | grep -c . || true)
  old_kernels
}

old_kernels() { # OLD: packages of kernels that apt itself no longer needs. Not the running or the next one, two stay, and nothing else goes with them
  local version images=(/boot/vmlinuz-*)
  OLD=$(apt_says autoremove | awk '$1 == "Remv" && $2 ~ /^linux-.*[0-9]\.[0-9]/ { print $2 }' | sort -u) || OLD=""
  for version in "$(uname -r)" "$(next_kernel)"; do
    version=$(grep -oE '^[0-9.]+(-[0-9]+)?' <<< "$version") || version=linux # not certain: none of them
    OLD=$(grep -vE -- "${version//./\\.}([^0-9]|$)" <<< "$OLD") || OLD=""
  done
  OLD_NUMBERS=$(sed -nE 's/^linux-image-(unsigned-)?([0-9][0-9.]*(-[0-9]+)?).*/\2/p' <<< "$OLD" | sort -uV | paste -sd ' ')
  # shellcheck disable=SC2086 # every package is a word of its own
  if [ -z "$OLD_NUMBERS" ] || [ $((${#images[@]} - $(wc -w <<< "$OLD_NUMBERS"))) -lt 2 ] ||
    [ "$(apt_says purge $OLD | awk '$1 ~ /^(Purg|Remv)$/ { print $2 }' | sort -u)" != "$OLD" ]; then OLD="" OLD_NUMBERS=""; fi
}

unseen() { # why "nothing to install" would not mean "up to date", one line each
  [ -z "$SILENT" ] || echo "Не отвечает|$SILENT, его обновлений не видно"
  if ! apt-cache policy 2> /dev/null | grep -qE '[ ,]o=(Ubuntu|Debian),a=[^,]*-security'; then echo "Нет источника|исправлений безопасности"; fi
  [ -z "$HELD" ] || echo "Закреплено|$HELD"
  [ -z "$BLOCKED" ] || echo "Не ставится|$BLOCKED, мешают другие пакеты"
}

refusal() { # why the update does not begin, or nothing. The page asks, and the service again before its first change
  local other free fault
  other=$(apt-cache policy | awk -v name="$CODENAME" '/[ ,]o=(Ubuntu|Debian),/ { sub(/.*,n=/, ""); sub(/,.*/, ""); if ($0 != name && index($0, name "-") != 1) print /^[a-z\/-]+$/ ? $0 : "неизвестная" }' | sort -u | paste -sd ' ') || COUNT_FAULT=${COUNT_FAULT:-"список источников не читается"}
  free=$(free_on /)
  if [ -n "$(starting)" ]; then echo "Сервер ещё запускается. Подожди минуту."
  elif [ -n "$COUNT_FAULT" ] && [ -z "$(unfinished)" ]; then echo "apt не может посчитать обновления: $COUNT_FAULT."
  elif [ -n "$other" ]; then echo "В источниках другая версия системы: $other, а здесь $CODENAME. Скрипт её не меняет."
  elif [ "$free" -lt 2048 ]; then echo "Мало места: свободно $((free / 1024)),$((free % 1024 * 10 / 1024)) ГБ, нужно 2."
  elif [ -e "$UPDATE" ]; then return 0 # begun already: a sign that is wrong now can be what the second try repairs
  elif new_broken; then echo "Новое ядро установлено не до конца. Сначала пункт 3."
  else fault=$(restart_fault); [ -z "$fault" ] || echo "Уже сейчас $fault. Этот сервер обновляй вручную."; fi
}

ssh_starts() { systemctl is-enabled ssh.service ssh.socket 2> /dev/null | paste -sd ' ' || true; } # what brings SSH up at the start of the server
ssh_listens() { ss -Hltn | awk -v ports=" $(sshd_says port) " '{ port = $4; sub(/.*:/, "", port); if (index(ports, " " port " ")) print $4 }' | sort -u | paste -sd ' '; }
default_route() { ip -4 route show default | sed -E 's/ dev [^ ]+//; s/ +$//' | sort | paste -sd ' '; } # a new kernel may name the card differently

restart_fault() { # why this server should not be restarted now, or nothing. After "remember" it is compared with the state from before. What cannot be read is a fault too
  local kernel port listens starts route
  kernel=$(next_kernel) port=$(sshd_says port) listens=$(ssh_listens) starts=$(ssh_starts) route=$(default_route)
  if [ -n "${WAS_BOOT:-}" ] && [ -n "$(unfinished)" ]; then echo "не закончена установка пакетов"
  elif [ -z "$kernel" ] || [ ! -s "/boot/vmlinuz-$kernel" ]; then echo "не видно, какое ядро запустится после перезагрузки"
  elif ! initrd_ok "$kernel"; then echo "у ядра $kernel не читается стартовый файл"
  elif ! driver_ok "$kernel"; then echo "в ядре $kernel нет драйвера сетевой карты"
  elif [ -z "$port" ]; then echo "SSH не принимает свои настройки"
  elif [ "$port" != "${WAS_PORT:-$port}" ]; then echo "порт SSH был $WAS_PORT, а теперь $port"
  elif [ -z "$listens" ]; then echo "SSH не отвечает на порту $port"
  elif [ "$listens" != "${WAS_LISTENS:-$listens}" ]; then echo "SSH слушает не те адреса, что до обновления"
  elif [[ " $starts " != *" enabled "* ]]; then echo "SSH не включён при старте сервера"
  elif [ "$starts" != "${WAS_STARTS:-$starts}" ]; then echo "SSH включается при старте не так, как до обновления"
  elif [ -z "$route" ]; then echo "нет маршрута в интернет"
  elif [ "$route" != "${WAS_ROUTE:-$route}" ]; then echo "маршрут в интернет не тот, что до обновления"
  elif [[ ${WAS_FIREWALL:-} == "●"* ]] && { [ -n "$(firewall_fault)" ] || ! quiet nft -c -f "$RULES"; }; then echo "Firewall (nftables) не работает, а до обновления работал"; fi
}

installed() { dpkg-query -W -f '${db:Status-Status} ${Package} ${Version}\n' 2>> "$LOG" | awk '$1 !~ /^(not-installed|config-files)$/ { print $2, $3 }' | sort -u; } # names as apt writes them, without ":amd64"
containers() { if command -v docker > /dev/null; then docker ps --format '{{.Names}}' 2> /dev/null | sort || echo "?"; fi; } # "?": it does not answer

remember() { # the state from before the first change. It is written once, so a second try still finds what the first one has broken. Without it nothing begins
  local new=$UPDATE.new
  if [ -e "$UPDATE" ]; then return 0; fi
  WAS_BOOT=$(< "$BOOT_ID") WAS_KERNEL=$(uname -r) WAS_PORT=$(sshd_says port) WAS_LISTENS=$(ssh_listens) WAS_STARTS=$(ssh_starts) WAS_ROUTE=$(default_route)
  WAS_SSH=$(ssh_now) WAS_IPV6=$(ipv6_now) WAS_FIREWALL=$(firewall_now) WAS_SETTINGS=$(settings_now) WAS_CONTAINERS=$(containers)
  { mkdir -p "$new" && chmod 700 "$new" && was > "$new/before" && installed > "$new/packages" && sync && mv -T "$new" "$UPDATE" && sync; } || stop "Состояние до обновления не записывается, ничего не изменено."
}
was() { local name; for name in "${!WAS_@}"; do printf '%s=%q\n' "$name" "${!name}" || return 1; done; }

step() { # the page that watches reads them. In the log it looks like the line of a program, so "progress" does not show once more what was said before it
  echo "\$ $1" 2> /dev/null >> "$LOG" || true
  echo "$(date +%H:%M)  $1" >> "$WORK/steps"
  note "Обновление: $1"
}
did() { echo "$1" >> "$UPDATE/done"; }
stop() { # <reason>: the end of the work, and no restart
  if [ -e "$UPDATE" ]; then echo "$1" > "$UPDATE/fault"; else echo "$1" > "$WORK/result"; fi
  note "✘ $1"
  exit 1
}
another() { step "Сервер занят другой установкой, попробую ещё раз через 30 секунд"; sleep "${PATIENCE:-30}"; }
all_ready() { local left; left=$(unfinished | head -n 1); [ -z "$left" ] || stop "Не настраивается пакет $left."; }

update_work() { # the service, see start_update
  exec 9> /run/node-setup.lock
  flock -w 10 9 || exit 1
  trap : TERM # somebody restarts the server: systemd waits for the end of the work, but what goes down meanwhile can still break it
  BEGAN=$(wc -l < "$JOURNAL")
  if [ -e "$UPDATE" ]; then rm -f -- "${UPDATE:?}/fault" "${UPDATE:?}/restart"; fi
  try update_steps
  if [ "$RC" != 0 ] && [ ! -e "$UPDATE/fault" ] && [ ! -e "$WORK/result" ]; then (stop "Неожиданная ошибка. Подробности: $LOG") || true; fi
  outcome "Обновить сервер"
  exit 0
}

changed() { stop "Список пакетов изменился, работа остановлена. Посмотри его ещё раз."; }
agreed() { # <lines like NEWS>: goes on only if each package was on the page, in this very version. Fewer of them are no reason to stop
  [ -z "$(comm -13 <(echo "$SHOWN") <(pairs <<< "$1"))" ] || changed
}
pairs() { cut -d '|' -f 2,4 | sort -u; } # package and new version

repair() { # "mend" for the update. "--configure" brings in nothing new. What is still unfinished after it lacks another package, and that one has to be on the page too
  local from more
  remember
  packager dpkg --force-confold --configure -a || [ "$REASON" != "$LOCKED" ] || return 1
  if [ -z "$(unfinished)" ]; then return 0; fi
  from=$(stat -c %s "$LOG")
  more=$(missing) || { REASON=$(why "$from"); return 1; }
  agreed "$more"
  packager "${APT[@]}" -o DPkg::Lock::Timeout=0 -o APT::Get::Remove=false install -f
}

put_in() { # one try, without waiting for a lock: in that time the list could become another one. "patient" comes again, and then everything is compared again
  mend || return 1
  count
  [ -z "$COUNT_FAULT" ] || stop "apt не может посчитать обновления: $COUNT_FAULT."
  agreed "$NEWS"
  apt upgrade --with-new-pkgs -o DPkg::Lock::Timeout=0
}

update_steps() {
  local n name old new fault kernel
  if [ -e "$UPDATE" ]; then source "$UPDATE/before"; fi
  source "$WORK/shown"
  STRICT=yes
  step "Считаю пакеты" # from the lists that the page has read. Whoever answers only now was not on it
  count
  fault=$(refusal)
  [ -z "$fault" ] || stop "$fault"
  if [ -n "$(unfinished)" ]; then
    remember
    step "Заканчиваю прошлую установку, пакетов: $(unfinished | wc -l)"
    patient mend || true
    all_ready
    did "закончена прошлая установка"
    count
    [ -z "$COUNT_FAULT" ] || stop "apt не может посчитать обновления: $COUNT_FAULT."
  fi
  [ -z "$SHOWN_FAULT" ] || changed # the page had no list of the upgrade: only the repair was agreed
  agreed "$NEWS"
  n=$(grep -c . <<< "$NEWS" || true)
  if [ "$n" != 0 ]; then
    step "Скачиваю пакеты: $n"
    patient apt upgrade --with-new-pkgs --download-only || stop "Не скачалось$(if [ ! -e "$UPDATE" ]; then echo ", ничего не изменено"; fi): $REASON."
  fi
  remember
  unseen > "$UPDATE/unseen"
  sed -n 's/^Безопасность|\([^|]*\).*/\1/p' <<< "$NEWS" >> "$UPDATE/security"
  sync # the page after the update needs both, also if the power goes in between
  if [ -n "$OLD" ] && [ "$OLD" = "$SHOWN_OLD" ]; then # only what the page has named
    step "Удаляю старые ядра: $OLD_NUMBERS"
    # shellcheck disable=SC2086 # every package is a word of its own
    apt purge $OLD || stop "Старые ядра не удаляются: $REASON."
    did "удалено старых ядер: $(wc -w <<< "$OLD_NUMBERS")"
  fi
  if [ "$n" != 0 ]; then
    if [ -n "$NEW_KERNEL" ] && [ "$(free_on /boot)" -lt 200 ]; then stop "В /boot свободно меньше 200 МБ, новое ядро не поместится."; fi
    step "Ставлю пакеты, это самое долгое"
    while IFS='|' read -r _ name old new _; do note "Пакет $name:${old:+ $old →} $new"; done <<< "$NEWS"
    patient put_in || patient put_in || { all_ready; stop "Пакеты не установились: $REASON."; }
    all_ready
    did "пакеты установлены" # without a number: "put_in" has counted again, and there can be fewer
  fi
  for _ in {1..20}; do # another installation can bring a kernel between two tries
    if busy; then another; continue; fi # before the first change in /boot: it may be writing there too
    step "Проверяю ядро, SSH, сеть и firewall перед перезагрузкой"
    read -r kernel _ <<< "$(grub_entry)"
    if [ -n "$kernel" ] && ! initrd_ok "$kernel"; then build_start_file "$kernel"; fi
    write_boot_menu
    quiet update-grub || stop "GRUB не принимает новое меню: $REASON."
    for _ in {1..12}; do fault=$(restart_fault); if [[ $fault != *SSH* && $fault != *маршрут* ]]; then break; fi; sleep "${PATIENCE:-5}"; done # packages restart both
    if [ -n "$fault" ] && busy; then another; continue; fi # half of its packages are no result
    [ -z "$fault" ] || stop "Перезагружать нельзя: $fault."
    kernel=$(next_kernel)
    if [[ $kernel == *xanmod* ]]; then echo "$kernel" > "$KERNEL_OK"; fi
    printf '%s=%q\n' NEXT_BOOT "$(< "$BOOT_ID")" NEXT_KERNEL "$kernel" > "$UPDATE/restart"
    step "Перезагружаю сервер"
    touch "$WORK/restarts"
    sync
    if restart_server; then note "✔ проверено, перезагрузка"; exit 0; fi
    rm -f -- "${WORK:?}/restarts" "${UPDATE:?}/restart" # what was checked does not hold any longer, whoever restarts the server now
    sync
    another
  done
  stop "Скрипт не смог перезагрузить сервер: он всё время занят, обычно другой установкой. Подожди и продолжи."
}

not_begun() { wrong "Обновление не началось$(if [ ! -e "$UPDATE" ]; then echo ", ничего не изменено"; fi)."; }

start_update() { # gives the work to systemd and watches it. The lock of the menu goes to the service
  rm -rf -- "${WORK:?}"
  mkdir -p "$WORK"
  chmod 700 "$WORK"
  printf '%s=%q\n' SHOWN "$(pairs <<< "$LIST")" SHOWN_OLD "$OLD" SHOWN_FAULT "$COUNT_FAULT" SILENT "$SILENT" > "$WORK/shown" # what the page has shown
  exec 9>&-
  if quiet systemd-run --quiet --collect --unit="$WORKER" -p Type=exec -p KillMode=process -p TimeoutStopSec=900 "$PROGRAM" update work; then watch_update
  else lock; not_begun; pause; fi
}

watch_update() { # also for everybody who logs in meanwhile
  local shown=0 line key TOLD="" TOLD_AT=$EPOCHSECONDS
  fresh
  show "  $C•$N Обновление идёт. Termius можно закрыть: оно закончится само$(if grep -qsx "SHOWN_FAULT=''" "$WORK/shown"; then echo ", и сервер перезагрузится"; fi)."
  show "  $C•$N Войди снова через 5-15 минут и набери node-setup: там будет результат."
  while true; do
    key=$(update_runs && echo yes) || true # first the state, then the last lines
    while IFS= read -r line; do shown=$((shown + 1)) TOLD="" TOLD_AT=$EPOCHSECONDS; show "  $C•$N $line"; done < <(tail -n +"$((shown + 1))" "$WORK/steps" 2> /dev/null)
    if [ -z "$key" ]; then break; fi
    [ -z "$FACE" ] || progress "$(stat -c %Y "$WORK/steps" 2> /dev/null || echo "$EPOCHSECONDS")"
    if IFS= read -rsN 1 -t 1 key && [ "$key" = $'\n' ]; then
      menu 1 "1|Смотреть дальше" "2|Отчёт на экран" "0|Выход"
      case $CHOICE in 0) exit 0 ;; 2) report_page ;; esac
    fi
  done
  if [ -e "$WORK/restarts" ]; then good "Сервер перезагружается. Войди снова через минуту."; exit 0; fi
  lock
  if [ -e "$WORK/result" ]; then show "  $R✘$N $(< "$WORK/result")"; pause; elif [ ! -e "$UPDATE" ]; then not_begun; pause; fi
}

update_left() { # an update that nobody has seen the end of: at the start of the menu, and when item 1 is opened
  local NEXT_BOOT NEXT_KERNEL fault text title
  while [ -e "$UPDATE" ]; do
    NEXT_BOOT=""
    source "$UPDATE/before"
    title="✘ Обновление не закончено" fault=$(cat "$UPDATE/fault" 2> /dev/null) || fault=""
    if [ -z "$fault" ] && [ -e "$UPDATE/restart" ]; then source "$UPDATE/restart"; fi
    if [ -n "$NEXT_BOOT" ] && [ "$NEXT_BOOT" != "$(< "$BOOT_ID")" ]; then
      if [ "$(uname -r)" = "$NEXT_KERNEL" ]; then updated_page; return 0; fi
      fault="Работает старое ядро $(uname -r), а не $NEXT_KERNEL. Не перезагружай сервер: сам он снова выберет новое. Сначала исправь выбор ядра в GRUB или верни снимок (snapshot) у провайдера."
    fi
    if [ -z "$fault" ]; then title="✘ Обновление прервано" fault="Работа оборвалась посередине, например при сбросе сервера."; fi
    text=$fault
    if [ -s "$UPDATE/done" ]; then text+=" Уже сделано: $(awk '!seen[$0]++' "$UPDATE/done" | joined)."; fi
    if [[ $fault != "Работает"* ]]; then text+=$'\n'"Сервер работает. Не перезагружай его, пока это не исправлено."; fi
    note "$title: $text"
    fresh
    box "$title" "$text"
    menu 1 "1|Продолжить обновление|$G$B" "2|Отчёт на экран" "0|В меню"
    case $CHOICE in
      1) plan_page ;;
      2) report_page ;;
      *) return 0 ;;
    esac
  done
}

told() { row "$1" "$2"; note "$1: $2"; } # a line of a page that the journal gets too
as_before() { # <name> <before> <now>: one line of the page after the update
  if [ "$2" = "$3" ]; then told "$1" "✔ как раньше: ${3#* }"; else told "$1" "▲ было: ${2#* }, стало: ${3#* }"; fi
}

updated_page() { # once, after the first login. The update is finished when somebody has seen it
  local waits list n safe missing text rows
  while waits=$(starting); [ -n "$waits" ]; do
    row Сервер "▲ ждёт $waits"
    fresh
    box "Сервер обновлён, но ещё запускается" "Обычно это минута или две."
    menu 1 "1|Проверить ещё раз" "0|Выход"
    if [ "$CHOICE" = 0 ]; then exit 0; fi
  done
  say "Смотрю, что изменилось."
  if list=$(installed); then
    list=$(awk 'NR == FNR { was[$1] = $2; next } was[$1] != $2 { print "Пакеты|" $1 "|" was[$1] "|" $2 "|" }' "$UPDATE/packages" - <<< "$list")
    n=$(grep -c . <<< "$list" || true) safe=$(cut -d '|' -f 2 <<< "$list" | sort -u | comm -12 - <(sort -u "$UPDATE/security") | grep -c . || true)
    told Пакеты "✔ обновлено $n, из них безопасность: $safe"
  else list="" n="неизвестно сколько"; told Пакеты "▲ не видно, dpkg не отвечает"; fi
  count
  if [ -n "$COUNT_FAULT" ]; then grep -qs '^apt ' "$UPDATE/unseen" || echo "apt не может посчитать обновления:|$COUNT_FAULT" >> "$UPDATE/unseen"; else sed -i '/^apt /d' "$UPDATE/unseen"; fi
  text=$(sed 's/|/ /; s/, .*//' "$UPDATE/unseen" | paste -sd ';' | sed 's/;/; /g')
  if [ -n "$text" ]; then row "Ждёт обновления" "▲ видно не всё: ${text,,}"; note "Ждёт обновления: ▲ видно не всё"; elif [ -n "$NEWS" ]; then told "Ждёт обновления" "▲ пакетов: $(wc -l <<< "$NEWS")"
  else told "Ждёт обновления" "✔ ничего$(if [ "$STAGED" != 0 ]; then echo ", ещё $STAGED Ubuntu раздаст позже"; fi)"; fi
  if [ "$WAS_KERNEL" = "$(uname -r)" ]; then told Ядро "✔ как раньше: $WAS_KERNEL"; else told Ядро "✔ работает $(uname -r), было $WAS_KERNEL"; fi
  as_before SSH "$WAS_SSH" "$(ssh_now)"
  as_before IPv6 "$WAS_IPV6" "$(ipv6_now)"
  as_before "Firewall (nftables)" "$WAS_FIREWALL" "$(firewall_now)"
  as_before Настройки "$WAS_SETTINGS" "$(settings_now)"
  if [ "$WAS_CONTAINERS" = "?" ]; then told Контейнеры "▲ сравнить не с чем: до обновления Docker не отвечал"
  elif [ -n "$WAS_CONTAINERS" ]; then
    missing=$(comm -23 <(echo "$WAS_CONTAINERS") <(containers) | paste -sd ' ')
    if [ -z "$missing" ]; then told Контейнеры "✔ снова работают все $(wc -w <<< "$WAS_CONTAINERS")"; else row Контейнеры "▲ не поднялись: $missing"; note "Контейнеры: ▲ не поднялось $(wc -w <<< "$missing")"; fi
  fi
  rows=("${ROWS[@]}")
  while true; do
    ROWS=("${rows[@]}")
    fresh
    box "✔ Сервер обновлён" "Обновление от $(update_date "$UPDATE"). Сервер перезагрузился в $(date -d "@$((EPOCHSECONDS - $(cut -d . -f 1 /proc/uptime)))" +%H:%M)."
    menu 1 "1|Готово|$G$B" ${list:+"2|Показать все пакеты"}
    if [ "$CHOICE" != 2 ]; then break; fi
    details "Обновлённые пакеты" "$list"
  done
  note "= ✔ Обновить сервер: обновлено $n, сервер перезагрузился"
  rm -rf -- "${UPDATED:?}"
  mv "$UPDATE" "$UPDATED"
  sync
}

package_list() { # LIST for the page: each group, and below it a line for each package. What does not fit into the frame goes on below the name
  awk -F '|' -v wide="$((${FACE:-999} < 80 ? FACE - 4 : 76))" '!NF || seen[$2, $4]++ { next } $1 != group { print group = $1 } !$4 { print "  " $2; next }
    { text = ($3 ? $3 : "нет") " → " $4; print "  " $2 (length($2 text) > wide - 4 ? "\n    " : "  ") text }' <<< "$LIST"
}

update_page() {
  DONE=""
  if [ ! -e "$UPDATE" ]; then
    unset "${!WAS_@}" # of an update that is finished
    plan_page
  fi
  update_left
}

plan_page() { # what would be installed, and the only way to install it, also when an update goes on
  local n half more="" lacks refused="" first="" name text
  fresh
  say "Смотрю, что можно обновить."
  look
  n=$(grep -c . <<< "$NEWS" || true) half=$(unfinished | sort)
  if [ -n "$half" ]; then
    more=$(missing) || more=""
    lacks=$(comm -13 <(echo "$half") <(cut -d '|' -f 2 <<< "$more" | sort) | grep -c . || true)
    row "Не закончено" "▲ пакетов: $(wc -l <<< "$half"), прошлая установка оборвалась, начнёт с них$(if [ "$lacks" != 0 ]; then echo ", не хватает ещё: $lacks"; fi)"
  fi
  LIST=$(comm -23 <(echo "$half") <(cut -d '|' -f 2 <<< "$more" | sort) | sed 's/..*/Не закончено|&|||/'; echo "$more"; echo "$NEWS")
  if [ "$n" != 0 ]; then row "Ждёт обновления" "▲ пакетов: $n, из них безопасность: $(grep -c ^Без <<< "$NEWS" || true)"
  elif [ -n "$COUNT_FAULT" ]; then row "Ждёт обновления" "▲ пока не видно"
  elif need_restart; then row "Ждёт обновления" "▲ всё установлено, нужна перезагрузка"
  elif [ -n "$(unseen)" ]; then row "Ждёт обновления" "▲ из того, что видно, ставить нечего"
  else row "Ждёт обновления" "● всё свежее"; fi
  # what will start: the highest number, with our order the highest of XanMod. Another kernel that waits is only one more package
  name=$(printf '%s\n' /boot/vmlinuz-* "$NEW_KERNEL" | sed 's/.*vmlinuz-//' | sort -V | awk -v order="$(ls "$BOOT_ORDER" 2> /dev/null)" '{ last = $0 } /xanmod/ { ours = $0 } END { print (order && ours ? ours : last) }')
  if [ -n "$name" ] && grep -qxF -- "$name" <<< "$NEW_KERNEL"; then row Ядро "▲ $(uname -r) → $name"; fi
  if [ -n "$OLD" ]; then row "Старые ядра" "○ удалит $OLD_NUMBERS"; fi
  if grep -qE '\|(docker-ce|docker\.io|containerd\.io|containerd|runc)\|' <<< "$NEWS"; then row Docker "▲ обновится, контейнеры на это время остановятся"; fi
  no_restart
  while IFS='|' read -r name text; do if [ -n "$name" ]; then row "$name" "▲ $text"; fi; done <<< "$(unseen)"
  if [ "$STAGED" != 0 ]; then row Отложено "○ $STAGED, Ubuntu раздаёт их постепенно"; fi
  if [ -n "$half" ] && [ -n "$COUNT_FAULT" ]; then first="1|Закончить прошлую установку|$G$B"
  elif [ "$n$half" != 0 ]; then first="1|Обновить и перезагрузить|$G$B"
  elif need_restart; then first="1|Перезагрузить|$G$B"; fi
  if [ -n "$first$COUNT_FAULT" ]; then refused=$(refusal); fi
  echo
  box "Обновить сервер" "$(package_list)"
  if [ -n "$refused" ]; then first=""; wrong "$refused"; echo; fi
  if [ -n "$first" ] && [[ $first != *"|Перезагрузить|"* ]]; then echo "$Y$(wrap "Обновление не отменить. Если есть клиенты, сначала снимок (snapshot).")$N"; echo; fi
  drop 0.1 # an Enter from before this page must not start it
  if [ -n "$first" ]; then menu 1 "$first" "0|Назад"; else menu 0 "0|Назад"; fi
  if [ "$CHOICE" = 1 ]; then start_update; fi
}

# ---------- items 7 and 8: the firewall ----------

list_fault() { # <file>: what is wrong with it, or nothing
  local address name n=0 byte='(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])' client=${SESSION%% *}
  byte="^$byte(\.$byte){3}\$"
  while read -r address name || [ -n "$address" ]; do
    n=$((n + 1))
    if [ -z "$address" ] || [[ $address == \#* ]]; then continue; fi
    if ! [[ $address =~ $byte ]] || [[ $name =~ $byte ]]; then echo "строка $n: сначала адрес IPv4, потом название, а там «$address${name:+ $name}»"; return; fi
  done < "$1"
  if [ -z "$(listed "$1")" ]; then echo "в вайт-листе нет ни одного адреса"
  elif [[ $client == *.* ]] && ! listed "$1" | grep -qxF "$client"; then echo "нет твоего адреса $client, ты бы потерял доступ"; fi
}

edit_list() { # in the editor. The old list stays until the new one is right. Fails if nothing was changed
  local draft=$ADDRESSES.new fault client=${SESSION%% *} own
  [ -n "${EDITOR:-}" ] || need nano nano
  mkdir -p "${ADDRESSES%/*}"
  if [ -e "$ADDRESSES" ]; then cp "$ADDRESSES" "$draft"; else
    printf '%s\n' "# Вайт-лист. В строке сначала адрес IPv4, потом название: любое, можно с пробелами." \
      "# С этих адресов открыты все порты, без ограничений. Впиши панель, все свои серверы и себя." \
      "# Список одинаковый на всех серверах. Строка с # в начале не действует. Например:" "# 192.0.2.10 Панель, Германия" > "$draft"
  fi
  chmod 600 "$draft"
  [ -z "$(tail -c 1 "$draft")" ] || echo >> "$draft"
  if [[ $client == *.* ]] && ! listed "$draft" | grep -qxF "$client"; then echo "$client Вход по SSH $(date +%d.%m.%Y)" >> "$draft"; fi
  own=$(ip -4 route get 1.1.1.1 2> /dev/null | sed -nE 's/.* src ([0-9.]+).*/\1/p') || true # what the kernel would take as the sender. Nothing is sent
  if [ -z "$own" ]; then grep -q "^# Собственный" "$draft" || echo "# Собственный адрес не найден." >> "$draft"
  elif [[ $own =~ $PRIVATE ]]; then
    grep -q "^# Сервер стоит за NAT" "$draft" || echo "# Сервер стоит за NAT. Его внешний адрес может быть общим с чужими серверами, тогда вписывать его нельзя: они все получили бы доступ. Впиши его, только если провайдер выделил его тебе одному." >> "$draft"
  elif ! listed "$draft" | grep -qxF "$own"; then echo "$own Сервер $(hostname -s), собственный адрес" >> "$draft"; fi
  while true; do
    ${EDITOR:-nano} "$draft"
    sed -i 's/\r$//' "$draft"
    fault=$(list_fault "$draft")
    if [ -z "$fault" ] && nft list table inet sysfilter > /dev/null 2>&1; then # it is on: the new list counts at once
      firewall_rules "$draft" > "$RULES.new"
      chmod 600 "$RULES.new"
      if quiet nft -f "$RULES.new"; then mv "$RULES.new" "$RULES"; else rm -f "$RULES.new"; fault="nftables его не принимает"; fi
    fi
    [ -n "$fault" ] || break
    note "✘ Вайт-лист не принят" # what is wrong with it can hold a name or an address
    show "  $R✘$N Вайт-лист не принят: $fault. Пока действует старый."
    menu 1 "1|Исправить" "0|Оставить старый список"
    if [ "$CHOICE" != 1 ]; then rm -f "$draft"; return 1; fi
  done
  mv "$draft" "$ADDRESSES"
}

list_page() {
  local address name n=0
  fresh
  while read -r address name; do n=$((n + 1)); row "$address" "${name:-без названия}" ""; done < <(awk 'NF && $1 !~ /^#/' "$ADDRESSES" 2> /dev/null)
  [ "$n" != 0 ] || row "" "○ пока пусто"
  box "Вайт-лист" "Это твои адреса: панель, все свои серверы и ты сам. Firewall (nftables) пускает их на любой порт, и лимиты их не касаются. Всем остальным открыты только 80 и 443. На всех серверах список одинаковый. Адрес, с которого ты вошёл, и адрес этого сервера скрипт вписывает сам."
  menu 1 "1|Открыть в редакторе" "0|Назад"
  if [ "$CHOICE" != 1 ]; then DONE=""; return 0; fi
  try edit_list
  if [ "$RC" != 0 ]; then return 0; fi
  if [ -z "$(firewall_fault)" ]; then good "Новый вайт-лист действует, адресов: $(listed | wc -l)."; else good "Вайт-лист сохранён. Firewall (nftables) выключен, он возьмёт его при включении."; fi
}

right() { printf '%*s%s' "$(($2 - ${#1}))" "" "$1"; } # <text> <columns>: printf alone would count bytes, not letters

spaced() { sed -E ':a; s/([0-9])([0-9]{3})($| )/\1 \2\3/; ta' <<< "$1"; } # 1 234 567
amount() { # <packets> <bytes>: 1 234 567 and 1,3 МБ, as two columns
  right "$(spaced "$1")" 11
  right "$(numfmt --to=iec --suffix=B "$2" | sed -E 's/[KMGT]?B$/ &/; s/\./,/; s/K/К/; s/M/М/; s/G/Г/; s/T/Т/; s/B/Б/')" 10
}

counters_page() { # what our own rules have counted
  local key name packets bytes total=0 volume=0 began edited share bar colour small=""
  if [ -n "$(firewall_fault)" ]; then say "Firewall (nftables) выключен, считать нечего. Включить: пункт 2."; return 0; fi
  declare -A dropped sizes
  while read -r key packets bytes; do
    dropped[$key]=$packets sizes[$key]=$bytes total=$((total + packets)) volume=$((volume + bytes))
  done < <(nft list counters table inet sysfilter | awk '$1 == "counter" { name = $2 } $1 == "packets" { print name, $2, $4 }')
  # they begin at 0 when the rules are loaded: with the service, or with a new white list
  began=$(awk -v now="$EPOCHSECONDS" -v began="$(systemctl show -P ActiveEnterTimestampMonotonic nftables)" '{ printf "%d", now - $1 + began / 1000000 }' /proc/uptime)
  edited=$(stat -c %Y "$RULES")
  if [ "$edited" -gt "$began" ]; then began=$edited; fi
  fresh
  if [ "${FACE:-80}" -lt 60 ]; then small=yes; row "" "пакетов, доля" "$D"; else row "" "$(right пакетов 11)$(right объём 10)$(right доля 6)" "$D"; fi # a phone has no room for three columns
  row Всего "$(if [ -n "$small" ]; then spaced "$total"; else amount "$total" "$volume"; fi)" "$B"
  while IFS='|' read -r key name; do
    if [ -z "$key" ]; then row "" ""; row "|$name" ""; continue; fi
    packets=${dropped[$key]:-0} bytes=${sizes[$key]:-0} share=0
    case $key in tcp_rate | tcp_open | udp_rate) colour=$Y ;; *) colour=$G ;; esac
    if [ "$packets" = 0 ]; then colour=$D; else share=$(((packets * 100 + total / 2) / total)); fi
    printf -v bar '%*s' "$((share / 10))" ""
    bar=${bar// /█}░░░░░░░░░░ bar="  ${bar:0:10}"
    if [ "${FACE:-0}" -lt 76 ]; then bar=""; fi # no room for it
    if [ "$share" = 0 ] && [ "$packets" != 0 ]; then share="<1"; fi
    row "$name" "$(if [ -n "$small" ]; then echo "$(spaced "$packets"), $share%"; else echo "$(amount "$packets" "$bytes")$(right "$share%" 6)$bar"; fi)" "$colour"
  done <<'EOF'
|Лимиты: сюда мог попасть и клиент
tcp_rate|80/443: чаще 200 в секунду
tcp_open|80/443: больше 2048 сразу
udp_rate|443 UDP: чаще 200 в секунду
|Остальное: сканеры и обычный шум сети
other|закрытые порты
udp_reflected|443 UDP: отражённая атака
ping|ping: чаще 10 в секунду
foreign|адресовано не этому серверу
broken|обрывки старых соединений
ipv6|IPv6
EOF
  box "Что отброшено" "Здесь только то, что Firewall (nftables) не пустил с $(date -d "@$began" '+%d.%m, %H:%M'). Проценты это доля среди отброшенного, а не от всего трафика. Клиентов могут касаться только первые три строки: там лимиты на один адрес, а за одним адресом мобильной сети бывает много людей. Остальное обычно для любого сервера: соседи по сети провайдера рассылают пакеты всем сразу, от закрытых соединений приходят обрывки, сканеры пробуют порты."
}

# ---------- item 4: Docker ----------
# Docker's own sites come first, always. A mirror comes in only where they are closed, and goes when they are open again

docker_now() {
  local logs="логи без лимита" sign="▲" from images
  if ! command -v docker > /dev/null; then echo "○ нет"; return; fi
  if ! docker info > /dev/null 2>&1; then echo "✘ не работает"; return; fi
  if grep -qs max-size "$DOCKER_FILE"; then logs="логи ограничены" sign="●"; fi
  case $(docker_site) in *yandex*) from="зеркало Яндекса" ;; *tuna*) from="зеркало TUNA" ;; "$DOCKER_SITE") from=Docker ;; *) from="не от Docker" ;; esac
  images=$(mirrors_now) || images=""
  echo "$sign работает, $logs, пакеты: $from, образы: $(if [ -n "$images" ]; then mirror_names "$images"; else echo "Docker Hub"; fi)"
}

docker_site() { sed -nE 's|^deb .*(https://[^ ]+)/linux/.*|\1|p' "$DOCKER_LIST" 2> /dev/null || true; } # where the packages come from
docker_source() { echo "deb [arch=$(dpkg --print-architecture) signed-by=$DOCKER_KEY] $1/linux/$OS $CODENAME stable"; } # <site>

mirror_names() { # <mirrors>: "зеркала Google и Timeweb"
  local names=()
  if [[ $1 == *gcr* ]]; then names+=(Google); fi
  if [[ $1 == *timeweb* ]]; then names+=(Timeweb); fi
  if [ "${#names[@]}" = 2 ]; then echo "зеркала ${names[0]} и ${names[1]}"; else echo "зеркало ${names[*]:-неизвестное}"; fi
}

docker_settings() { # [mirror] ...: what the settings file of Docker has to say. The empty list is needed: without it Docker keeps old mirrors
  local list=""
  if [ $# != 0 ]; then printf -v list '"https://%s", ' "$@"; fi
  printf '%s\n' '{' '  "log-driver": "json-file",' '  "log-opts": { "max-size": "20m", "max-file": "3" },' "  \"registry-mirrors\": [${list%, }]" '}'
}

hub_mirrors() { grep -o 'https://[^"]*' "$DOCKER_FILE" 2> /dev/null | sed 's|https://||' || true; } # the ones in the settings file
write_docker() { mkdir -p "${DOCKER_FILE%/*}"; docker_settings "$@" > "$DOCKER_FILE.new"; sync "$DOCKER_FILE.new"; mv "$DOCKER_FILE.new" "$DOCKER_FILE"; }
mirrors_now() { # the ones that Docker uses. Fails if it does not answer: that is not the same as "none"
  local text
  text=$(docker info --format '{{range .RegistryConfig.Mirrors}}{{.}} {{end}}' 2> /dev/null) || return 1
  grep -o 'https://[^/ ]*' <<< "$text" | sed 's|https://||' || true
}
use_mirrors() { # [mirror] ...: without touching running containers. "reload" is only a signal, so Docker itself is asked whether it has taken them
  local now
  write_docker "$@"
  quiet systemctl reload docker || true
  for _ in {1..10}; do if now=$(mirrors_now) && [ "$now" = "$(hub_mirrors)" ]; then return 0; fi; sleep 1; done
  die "Docker не принимает настройки. Подробности: $LOG"
}

three_tries() { local n; for n in 1 2 3; do if "$@"; then return 0; fi; if [ $n != 3 ]; then sleep "${PATIENCE:-30}"; fi; done; return 1; } # <command> ...

sites_open() { # <file for the installer>: do Docker's sites load to the end? A small answer is no proof: some blocks let the beginning through
  quiet curl -fsSL -m 20 -o "$1" "$DOCKER_SCRIPT" &&
    quiet curl -fsSL -m 20 -o /dev/null "$DOCKER_SITE/linux/$OS/dists/$CODENAME/stable/binary-$(dpkg --print-architecture)/Packages"
}

pulls() { # <image>: can it be loaded to the end? It is removed at once, so the next try has to load it again
  local code=0 from
  from=$(stat -c %s "$LOG")
  quiet timeout 40 docker pull "$1" || code=$?
  if [ $code != 0 ] && [[ $1 == "$DOCKER_HUB"/* ]] && tail -c +"$((from + 1))" "$LOG" | grep -qi 'too *many *requests'; then code=0; fi # Docker Hub itself is open, only not to everybody at once
  quiet docker rmi "$1" || true
  return $code
}

set_up_docker() { # the first installation, and every later visit: it looks again whether mirrors are still needed
  local dir open="" text
  # shellcheck disable=SC2046 # every mirror is a word of its own
  if [ -e "$DOCKER_FILE" ] && [ "$(docker_settings $(hub_mirrors))" != "$(cat "$DOCKER_FILE")" ]; then die "Файл $DOCKER_FILE уже есть, и он не от этого скрипта. Docker не трогаю."; fi
  dir=$(mktemp -d 2>> "$LOG") || die "Временная папка не создаётся, ничего не изменено. Подробности: $LOG"
  # shellcheck disable=SC2064 # the folder of now
  trap "rm -rf -- '${dir:?}'" EXIT
  if ! docker info > /dev/null 2>&1; then
    [ -e "$DOCKER_FILE" ] || write_docker # before the first container: the log limit covers only later ones
    say "Проверяю, открываются ли сайты Docker."
    if three_tries sites_open "$dir/install.sh"; then
      say "Ставлю Docker официальным скриптом, это пара минут."
      if run_installer "$dir/install.sh"; then open=yes
      elif three_tries sites_open "$dir/install.sh"; then die "Docker не ставится. Подробности: $LOG"; fi
    fi
    if [ -z "$open" ]; then docker_by_mirror "$dir/key"; fi
    quiet docker info || die "Docker поставлен, но не работает. Подробности: $LOG"
  else
    if [ ! -e "$DOCKER_FILE" ]; then write_docker; quiet systemctl restart docker || { rm -f "$DOCKER_FILE"; quiet systemctl restart docker || true; die "Docker не принимает настройки. Подробности: $LOG"; }; fi
    if [[ $(docker_site) == *mirror* ]]; then
      say "Проверяю, открываются ли теперь сайты Docker."
      if three_tries sites_open "$dir/install.sh"; then
        docker_source "$DOCKER_SITE" > "$dir/docker.list"
        if apt_source "$dir/docker.list"; then cp "$dir/docker.list" "$DOCKER_LIST"; good "Сайты Docker открываются, пакеты снова оттуда."
        else wrong "Сайты Docker открываются, но apt их пока не принимает. Пакеты остаются с зеркала."; fi
      fi
    fi
  fi
  images
  text=$(docker_now)
  good "${G}Docker${N} ${text#* }."
}

run_installer() { # <file>: Docker's own script. Its apt has to wait for others too, and hangs behind "timeout" if it has the terminal
  printf '%s\n' 'DPkg::Lock::Timeout "300";' 'DPkg::Options:: "--force-confold";' 'Dpkg::Use-Pty "0";' > "$1.conf"
  mend
  APT_CONFIG=$1.conf packager timeout 1800 sh "$1"
}

docker_by_mirror() { # <file for the key>: the same steps and packages as in Docker's script. apt checks Docker's signature, a mirror could only deliver older ones
  local site
  say "Сайты Docker отсюда закрыты. Беру те же подписанные пакеты с зеркала, это пара минут."
  for site in "${DOCKER_MIRRORS[@]}"; do
    rm -f "${DOCKER_LIST%.*}".{list,sources} # also what the script has left behind
    quiet curl -fsSL -m 60 -o "$1" "$site/linux/$OS/gpg" || continue
    if ! quiet sha256sum -c - <<< "$DOCKER_KEY_SHA256  $1"; then wrong "Ключ на зеркале не тот, что у Docker. Если так на всех зеркалах, обнови этот скрипт."; continue; fi
    install -D -m 644 "$1" "$DOCKER_KEY"
    docker_source "$site" > "$DOCKER_LIST"
    if ! apt_source "$DOCKER_LIST"; then continue; fi
    apt update || true
    if apt install docker-ce docker-ce-cli containerd.io docker-compose-plugin docker-ce-rootless-extras docker-buildx-plugin docker-model-plugin; then return 0; fi
  done
  rm -f "$DOCKER_LIST"
  die "Docker не ставится: ни с его сайтов, ни с зеркал. Подробности: $LOG"
}

images() { # from Docker Hub itself, as long as that is possible
  local mirror good=() before
  before=$(hub_mirrors; mirrors_now || true)
  say "Проверяю, открывается ли Docker Hub."
  if three_tries pulls "$DOCKER_HUB/library/busybox"; then
    if [ -n "$before" ]; then use_mirrors; good "Docker Hub открывается, зеркала убраны."; fi
    return 0
  fi
  if [ -n "$before" ] && pulls busybox; then return 0; fi # they are still needed, and they work
  for mirror in "${HUB_MIRRORS[@]}"; do if pulls "$mirror/library/busybox"; then good+=("$mirror"); fi; done
  if [ "${#good[@]}" = 0 ]; then wrong "Docker Hub отсюда не открывается, и зеркала тоже. Docker работает, но новые образы скачать не сможет."; return 0; fi # agreed mirrors stay: there is nothing better
  echo
  wrap "  Docker Hub отсюда не открывается. Брать образы через $(mirror_names "${good[*]}")?
  Они станут первыми для всех образов, и ноды, и Psiphon. Подмену заметить нельзя, зеркалу придётся верить."
  menu 1 "1|Да, через зеркала" "2|Нет, только Docker Hub"
  if [ "$CHOICE" = 1 ]; then
    use_mirrors "${good[@]}"
    if pulls busybox; then return 0; fi
  fi
  use_mirrors
  [ "$CHOICE" != 1 ] || wrong "Через зеркала образы тоже не скачиваются, поэтому они снова убраны."
}

need_docker() { if ! docker info > /dev/null 2>&1; then set_up_docker; fi; } # for the pages that cannot do without it

docker_page() {
  local text="Поставить" hint="официальным скриптом get.docker.com"
  if docker info > /dev/null 2>&1; then text="Проверить" hint="нужны ли ещё зеркала"; fi
  fresh
  row Docker "$(docker_now)"
  box "Docker" "В нём работают сайт, нода и Psiphon. Если сайты Docker отсюда закрыты, скрипт возьмёт те же подписанные пакеты с зеркала. Когда сайты откроются, проверка вернёт всё на них.
Поставит пакеты Docker, вместе с Compose, с download.docker.com. Запишет /etc/docker/daemon.json: логи каждого нового контейнера до 60 МБ."
  menu 1 "1|$text|$G$B|$hint" "0|Назад"
  if [ "$CHOICE" = 1 ]; then try set_up_docker; else DONE=""; fi
}

# ---------- items 5 and 6: self-steal, Psiphon, WARP ----------

site_domain() { sed -n 's/^SITE_DOMAIN=//p' "$CADDY/.env" 2> /dev/null || true; }
site_kind() { # what stands in this folder: "ready" = one of our sites, "own" = the user's website in a container, as in 1.0, "foreign", "none"
  local file
  if [ -n "$(site_domain)" ]; then # .env gets its name first, the Caddyfile last: without that one the installation was broken off
    if [ ! -e "$CADDY/Caddyfile" ]; then echo none; elif grep -q reverse_proxy "$CADDY/Caddyfile"; then echo own; else echo ready; fi
    return
  fi
  for file in "${CADDY_FILES[@]}"; do if [ -e "$CADDY/$file" ]; then echo foreign; return; fi; done
  echo none
}
site_name() { local folder; folder=$(readlink "$CADDY/www/current" 2> /dev/null) || true; echo "${folder%%-*}"; } # of the ready site, as in SITES
site_line() { printf '%s\n' "${SITES[@]}" | grep "^$1|" || echo "|||$1|"; } # <name>: its line in SITES. It can be missing there: another version of this script may have brought the site

site_asks() { # <port> <option of curl> ...: asks this server for the site, as a browser does it
  local domain
  domain=$(site_domain)
  curl -s -m 5 --resolve "$domain:$1:127.0.0.1" "${@:2}" "https://$domain:$1/"
}
site_valid() { [[ $(site_asks "$1" -H "Host: localhost" -o /dev/null -w '%{time_appconnect}') == *[1-9]* ]]; } # <port>: is there a valid certificate? Only the handshake counts. For a strange name Caddy answers itself, so a website that hangs behind it delays nothing
site_ends() { # when the certificate ends, in seconds since 1970, or nothing
  local ends
  ends=$(site_asks 9443 -v -H "Host: localhost" -o /dev/null 2>&1 | sed -n 's/^\* *expire date: //p' | head -n 1) || true
  [ -z "$ends" ] || date -d "$ends" +%s
}
site_behind() { curl -fs -m 5 -o /dev/null "http://127.0.0.1:$SITE_PORT/"; } # the user's website itself, in a container of its own

caddy_says() { timeout -k 2 10 docker inspect -f "{{.$1}}" caddy || true; } 2> /dev/null # <State.Status, State.Pid or RestartCount>
site_fault() { # nothing, or "start" = Caddy does not run, "certificate" = none that is valid, "page" = another answer than the site, or none. The files that are in place now decide
  if [ "$(caddy_says State.Status)" != running ]; then echo start
  elif ! site_valid 9443; then echo certificate
  elif [ "$(site_kind)" = own ]; then site_asks 9443 -f -o /dev/null || echo page
  elif ! site_asks 9443 -f | cmp -s - "$CADDY/www/current/index.html"; then echo page; fi
}
site_settled() { # the same after a start, when it is final: a certificate may take almost two minutes, the other two faults count at the second look
  local fault last="" end=$((EPOCHSECONDS + 110))
  while true; do
    fault=$(site_fault)
    if [ "$(caddy_says RestartCount)" != 0 ]; then fault=start; fi # it runs again and again, each time for a moment
    if [ -z "$fault" ] || [ "$EPOCHSECONDS" -ge "$end" ] || { [ "$fault" != certificate ] && [ "$fault" = "$last" ]; }; then echo "$fault"; return; fi
    last=$fault
    sleep 5
  done
}
grade() { case $1 in "") echo 2 ;; page) echo 1 ;; *) echo 0 ;; esac; } # <fault>: 1 = visitors see that something is wrong, but the clients of the node have the certificate they need

acme_word() { timeout -k 2 10 docker logs --tail 1000 caddy 2>&1 | grep -oE 'acme:error:[A-Za-z]+' | tail -n 1 | cut -d : -f 3 || true; } 2> /dev/null # the last refusal
acme_cause() { # <this word> [named]: "most often", because it says what was seen, not why. It promises nothing: after a return nobody tries again. "named" = with a word that we do not know, only for the screen
  case $1 in
    connection) echo "Let's Encrypt не достучался до сервера. Чаще всего закрыт порт 80: проверь firewall у провайдера и UFW, если он включён." ;;
    dns) echo "Let's Encrypt не смог проверить адрес домена. Чаще всего запись A новая или её нет." ;;
    unauthorized | incorrectResponse) echo "Let's Encrypt получил чужой ответ. Чаще всего домен указывает на другой сервер или включено проксирование Cloudflare." ;;
    rateLimited) echo "Let's Encrypt пока не выдаёт сертификат: слишком много запросов." ;;
    "") echo "Let's Encrypt пока не ответил." ;;
    *) echo "Let's Encrypt отказал по другой причине${2:+: $1}." ;;
  esac
}
acme_other() { if [ "$(acme_cause "$1" named)" != "$(acme_cause "$1")" ]; then show "    Она названа так: $1"; fi; } # <word>

site_state() { case $1 in "") echo "● отвечает, сертификат действует" ;; start) echo "✘ Caddy не запущен: «Сменить домен» и Enter" ;; certificate) echo "✘ нет сертификата" ;; *) echo "▲ сертификат действует, но сайт не открывается" ;; esac; } # <fault>
site_now() { case $(site_kind) in none) echo "○ нет" ;; foreign) echo "▲ в $CADDY другой Caddy" ;; *) site_state "$(site_fault)" ;; esac; }

site_page() { # item 5
  local DOMAIN kind
  DOMAIN=$(site_domain) kind=$(site_kind)
  fresh
  case $kind in
    foreign) wrong "В $CADDY уже стоит другой Caddy. Не трогаю." ;;
    none)
      row Self-steal "○ нет"
      row Docker "$(docker_now | sed "s/^○ нет/&, поставится сам/")"
      box "Self-steal" "Это сайт на твоём домене с настоящим сертификатом: его видит каждый, кто откроет домен в браузере. Порядок: сначала self-steal, потом нода из панели, ей нужен этот сертификат. У домена должна быть запись A с адресом этого сервера и не должно быть записи AAAA (IPv6).
Запишет в $CADDY три файла: .env, docker-compose.yml и Caddyfile, готовый сайт ляжет рядом в www. Запустит контейнер caddy: порт 80 открыт всем, 9443 только внутри сервера, для ноды."
      menu 1 "1|Готовый сайт|$G$B|страницы даст скрипт, выберешь из списка" "2|Свой сайт в Docker||он уже запущен на 127.0.0.1:$SITE_PORT" "0|Назад"
      case $CHOICE in 1) site_work ready domain site ;; 2) site_work own behind domain ;; *) DONE="" ;; esac ;;
    *)
      site_rows "$kind" "$(site_fault)"
      box "Self-steal" "В профиле ноды: target 127.0.0.1:9443, serverNames твой домен, xver 0."
      if [ "$kind" = ready ]; then
        menu 1 "1|Сменить сайт||сразу, без перезапуска" "2|Сменить домен||Enter оставит прежний и запустит Caddy заново" "3|Свой сайт в Docker||вместо готового" "0|Назад"
        case $CHOICE in 1) another_site ;; 2) site_work ready domain ;; 3) site_work own behind ;; *) DONE="" ;; esac
      else # the cursor is on "Назад", so that two Enter cannot replace a website that works
        menu 0 "1|Готовый сайт||вместо своего, страницы даст скрипт" "2|Сменить домен||Enter оставит прежний и запустит Caddy заново" "0|Назад"
        case $CHOICE in 1) site_work ready site ;; 2) site_work own domain ;; *) DONE="" ;; esac
      fi ;;
  esac
}

site_rows() { # <kind> <fault>: what is installed. Every fault stands in its own row
  local name ends days
  row Self-steal "$(site_state "$2")"
  row Домен "$DOMAIN"
  if [ "$1" = own ]; then
    if [ -z "$2" ] || { [ "$2" != page ] && site_behind; }; then row Сайт "● свой, в контейнере на 127.0.0.1:$SITE_PORT"
    else row Сайт "▲ контейнер на 127.0.0.1:$SITE_PORT не отвечает$(if [ "$2" = page ]; then echo ": посетители видят ошибку, клиенты ноды работают"; fi)"; fi
  elif [ "$2" = page ]; then row Сайт "▲ открывается не та страница, выбери сайт ещё раз"
  else
    IFS='|' read -r _ _ _ name _ < <(site_line "$(site_name)")
    if [[ $(readlink "$CADDY/www/current") =~ -([0-9]{4})-([0-9]{2})-([0-9]{2})_ ]]; then name+=", с ${BASH_REMATCH[3]}.${BASH_REMATCH[2]}.${BASH_REMATCH[1]}"; fi
    row Сайт "$name"
  fi
  case $2 in
    start) ;;
    certificate) row Сертификат "✘ $(acme_cause "$(acme_word)" named)" ;;
    *)
      ends=$(site_ends) days=$(((${ends:-0} - EPOCHSECONDS) / 86400))
      if [ -z "$ends" ]; then row Сертификат "● действует"
      elif [ "$days" -lt 7 ]; then row Сертификат "▲ кончится через $days дн., а новый не пришёл" # Caddy gets it weeks before
      else row Сертификат "● до $(date -d "@$ends" +%d.%m.%Y), ещё $days дн., продлевается сам"; fi
      if site_valid 443; then row "Через ноду" "● порт 443 ведёт к этому сайту"
      elif [ -z "$(ss -Hltn 'sport = :443')" ]; then row "Через ноду" "○ ноды ещё нет"
      else row "Через ноду" "▲ на порту 443 отвечает не этот сайт: проверь target в профиле ноды"; fi ;;
  esac
}

site_work() { # <ready or own> <what has to be asked or looked at first: behind, domain, site> ...: after that comes the work, without questions
  local kind=$1 old=$DOMAIN SITE="" holder
  if [[ " $* " == *" behind "* ]] && ! site_behind; then
    wrong "Сначала загрузи на сервер папку с сайтом и запусти её: docker compose up -d. Он должен открываться на 127.0.0.1:$SITE_PORT, сейчас там ошибка или никого нет."
    return 0
  fi
  if [[ " $* " == *" domain "* ]]; then
    ask_domain
    if [ -z "$DOMAIN" ]; then DONE=""; return 0; fi
    try need python3 python3
    if [ "$RC" != 0 ]; then return 0; fi
    check_domain
    if [ "$CHOICE" = 0 ]; then DONE=""; return 0; fi
    if [ "$DOMAIN" != "$old" ] && [ "$(site_kind)" != none ]; then
      echo
      wrap "  ${Y}После смены новые подключения через REALITY не пройдут, пока новый домен не вписан в панели и клиенты не обновили подписку.$N Что менять, покажу после смены."
      menu 1 "1|Сменить" "0|Назад"
      if [ "$CHOICE" != 1 ]; then DONE=""; return 0; fi
    fi
  fi
  holder=$(port_holder)
  if [ -n "$holder" ]; then
    wrong "Порт 80 или 9443 занят другой программой, ничего не изменено. Останови её и открой пункт 5 снова."
    show "    Её имя: $holder"
    return 0
  fi
  if [[ " $* " == *" site "* ]]; then
    choose_site ru ""
    if [ -z "$SITE" ]; then DONE=""; return 0; fi
  fi
  try need_docker
  if [ "$RC" != 0 ]; then return 0; fi
  if [ -n "$SITE" ]; then
    try new_site "$SITE"
    if [ "$RC" != 0 ]; then return 0; fi
  fi
  try change_caddy "$kind"
}

ask_domain() { # DOMAIN: as a browser shows it, or typed in any other way. Empty: back
  local old=$DOMAIN
  while true; do
    ask DOMAIN Домен
    DOMAIN=${DOMAIN,,} DOMAIN=${DOMAIN// /} DOMAIN=${DOMAIN#*://} DOMAIN=${DOMAIN%%/*}
    if [ -z "$DOMAIN" ] || { [ "${#DOMAIN}" -le 253 ] && [[ $DOMAIN =~ ^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]([a-z0-9-]{0,61}[a-z0-9])$ ]]; }; then return 0; fi
    show "  $R✘$N Нужен домен латиницей, например site.example.com"
    DOMAIN=$old
  done
}

check_domain() { # CHOICE = 0: back
  local fault
  while true; do
    fault=$(domain_fault) CHOICE=1
    if [ -z "$fault" ]; then return 0; fi
    show "  $Y▲$N $fault"
    menu 1 "1|Проверить ещё раз" "2|Всё равно поставить" "0|Назад"
    if [ "$CHOICE" != 1 ]; then return 0; fi
  done
}

domain_fault() { # why no certificate would come, in a sentence, or nothing. Also nothing if it cannot be compared: no answer of the DNS, a server behind NAT, a line in /etc/hosts. Then Let's Encrypt decides
  local found own others
  found=$(addresses "$DOMAIN" 2>> "$LOG") || return 0
  if [[ $found == *silent* || $found == *"A 127."* ]]; then return 0; fi
  own=$(ip -4 -o addr show scope global | awk '{ sub("/.*", "", $4); print $4 }' | grep -vE "$PRIVATE") || true
  others=$(sed -n 's/^A //p' <<< "$found" | grep -vxF "$own") || true
  if ! grep -q '^A ' <<< "$found"; then echo "У домена нет записи A. Добавь её у регистратора, адрес: $(joined <<< "${own:-внешний адрес этого сервера}"). Она видна не сразу, иногда через час."
  elif [ -n "$own" ] && [ -n "$others" ]; then echo "Домен указывает на $(joined <<< "$others"), а этот сервер $(joined <<< "$own"). Если домен за Cloudflare, выключи там проксирование."
  elif [[ $found == *AAAA* ]]; then echo "У домена есть запись AAAA (IPv6). Удали её, иначе сертификат может не прийти."; fi
}

addresses() { # <domain>: a line "A <address>" or "AAAA <address>" for each, "silent" if the DNS does not answer. "getent" would hide AAAA as soon as IPv6 is off here
  timeout -k 2 30 python3 -I - "$1" <<'EOF'
import socket, sys

for kind, family in ("A", socket.AF_INET), ("AAAA", socket.AF_INET6):
    try:
        for address in sorted({entry[4][0] for entry in socket.getaddrinfo(sys.argv[1], 80, family, socket.SOCK_STREAM)}):
            print(kind, address)
    except socket.gaierror as error:
        if error.errno in (socket.EAI_AGAIN, socket.EAI_FAIL, socket.EAI_SYSTEM):
            print("silent")
EOF
}

port_holder() { # the name of another program on a port that Caddy needs, or nothing
  local lines ours=""
  if [ "$(site_kind)" != none ]; then ours=$(caddy_says State.Pid); fi
  lines=$(ss -Hltnp '( sport = :80 or sport = :9443 )' | grep -v "pid=${ours:-none},") || true
  if [ -n "$lines" ]; then sed -E 's/.*users:\(\("([^"]*)".*/\1/; t; s/.*/?/' <<< "$lines" | sort -u | joined; fi
}

choose_site() { # <ru or en> <name of a site that "by chance" must not give, or "">: SITE = the name of the chosen one. Empty: back
  local language=$1 other hint line name of title words rows names chances
  while true; do
    rows=() names=() chances=()
    for line in "${SITES[@]}"; do
      IFS='|' read -r name _ of title words <<< "$line"
      if [ "$of" != "$language" ]; then continue; fi
      names+=("$name") rows+=("$((${#names[@]} + 1))|$title||$words")
      if [ "$name" != "$2" ]; then chances+=("$name"); fi
    done
    if [ "$language" = ru ]; then other=en hint="Английские сайты||для серверов за границей"; else other=ru hint="Русские сайты||для серверов в России"; fi
    fresh # no heading: with ten sites there is no line left for one in the lowest window
    menu 1 "1|Случайный||один из этого списка" "${rows[@]}" "$((${#names[@]} + 2))|$hint" "0|Назад"
    case $CHOICE in
      0) SITE=""; return 0 ;;
      1) SITE=${chances[RANDOM % ${#chances[@]}]}; return 0 ;;
      $((${#names[@]} + 2))) language=$other ;;
      *) SITE=${names[CHOICE - 2]}; return 0 ;;
    esac
  done
}

fill() { bash "$@" > /dev/null; } # it prints the random number with which anybody could make the very same site
new_site() { # <name>: makes this site in a new folder. The last step shows it, and everything that fails before leaves the old one as it is
  local dir folder sum title
  IFS='|' read -r _ sum _ title _ < <(site_line "$1")
  say "Скачиваю и собираю сайт «$title»."
  dir=$(mktemp -d 2>> "$LOG") || die "Сайт не собрался, ничего не изменено. Подробности: $LOG"
  folder=$CADDY/www/$1-$(date +%Y-%m-%d_%H-%M-%S)
  # shellcheck disable=SC2064 # the folder of now
  trap "rm -rf -- '${dir:?}'" EXIT
  { quiet curl -fsSL -m 60 -o "$dir/fill.sh" "$GITHUB/sites/fill.sh" && quiet curl -fsSL -m 60 -o "$dir/$1.tpl" "$GITHUB/sites/$1.tpl"; } || die "GitHub не отдаёт файлы сайта, ничего не изменено."
  quiet sha256sum -c - <<< "$FILL_SHA256  $dir/fill.sh"$'\n'"$sum  $dir/$1.tpl" || die "Файл сайта не тот. Обнови этот скрипт (пункт 10)."
  mkdir -p "$CADDY/www" || die "Сайт не записывается в $CADDY, ничего не изменено."
  quiet fill "$dir/fill.sh" "$dir/$1.tpl" "$folder" || die "Сайт не собрался, ничего не изменено. Подробности: $LOG"
  if ! [ -s "$folder/index.html" ] || ! [ -s "$folder/404.html" ] || grep -rqF '{{' "$folder" || [ -n "$(find "$folder" ! -type f ! -type d)" ]; then die "Сайт собрался не полностью, ничего не изменено."; fi
  { sync -f "$folder" && ln -sfn "${folder##*/}" "$CADDY/www/current.new" && mv -fT "$CADDY/www/current.new" "$CADDY/www/current"; } || die "Сайт не записывается в $CADDY, ничего не изменено."
}

another_site() { # without touching Caddy
  local SITE language
  IFS='|' read -r _ _ language _ < <(site_line "$(site_name)")
  choose_site "${language:-ru}" "$(site_name)"
  if [ -z "$SITE" ]; then DONE=""; return 0; fi
  try new_site "$SITE"
  if [ "$RC" = 0 ]; then site_result "$(site_fault)"; fi
}

site_result() { # <fault>: a sentence about the state that stays
  local ends word text
  case $1 in
    "") ends=$(site_ends); good "${G}Сайт отвечает, сертификат действует${ends:+ до $(date -d "@$ends" +%d.%m.%Y)}.$N" ;;
    start) wrong "Caddy не запустился, сайт не работает. Открой пункт 5 и запусти ещё раз. Подробности: $LOG" ;;
    certificate)
      word=$(acme_word) text=$(acme_cause "$word")
      wrong "$text Caddy повторит сам. Если через час ничего не изменилось, открой пункт 5, «Сменить домен», и нажми Enter."
      acme_other "$word" ;;
    *) if [ "$(site_kind)" = own ]; then wrong "Сертификат есть, но твой сайт в контейнере не отвечает. Запусти его."; else wrong "Сертификат есть, но открывается не та страница. Открой пункт 5 и выбери сайт ещё раз."; fi ;;
  esac
}

change_caddy() { # <ready or own>: Caddy for $DOMAIN and this kind of site, which is already there. What gets worse by that is taken back. Call it with "try": "protect" holds to the end of this function
  local was domain old before fault word="" text
  was=$(site_kind) domain=$(site_domain) old=$STATE/caddy-$(date +%Y-%m-%d_%H-%M-%S)
  if ! docker image inspect "$CADDY_IMAGE" > /dev/null 2>&1; then
    say "Скачиваю Caddy."
    quiet docker pull "$CADDY_IMAGE" || die "Образ Caddy не скачивается: $REASON. Ничего не изменено."
  fi
  before=$(grade "$(site_fault)")
  protect
  try write_caddy "$1" "$old" 2>> "$LOG"
  if [ "$RC" != 0 ]; then die "Файлы Caddy не записываются, ничего не изменено."; fi
  say "Запускаю Caddy и жду сертификат, до двух минут."
  fault=start
  try place_caddy 2>> "$LOG"
  if [ "$RC" = 0 ]; then try start_caddy; fi
  if [ "$RC" = 0 ]; then fault=$(site_settled); fi
  if [ "$(grade "$fault")" -ge "$before" ]; then
    site_result "$fault"
    if [ "$(grade "$fault")" = 0 ]; then return 0; fi
    if [ "$was" = own ] && [ "$1" = ready ]; then show "  Твой сайт в контейнере теперь никто не видит. Сам контейнер остался как был."; fi
    if [ "$was" != none ] && [ "$DOMAIN" != "$domain" ]; then new_domain; elif [ "$before" = 0 ]; then for_the_panel; fi
    return 0
  fi
  case $fault in
    start) text="Новый Caddy не запустился." ;;
    certificate) word=$(acme_word) text=$(acme_cause "$word") ;; # now: the return makes the container new, and its log is gone
    *) if [ "$1" = own ]; then text="Твой сайт в контейнере не отвечал."; else text="Открывалась не та страница."; fi ;;
  esac
  say "Возвращаю прежние файлы Caddy."
  fault=start
  try copy_caddy "$old" "$CADDY" .new 2>> "$LOG"
  if [ "$RC" = 0 ]; then try place_caddy 2>> "$LOG"; fi
  if [ "$RC" = 0 ]; then try start_caddy; fault=$(site_settled); fi # also if Docker complained: what counts is whether the old site answers
  case $(grade "$fault") in
    2) wrong "$text Вернул прежний сайт, он отвечает." ;;
    1) wrong "$text Вернул прежние настройки. Сертификат действует, но сам сайт не открывается как надо: что с ним, видно в пункте 5." ;;
    *) wrong "$text Вернуть прежний сайт не вышло. Прежние файлы: $old" ;;
  esac
  acme_other "$word"
}

for_the_panel() {
  local file
  file=$(find /var/lib/docker/volumes/caddy_caddy_data/_data -name "$DOMAIN.crt" 2> /dev/null | head -n 1) || true
  show "  В профиль ноды впиши: target 127.0.0.1:9443, serverNames $DOMAIN, xver 0"
  [ -z "$file" ] || show "  Файлы сертификата для Hysteria2: $file и рядом ${DOMAIN}.key"
  show "  В браузере сайт откроется, когда заработает нода: порт 443 занимает она."
}
new_domain() {
  show "  Теперь замени старый домен на новый в панели:"
  show "  1. Профиль ноды: serverNames. Если есть Hysteria2, то и домен в обоих путях к файлам сертификата."
  show "  2. Хосты этой ноды: SNI и адрес, если там вписан старый домен."
  show "  Потом пусть клиенты обновят подписку."
}

# The next four only with "try"
copy_caddy() { local file; for file in "${CADDY_FILES[@]}"; do if [ -e "$1/$file" ]; then mkdir -p "$2"; cp -p "$1/$file" "$2/$file${3:-}"; fi; done; } # <from> <to> [ending]
place_caddy() { local file; for file in "${CADDY_FILES[@]}"; do mv -fT "$CADDY/$file.new" "$CADDY/$file"; done; }
start_caddy() { # behind "timeout" no Ctrl+C reaches Docker, which would obey it although this script does not. With -k also a Docker that ignores the end of its time is ended. Then bash itself writes "Killed", into the log
  cd "$CADDY"
  quiet timeout -k 10 120 docker compose up -d --force-recreate < /dev/null 2>> "$LOG"
}
write_caddy() { # <ready or own> <folder for the old files>: the new ones beside them. Port 443 belongs to the node, which passes visitors on to 127.0.0.1:9443
  copy_caddy "$CADDY" "$2"
  mkdir -p "$CADDY/www"
  echo "SITE_DOMAIN=$DOMAIN" > "$CADDY/.env.new"
  cat > "$CADDY/docker-compose.yml.new" <<EOF
name: caddy
services:
  caddy:
    image: $CADDY_IMAGE
    container_name: caddy
    network_mode: host
    restart: unless-stopped
    env_file: .env
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./www:/srv:ro
      - caddy_data:/data
volumes:
  caddy_data:
EOF
  cat > "$CADDY/Caddyfile.new" <<'EOF'
{
	admin off
	persist_config off
	https_port 9443
	default_bind 127.0.0.1
	default_sni {$SITE_DOMAIN}
	auto_https disable_redirects
	cert_issuer acme {
		disable_tlsalpn_challenge
	}
	servers 127.0.0.1:9443 {
		protocols h1 h2
		listener_wrappers {
			proxy_protocol {
				allow 127.0.0.1/32
			}
			tls
		}
	}
}

http:// {
	bind 0.0.0.0
	header -Server
	redir https://{$SITE_DOMAIN}{uri} permanent
}

https:// {
	header -Server
	redir https://{$SITE_DOMAIN}{uri} permanent
}

EOF
  if [ "$1" = own ]; then
    cat >> "$CADDY/Caddyfile.new" <<EOF
https://{\$SITE_DOMAIN} {
	encode gzip
	header {
		-Server
		-Via
	}
	reverse_proxy 127.0.0.1:$SITE_PORT
	handle_errors {
		header -Server
	}
}
EOF
  else
    cat >> "$CADDY/Caddyfile.new" <<'EOF'
https://{$SITE_DOMAIN} {
	root * /srv/current
	encode gzip
	header -Server
	file_server
	handle_errors {
		header -Server
		rewrite * /404.html
		file_server
	}
}
EOF
  fi
  sync "$CADDY"/{.env,docker-compose.yml,Caddyfile}.new
}

published() { curl -fsS -m 2 "$1" 2> /dev/null | grep -m1 -xE 'VERSION=[0-9]+(\.[0-9]+){1,2}' | cut -d = -f 2 || true; } # <address of a script>: its version, or nothing if GitHub does not say it
tunnel_version() { sed -nE '/^VERSION=/ { s/^VERSION=([0-9.]+).*/\1/p; q }' "$TUNNEL_GOOD" 2> /dev/null; } # the last one that worked
tunnel_new() { local new; new=$(published "$TUNNEL/main/psiphon_install.sh"); if [ -z "$new" ]; then echo "?"; elif [ "$new" != "$(tunnel_version)" ]; then echo "$new"; fi; } # "?": GitHub does not say it
tunnel_now() { if [ ! -e "$TUNNEL_GOOD" ]; then echo "○ нет"; elif [ -e "$TUNNEL_FAILED" ]; then echo "✘ обновление не удалось, пункт 6"; elif [ -n "${NEW_TUNNEL#"?"}" ]; then echo "▲ $(tunnel_version), НОВАЯ ВЕРСИЯ $NEW_TUNNEL"; else echo "● версия $(tunnel_version)"; fi; }

tunnel_address() { echo "$(sed -n 's/^BIND=//p' "$TUNNEL_ENV"):$(sed -n 's/^SOCKS_PORT=//p' "$TUNNEL_ENV")"; }

tunnel_fault() { # opens a page through it, for two minutes at most: a new tunnel needs time
  local address open end=$((EPOCHSECONDS + 120))
  address=$(tunnel_address)
  while [ "$EPOCHSECONDS" -lt "$end" ]; do
    if curl -fsS -m 10 -o /dev/null --socks5-hostname "$address" "${TUNNEL_PAGE:-https://www.google.com/generate_204}" 2>> "$LOG"; then
      open=$(ss -Hltn "sport = :${address#*:}" | awk '{ print $4 }' | sort -u)
      if [ "$open" != "$address" ] || ! [[ $address =~ ^(127|10|172|192\.168)\. ]]; then echo "его порт открыт наружу"; fi
      return
    fi
    sleep 5
  done
  echo "страница через него не открывается"
}

node_here() { docker ps --format '{{.Names}}' 2> /dev/null | grep -x remnanode >> "$LOG"; }

second_exit() { # item 6
  fresh
  row Psiphon "$(tunnel_now)"
  row WARP "$(if [ -e "$BLOCK" ]; then echo "● блок для панели готов"; else echo "○ нет"; fi)"
  row Docker "$(docker_now | sed "s/^○ нет/&, поставится сам/")"
  row Нода "$(if node_here; then echo "● работает"; else echo "○ нет"; fi)"
  box "Psiphon / WARP" "Оба дают ноде второй выход в интернет, с другим адресом. Выбери один.
Psiphon ставится на европейские ноды, чтобы нормально работал Gemini.
WARP ставится на русские ноды, чтобы нормально работал YouTube.
Psiphon: установщик vps-psiphon с GitHub выполнится с правами root, порт обычно 1080, только внутри сервера.
WARP: зарегистрирует устройство у Cloudflare, проверит его внутри ноды и запишет блок для панели в $BLOCK."
  menu 1 "1|Psiphon||европейская нода, Docker поставится сам" "2|WARP||русская нода, сначала поставь её из панели" "" "0|Назад"
  case $CHOICE in 1) psiphon ;; 2) try warp ;; *) DONE="" ;; esac
}

psiphon() {
  local new=$LIB/tunnel.new fault args=(--socks --no-http)
  try need_docker
  if [ "$RC" != 0 ]; then return 0; fi
  mkdir -p "$LIB"
  if [ -e "$TUNNEL_GOOD" ] && [ -e "$TUNNEL_FAILED" ]; then say "Последнее обновление Psiphon не удалось."; tunnel_back; return 0; fi
  if [ -e "$TUNNEL_GOOD" ]; then
    if [ "$NEW_TUNNEL" = "?" ]; then NEW_TUNNEL=$(tunnel_new); fi
    if [ "$NEW_TUNNEL" = "?" ]; then wrong "GitHub не отвечает: не видно, есть ли новая версия. Стоит Psiphon $(tunnel_version)."; return 0; fi
    if [ -z "$NEW_TUNNEL" ]; then good "Psiphon $(tunnel_version) уже стоит, новой версии нет."; return 0; fi
    say "Обновить Psiphon $(tunnel_version) → $NEW_TUNNEL? Файл с GitHub автора выполнится с правами root."
    menu 0 "1|Обновить" "0|Назад"
    if [ "$CHOICE" != 1 ]; then DONE=""; return 0; fi
    args=(--update)
    quiet curl -fsSL -m 60 -o "$new" "$TUNNEL/main/psiphon_install.sh" || { wrong "GitHub не отвечает, ничего не изменено."; return 0; }
  elif ! quiet curl -fsSL -m 60 -o "$new" "$TUNNEL/$TUNNEL_FIRST/psiphon_install.sh" || ! quiet sha256sum -c - <<< "$TUNNEL_SHA256  $new"; then
    wrong "Установщик Psiphon не скачался или отличается от проверенного. Ничего не изменено."
    return 0
  fi
  say "Ставлю Psiphon и открываю страницу через него, до пяти минут."
  fault=$(tunnel_run "$new" "${args[@]}")
  if [ -z "$fault" ]; then
    if [ -e "$TUNNEL_GOOD" ]; then cp -p "$TUNNEL_GOOD" "$LIB/tunnel-$(tunnel_version).sh"; fi
    mv "$new" "$TUNNEL_GOOD"
    good "${G}Psiphon $(tunnel_version) работает.$N"
    show "    Адрес для панели (SOCKS): $(tunnel_address)"
  else
    wrong "Psiphon не работает: $fault. Подробности: $LOG"
    if [ -e "$TUNNEL_GOOD" ]; then tunnel_back; fi
  fi
  NEW_TUNNEL=$(tunnel_new)
}

tunnel_run() { # <installer> <option> ...: prints what is wrong afterwards. Broken off or failed, the mark stays until some version works
  local fault="установщик закончился ошибкой"
  touch "$TUNNEL_FAILED"
  if quiet bash "$@"; then fault=$(tunnel_fault); fi
  if [ -z "$fault" ]; then rm -f "$TUNNEL_FAILED"; else echo "$fault"; fi
}

tunnel_back() { # after a failed update: the last version that worked, at once or when this item is opened again
  local fault old
  old=$(tunnel_version)
  menu 1 "1|Вернуть версию $old" "0|Оставить как есть"
  if [ "$CHOICE" != 1 ]; then return 0; fi
  fault=$(tunnel_run "$TUNNEL_GOOD" --update)
  if [ -z "$fault" ]; then good "${G}Версия $old снова работает.$N"; else wrong "Версия $old тоже не работает: $fault"; fi
}

warp() { # registers a device and tries it inside the node. The panel part is done by hand
  local dir
  need python3 python3
  node_here || die "Сначала поставь ноду из панели: она проверяет результат."
  if [ -e "$BLOCK" ]; then say "Уже сделано: блок для панели лежит в $BLOCK. Чтобы начать заново, переименуй этот файл."; return; fi
  dir=$(mktemp -d 2>> "$LOG") || die "Временная папка не создаётся. Подробности: $LOG"
  # shellcheck disable=SC2064 # the folder of now
  trap "rm -rf -- '${dir:?}'" EXIT # it holds a key
  quiet curl -fsSL -m 60 -o "$dir/cfreg.py" "$GITHUB/cfreg.py" || die "GitHub не отвечает."
  quiet sha256sum -c - <<< "$CFREG_SHA256  $dir/cfreg.py" || die "Файл cfreg.py не тот. Обнови этот скрипт."
  chown -R nobody "$dir"
  say "Регистрирую устройство WARP."
  quiet runuser -u nobody -- python3 -I "$dir/cfreg.py" --out "$dir" || die "Cloudflare не регистрирует устройство: $REASON. Подробности: $LOG"
  python3 -Ic 'import json, sys; c = json.load(sys.stdin); c["inbounds"] = [{"listen": "127.0.0.1", "port": 10899, "protocol": "socks"}]; json.dump(c, sys.stdout)' < "$dir/test.json" > "$dir/try.json"
  docker exec -i remnanode timeout 40 xray run -format json -config stdin: < "$dir/try.json" >> "$LOG" 2>&1 9>&- & # 9 is the lock of the menu: this runs a little longer than the menu may
  quiet curl -fsS -m 10 --retry 5 --retry-delay 2 --retry-all-errors -o "$dir/answer" --socks5-hostname 127.0.0.1:10899 https://www.cloudflare.com/cdn-cgi/trace || true
  grep -qsx 'warp=on' "$dir/answer" || die "WARP не отвечает, блок не сохранён. Подробности: $LOG"
  install -m 600 "$dir/outbound.json" "$BLOCK"
  good "${G}WARP отвечает.$N Блок для панели: $BLOCK. В нём ключ, поэтому никому его не присылай. Дальше вручную: вставь его в outbounds профиля этой ноды."
}

# ---------- items 9 and 10, the main page ----------

outcome() { # <item>: its last result since BEGAN becomes one of the actions on the page "Журнал"
  local last
  last=$(tail -n +"$((BEGAN + 1))" "$JOURNAL" | cut -c 19- | grep '^[✔✘] ' | tail -n 1) || return 0
  last=${last%% Подробности:*}
  note "= ${last:0:1} $1: ${last:2}"
}

script_sum() { sha256sum "$PROGRAM" | cut -c 1-12; }

report() { # the journal with a head. Both hold only words of this script, see note
  local i
  echo "node-setup $VERSION ($(script_sum)), отчёт от $(date '+%d.%m.%Y %H:%M')"
  echo "$OS $CODENAME, ядро $(uname -r), $(uname -m), процессоров: $(nproc), память: $(($(memory) / 1024)) МБ, свободно на диске: $(free_on /) МБ"
  state_rows
  for ((i = 0; i < ${#ROWS[@]}; i += 3)); do echo "${ROWS[i]}: ${ROWS[i + 1]}"; done
  ROWS=()
  echo
  cat "$JOURNAL"
}

report_page() { # without frame and colours, to be copied
  fresh
  report | awk '{ line[NR] = $0 } /^$/ && !head { head = NR } END { for (i = 1; i <= NR; i++) if (i <= head || i > NR - 100) print line[i] }'
  pause
}

journal_page() {
  local when line n=0 user=${SUDO_USER:-root} file draft
  fresh
  while read -r when line; do n=$((n + 1)); row "${when:0:5} ${line:0:5}" "${line:9}"; done < <(grep -E '^.{16}  = ' "$JOURNAL" | tail -n 8)
  [ "$n" != 0 ] || row "" "○ пока пусто"
  box "Журнал" "Что скрипт делал на этом сервере. Адресов, доменов, названий из вайт-листа, ключей и паролей в отчёте нет: скрипт их туда не пишет. Отправлять можно только отчёт, файлы из /var/log не отправляй."
  menu 1 "1|Отчёт на экран||последние 100 строк, скопировать" "2|Отчёт целиком в файл||забрать в Termius по SFTP" "0|Назад"
  case $CHOICE in
    1) report_page; DONE="" ;;
    2) # complete and with the right owner before it gets its name in the home folder
      file=$(getent passwd "$user" | cut -d: -f6)/node-setup-report.txt draft=$(mktemp /root/.node-setup-report.XXXXXX)
      report > "$draft"
      if chown "$user:" "$draft" && mv -fT "$draft" "$file"; then good "Отчёт готов, строк: $(wc -l < "$file")."; show "    Файл: $file"; else rm -f "$draft"; wrong "Отчёт не записывается в домашнюю папку."; fi ;;
    *) DONE="" ;;
  esac
}

newer() { ! printf '%s\n' "$1" "$VERSION" | sort -CV; } # <version>: is it newer than this one?
script_news() { # what stands beside item 10
  local new
  if [ -n "${NODE_SETUP_FROM:-}" ]; then echo "✔ $NODE_SETUP_FROM → $VERSION, обновлён"; return; fi # the version before has started this one
  new=$(published "$GITHUB/node-setup.sh")
  if [ -z "$new" ]; then echo "не проверено, GitHub не ответил"; elif newer "$new"; then echo "▲ НОВАЯ ВЕРСИЯ $new"; else echo "стоит последняя версия"; fi
}

update() {
  local new=$PROGRAM.new version
  { quiet curl -fsSL -m 60 -o "$new" "$GITHUB/node-setup.sh" && quiet bash -n "$new" && version=$(grep -m1 '^VERSION=' "$new"); } || die "GitHub не отдаёт скрипт, ничего не изменено."
  version=${version#VERSION=}
  if ! [[ $version =~ ^[0-9.]+$ ]] || [ "$(tail -n 1 "$new")" != "# end of node-setup" ]; then die "GitHub отдаёт не тот файл, ничего не изменено."; fi
  if ! newer "$version"; then rm -f "$new"; good "Новой версии нет, здесь $VERSION."; return; fi
  chmod 755 "$new"
  mkdir -p "$LIB"
  cp -p "$PROGRAM" "$LIB/node-setup-$VERSION"
  mv "$new" "$PROGRAM"
  good "Обновлено: $VERSION → $version. Прежняя версия: $LIB/node-setup-$VERSION."
  show "    Если новая версия не запустится, верни прежнюю этой строкой:"
  echo "mv -f $LIB/node-setup-$VERSION $PROGRAM"
  exit 10
}

state_rows() { # the same on the main page and in the report
  row SSH "$(ssh_now)"
  row IPv6 "$(ipv6_now)"
  row "Firewall (nftables)" "$(firewall_now)"
  row Настройки "$(settings_now)"
  row Ядро "$(kernel_now)"
  row Обновление "$(update_now)"
  row Docker "$(docker_now)"
  row Self-steal "$(site_now)"
  row Psiphon "$(tunnel_now)"
}

main_page() {
  local undone rows i items
  state_rows
  [ -n "$NEW_SCRIPT" ] || read -ru 8 NEW_SCRIPT || true
  fresh
  box "node-setup · $(hostname -s)"
  if undone=$(readlink "$STATE/last") && [ -e "$undone/undone" ]; then
    undone=${undone##*/}
    echo "$Y$(wrap "Изменения от ${undone:8:2}.${undone:5:2}, ${undone:11:2}:${undone:14:2} не подтверждены. Старое состояние вернулось.")$N"
    echo
  fi
  rows=$(stty size)
  items=("|Сервер" "1|Обновить сервер|$G$B|всё новое, с перезагрузкой" "2|Безопасность|$G$B|закрыть сервер снаружи" "3|Оптимизация|$G$B|$(wanted | wc -l) настройки и новое ядро" ""
    "|Сервисы" "4|Docker||в нём работает всё остальное" "5|Self-steal||свой сайт, ставится до ноды" "6|Psiphon / WARP||для Gemini и для YouTube" ""
    "|Firewall (nftables)" "7|Вайт-лист||твои адреса, им открыто всё" "8|Что отброшено||лимиты, сканеры, шум сети" ""
    "|Скрипт" "9|Журнал||что делал скрипт, отчёт для отправки" "" "" "")
  for i in "${!items[@]}"; do # so that the frame stays in a low window
    if { [ -z "${items[i]}" ] && [ "${rows% *}" -lt 40 ]; } || { [[ ${items[i]} == \|* ]] && [ "${rows% *}" -lt 34 ]; }; then unset "items[i]"; fi
  done
  menu 1 "${items[@]}" "10|Обновить скрипт|$(case $NEW_SCRIPT in ▲*) echo "$Y$B" ;; esac)|$NEW_SCRIPT" "0|Выход"
}

lock() { # one menu, or one update, at a time
  exec 9> /run/node-setup.lock
  if ! flock -n 9; then echo "Меню уже открыто в другом окне."; exit 1; fi
}

main() {
  if [ "$EUID" != 0 ]; then echo "Запусти от root: sudo node-setup"; exit 1; fi
  (umask 077; touch "$LOG" "$JOURNAL") || true # whoever comes first: nobody else may read them
  case "$*" in
    "") ;;
    "undo timer") undo ;; # see arm
    tune) face; tune ;; # see write_settings
    "update work") face; find_system; update_work ;; # see start_update
    *) echo "Набери просто: node-setup. Вернуть неподтверждённые изменения можно там же."; exit 2 ;;
  esac
  if [ "$(readlink -f "$0")" != "$PROGRAM" ]; then echo "Сначала установи: install -m 755 $0 $PROGRAM, потом набери: node-setup"; exit 1; fi
  find_system
  if ! TTY=$(stty -g); then echo "Меню нужен терминал."; exit 1; fi
  face
  trap leave EXIT
  trap 'exit 130' INT TERM HUP
  exec 8< <(script_news 9>&-) # GitHub is asked now and heard when the main page is there, so the page hardly waits for it
  if update_runs; then watch_update; else lock; fi # as long as it runs, the lock is with the service
  if [ "$(grep -oE 'Меню (открыто|закрыто)' "$JOURNAL" | tail -n 1)" = "Меню открыто" ]; then note "прошлый запуск оборвался"; fi
  find_session
  note "Меню открыто: версия $VERSION, $(script_sum), вход $(if [ -n "$SESSION" ]; then echo "по SSH"; else echo "из консоли"; fi)"
  BEGAN=0
  while pending; do confirm_page; done
  update_left
  NEW_TUNNEL=""
  if [ -e "$TUNNEL_GOOD" ]; then NEW_TUNNEL=$(tunnel_new); fi
  while true; do
    main_page
    DONE=yes # the result stays on the screen until an Enter
    BEGAN=$(wc -l < "$JOURNAL")
    case $CHOICE in
      1) update_page; outcome "Обновить сервер" ;;
      2) apply security; outcome Безопасность ;;
      3) apply optimization; outcome Оптимизация ;;
      4) docker_page; outcome Docker ;;
      5) site_page; outcome Self-steal ;;
      6) second_exit; outcome "Psiphon / WARP" ;;
      7) list_page; outcome Вайт-лист ;;
      8) counters_page ;;
      9) journal_page ;;
      10) try update; outcome "Обновить скрипт"; if [ "$RC" = 10 ]; then leave; NODE_SETUP_FROM=$VERSION exec "$PROGRAM" 9>&-; fi ;;
      0) exit 0 ;;
      *) DONE="" ;;
    esac
    [ -z "$DONE" ] || pause
  done
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then main "$@"; fi # the tests load the functions without starting the menu
# end of node-setup
