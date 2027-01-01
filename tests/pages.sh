#!/usr/bin/env bash
# Every page of the menu in a real terminal (tmux), with made-up data, in four sizes and without colours. See server.sh
#   tests/pages.sh [folder]     the pages with their colours go there: cat <file> shows them again
# shellcheck disable=SC1091,SC2016,SC2030,SC2031,SC2034 # sourced files; texts for other shells; variables for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"
SHOTS=$(realpath -m "${1:-/tmp/node-setup-pages}")
mkdir -p "$SHOTS"
command -v tmux > /dev/null || { echo "SKIP  tmux is not installed here"; summary pages; exit; }

# ---------- two servers that do not exist: "new" and "ready" ----------

cat > "$BASE/demo.sh" <<'DEMO'
source /usr/local/sbin/node-setup
LOG=/run/demo-log JOURNAL=/run/demo-journal
hostname() { echo server-1; }
kernel=6.8.0-90-generic docker="○ нет" site="○ нет" site_up=1 off=52 installed=/run/installed-$$
ports="22" keys=1 left="остался адрес IPv6" fire="служба nftables не включена"
swapon() { echo "/swapfile file 1G"; }
if [ "$1" = new ]; then RULES=/none; else
  kernel=6.18.60-x64v3-xanmod1 docker="● работает, логи ограничены, пакеты: Docker, образы: Docker Hub" site="● отвечает, сертификат действует" site_up=0 off=0
  ports=12340 keys=0 left="" fire=""
  CADDY=/run/caddy-$$ # "new" has none
  mkdir -p "$LIB" "$CADDY/www"; echo VERSION=2.7 > "$TUNNEL_GOOD"; echo SITE_DOMAIN=site.example > "$CADDY/.env"; touch "$CADDY/Caddyfile"; ln -sfn sitec-2026-12-30_14-50-00 "$CADDY/www/current"
  SYSCTL_FILE=/run/settings-$$; settings 2000000 > "$SYSCTL_FILE"
  docker() { true; }
  node_here() { true; }
fi
uname() { if [ "$1" = -m ]; then echo x86_64; else echo "$kernel"; fi; }
new_kernel() { [ ! -e "$installed" ] || echo 6.18.60-x64v3-xanmod1; }
new_ready() { [ -e "$installed" ]; }
new_first() { true; }
prepare_kernel() { touch "$installed"; }
sshd_says() { if [ "$1" = port ]; then echo "$ports"; elif [ "$keys" = 0 ]; then echo no; else echo yes; fi; }
key_only() { return "$keys"; }
ssh_fault() { :; }; ipv6_fault() { :; }; rest_wrong() { :; }; starting() { :; }; update_now() { echo "● 30.12.2026, 14:05"; }; no_restart() { :; }
rest() { printf '%s\n' "Остальное|Подкачка|нет|в сжатой памяти, а если не выйдет, то файл 2 ГБ|" "Остальное|Очередь карты|fq_codel|fq|" "Остальное|Буферы карты|256|4096, если карта примет|" "Остальное|Процессоры|сеть не на всех|сеть на всех, их 2|" "Остальное|Открытые файлы|1024|1048576|" "Остальное|Журнал системы|без своего предела|до 300 МБ|"; }
look() { OLD="linux-image-6.18.60-x64v3-xanmod1" OLD_NUMBERS=6.18.60 STAGED=3 SILENT="" HELD="" BLOCKED="" COUNT_FAULT="" NEW_KERNEL=6.18.71-x64v3-xanmod1 NEWS="Безопасность|libc6|2.39-0ubuntu8.13|2.39-0ubuntu8.14|"$'\n'"Ядро|linux-image-6.18.71-x64v3-xanmod1||6.18.71-x64v3-xanmod1-0~20261225.g1a2b3c4|"$'\n'"Остальное|docker-ce|5:29.1.2-1~ubuntu.24.04~noble|5:29.1.3-1~ubuntu.24.04~noble|"; }
unfinished() { :; }; unseen() { :; }; refusal() { :; }; need_restart() { false; }
ipv6_left() { echo "$left"; }
firewall_fault() { echo "$fire"; }
settings_wrong() { wanted | awk -v off="$off" 'NR <= off { print $1 }'; }
minutes_left() { echo 9; }
docker_now() { echo "$docker"; }
site_now() { echo "$site"; }
site_behind() { return "$site_up"; }
site_fault() { :; }; site_valid() { true; }; site_ends() { echo $((EPOCHSECONDS + 84 * 86400)); }
SITES=(); for i in {a..j}; do SITES+=("site$i|0|ru|Имя в двадцать букв$i|слова о сайте, всего их сорок букв в ряд"); done # the longest list
stopped_site() { CADDY=/run/caddy-own-$$; mkdir -p "$CADDY"; echo SITE_DOMAIN=site.example > "$CADDY/.env"; echo reverse_proxy > "$CADDY/Caddyfile"; site_fault() { echo page; }; site_page; }
wrong_domain() { need() { :; }; domain_fault() { echo "Домен указывает на 192.0.2.77, 198.51.100.7, а этот сервер 192.0.2.10. Если домен за Cloudflare, выключи там проксирование."; }; site_page; }
prepare_security() { :; }; prepare_settings() { :; }; edit_list() { :; }
ssh-keygen() { echo key; }
nft() { [ "$2 $4" = "counters inet" ] || return 1; printf 'counter %s {\npackets %s bytes %s\n}\n' tcp_rate 1204 72240 tcp_open 0 0 udp_rate 38 47500 udp_reflected 5120 6963200 ping 911 76524 other 184302 9215100 foreign 40210 2010500 broken 2310 120120 ipv6 77 5544; }
systemctl() { [ "$1" = show ] && echo 0; }
SESSION="198.51.100.7 50000 192.0.2.10 $ports" NEW_TUNNEL=""
if [ "$1" = new ]; then NEW_SCRIPT="▲ НОВАЯ ВЕРСИЯ 1.10"; else NEW_SCRIPT="✔ 1.1 → 1.10, обновлён"; fi
TTY=$(stty -g); face; trap leave EXIT
after_update() { # the page after an update, with one container that is missing
  UPDATE=/run/update-$$; mkdir -p "$UPDATE"; date > "$UPDATE/before"; : > "$UPDATE/unseen"; echo libc6 > "$UPDATE/security"; echo "libc6 2.39-0ubuntu8.13" > "$UPDATE/packages"
  installed() { echo "libc6 2.39-0ubuntu8.14"; }; count() { NEWS="" STAGED=0 COUNT_FAULT=""; }; containers() { echo web; }
  WAS_KERNEL=6.18.69-x64v3-xanmod1 WAS_SSH=$(ssh_now) WAS_IPV6=$(ipv6_now) WAS_FIREWALL="▲ выключен" WAS_SETTINGS=$(settings_now) WAS_CONTAINERS=$'test\nweb'
  updated_page
}
refused_update() { refusal() { echo "Мало места: свободно 1,9 ГБ, нужно 2."; }; update_page; }
broken_update() { # and one that has ended before the restart
  UPDATE=/run/update-$$; mkdir -p "$UPDATE"; echo : > "$UPDATE/before"; echo "Перезагружать нельзя: порт SSH был 12340, а теперь 22." > "$UPDATE/fault"; printf '%s\n' "закончена прошлая установка" "пакеты установлены" > "$UPDATE/done"
  update_left
}
long_update() { # 200 packages. SLOW: how long the check takes
  look() {
    sleep "${SLOW:-0}"; OLD="" OLD_NUMBERS="" STAGED=3 SILENT="" HELD="" BLOCKED="" COUNT_FAULT="" NEW_KERNEL=6.18.71-x64v3-xanmod1
    NEWS="Ядро|linux-image-6.18.71-x64v3-xanmod1||6.18.71-x64v3-xanmod1-0~20261225.g1a2b3c4|"$'\n'$(for i in {001..200}; do echo "Остальное|package-$i|2.39-0ubuntu8.13|2.39-0ubuntu8.14|"; done)
  }
  update_page
}
long_list() { details "Обновлённые пакеты" "$(for i in {01..83}; do echo "Пакеты|package-$i|2.39-0ubuntu8.13|2.39-0ubuntu8.14|"; done; echo "Ядро|linux-image||6.18.71-x64v3-xanmod1-0~20261215.gabcdef0|")"; }
"${@:2}"
DEMO
mkdir -p "$STATE/2026-12-30_14-20-00" "${ADDRESSES%/*}" "${RULES%/*}"; ln -s "$STATE/2026-12-30_14-20-00" "$STATE/last"
printf '%s\n' 'ITEMS="ssh ipv6 firewall settings kernel"' PORT=12340 OLD_PORT=22 KERNEL=6.18.60-x64v3-xanmod1 BOOT=another > "$STATE/last/run.conf"
printf '%s\n' '198.51.100.7 Вход по SSH 30.12.2026' '192.0.2.10 Панель, Германия' '192.0.2.11 Сервер server-1, собственный адрес' '192.0.2.12' '203.0.113.20 server 3' > "$ADDRESSES"
echo "SSH|Порт|22|12340|" > "$STATE/last/plan"
printf '%s\n' '30.12.2026 14:05  = ✔ Обновить сервер: обновлено 59, сервер перезагрузился' '30.12.2026 14:20  = ✔ Безопасность, Оптимизация: оставлено' '30.12.2026 14:41  = ✘ Docker: Docker не ставится.' > /run/demo-journal; touch /run/demo-log
touch "$RULES"

# ---------- the pages ----------

screen() { tmux -S "$BASE/tmux-$SIZE${PLAIN:+-plain}" "$@" 2> /dev/null; }
another() { # waits until there is something else than $plain, and nothing more is added: the page before can have the same last line, and the computers of GitHub are slow
  local i now=$plain
  for i in {1..100}; do plain=$(screen capture-pane -p); [ "$plain" = "$now" ] || break; sleep 0.1; done
  for i in {1..50}; do now=$plain; sleep 0.3; plain=$(screen capture-pane -p); [ "$plain" != "$now" ] || break; done
}
listening() { # does anybody read the keyboard? A menu hides the cursor, and a question stands in the line of the cursor. A key from before that gets lost
  local shown row
  read -r shown row < <(screen display-message -p '#{cursor_flag} #{cursor_y}')
  [ "$shown" = 0 ] || [[ $(screen capture-pane -p -S "$row" -E "$row") == *"]:"* ]]
}
show() { # <name> <last line of the page> <server> <function> [keys that lead to it ...]: draws it, keeps it with its colours, looks at it
  local name=$1 last=$2 key plain i lines colours
  screen -f /dev/null new-session -d -s t -x "${SIZE%x*}" -y "${SIZE#*x}" "TERM=xterm-256color $PLAIN bash $BASE/demo.sh $3 $4; sleep 60"
  plain=""
  for key in "${@:5}"; do
    another
    for i in {1..100}; do ! listening || break; sleep 0.1; done
    screen send-keys "$key"
  done
  another
  for i in {1..3}; do [[ $plain != *"$last"* ]] || break; another; done
  colours=$(screen capture-pane -e -p)
  screen kill-server
  sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' <<< "$colours" > "$SHOTS/$SIZE${PLAIN:+-plain}-$name.ansi"
  contains "$SIZE${PLAIN:+ without colours}: $name" "$plain" "$last"
  lines=$(grep -c '^│.*│$' <<< "$plain")
  [[ $name == *-sites || $SIZE == 40x16 ]] || same "$SIZE${PLAIN:+ without colours}: $name: one whole frame" "1 1 $(grep -c '│' <<< "$plain")" "$(grep -c '^╭─*╮$' <<< "$plain") $(grep -c '^╰─*╯$' <<< "$plain") $lines"
  lacks "$SIZE${PLAIN:+ without colours}: $name: no error between the lines" "$plain" ": line "
  if [ -n "$PLAIN" ]; then lacks "$SIZE without colours: $name: really none" "$colours" $'\e[3'; fi
}
pages() { # <size> [variable]: side by side with the others
  SIZE=$1 PLAIN=${2:-}
  show 01-main-new-server "0. Выход" new main_page
  show 02-main-finished-server "0. Выход" ready main_page
  show 03-security "применить" new "apply security" a
  show 04-optimization "применить" new "apply optimization" a
  show 05-before-the-restart-one-part "0. Отмена" new "apply security" a Enter 12340 Enter Enter
  show 06-before-the-restart-both-parts "0. Отмена" new "apply security" a Enter 12340 Enter Enter 2 Enter a Enter Enter
  show 07-before-the-restart-kernel-alone "0. Отмена" new "apply optimization" 2 Space Enter Enter
  show 08-after-the-restart "2. Вернуть" ready confirm_page
  show 09-docker "0. Назад" new docker_page
  show 10-self-steal "0. Назад" new site_page
  show 11-psiphon-warp "0. Назад" ready second_exit
  show 12-white-list "0. Назад" ready list_page
  show 13-counters "IPv6" ready counters_page
  show 14-changes-security "0. Назад" new "apply security" a Enter 12340 Enter
  show 15-changes-optimization "0. Назад" new "apply optimization" a Enter
  show 16-every-setting "0. Назад" new "apply optimization" a Enter 2 Enter
  show 17-update "0. Назад" ready update_page
  show 18-update-not-possible "0. Назад" ready refused_update
  show 19-after-the-update "2. Показать" ready after_update
  show 20-update-not-finished "0. В меню" ready broken_update
  show 21-journal "0. Назад" ready journal_page
  show 22-self-steal-ready "0. Назад" ready site_page
  show 23-self-steal-own-stopped "0. Назад" ready stopped_site
  show 24-self-steal-sites "0. Назад" ready site_page Enter
  show 25-self-steal-wrong-domain "2. Всё равно" ready wrong_domain 2 Enter new.example Enter
}
walk() { # <size>: a list that is longer than the window, page by page: each has its title and entries, and nothing is lost between them
  local page=0 faults="" plain="" body seen=""
  SIZE=$1 PLAIN=""
  screen -f /dev/null new-session -d -s t -x "${SIZE%x*}" -y "${SIZE#*x}" "TERM=xterm-256color bash $BASE/demo.sh ready long_list; echo ENDED; sleep 60"
  while another; [[ $plain != *ENDED* ]] && [ $((page += 1)) -lt 40 ]; do
    body=$(grep -oE 'package-[0-9]+|linux-image' <<< "$plain") seen+=$body$'\n'
    if [[ $plain != *"Обновлённые пакеты"* || $plain != *╭* || -z $body ]]; then faults+=" $page"; fi
    screen send-keys Enter
  done
  screen kill-server
  same "$SIZE: a list longer than the window: every page has its title and entries" "" "$faults"
  same "$SIZE: ... and every entry is on one of them, once" "$(printf 'package-%s\n' {01..83}; echo linux-image)" "$(grep . <<< "$seen")"
}
long() { # <size, one that no other test has>: the page of the update with 200 packages. Its end is on the screen, the rest is above it
  local plain="" all
  SIZE=$1 PLAIN=""
  screen -f /dev/null new-session -d -s t -x "${SIZE%x*}" -y "${SIZE#*x}" "TERM=xterm-256color bash $BASE/demo.sh ready long_update; sleep 60"
  while another; [[ $plain != *"0. Назад"* ]]; do [ $((SECONDS - BEGAN)) -lt 60 ] || break; done
  all=$(screen capture-pane -p -S -)
  screen kill-server
  contains "$SIZE: an update of 200 packages: the button is on the screen" "$plain" "▸  1. Обновить и перезагрузить"
  contains "$SIZE: ... the way back too" "$plain" "0. Назад"
  same "$SIZE: ... every package stands above it, once" "$(printf 'package-%s\n' {001..200})" "$(grep -oE 'package-[0-9]+' <<< "$all")"
  same "$SIZE: ... in one whole frame" "1 1 $(grep -c '│' <<< "$all")" "$(grep -c '^╭─*╮$' <<< "$all") $(grep -c '^╰─*╯$' <<< "$all") $(grep -c '^│.*│$' <<< "$all")"
}
early() { # <how many>: Enter, typed while the page still asks the sources
  local plain="" i
  SIZE=90x3$1 PLAIN=""
  screen -f /dev/null new-session -d -s t -x 90 -y 30 "SLOW=3 TERM=xterm-256color bash $BASE/demo.sh ready long_update; echo ENDED; sleep 60"
  while another; [[ $plain != *"Смотрю, что можно обновить"* ]]; do [ $((SECONDS - BEGAN)) -lt 60 ] || break; done
  for ((i = 0; i < $1; i++)); do screen send-keys Enter; sleep 0.2; done
  while another; [[ $plain != *"0. Назад"* ]]; do [ $((SECONDS - BEGAN)) -lt 60 ] || break; done
  contains "Enter during the check ($1): the page waits for an answer" "$plain" "▸  1. Обновить и перезагрузить"
  lacks "... and nothing has begun" "$(screen capture-pane -p -S -)" "Обновление не началось"
  screen kill-server
}
BEGAN=$SECONDS
for size in 80x24 60x24 45x28; do long $size > "$BASE/long-$size" & done
for times in 1 2; do early $times > "$BASE/long-early-$times" & done
for size in 100x24 100x50 45x30; do walk $size > "$BASE/walk-$size" & done
for size in 100x40 80x40 60x50; do pages $size > "$BASE/$size" & done
(SIZE=80x30 PLAIN=""; show 01-main-new-server "потом Enter" new main_page) > "$BASE/80x30" & # a low window: still from the frame to the last line
(SIZE=40x16 PLAIN=""; show 24-self-steal-sites "0. Назад" ready site_page Enter; show 02-main-finished-server "потом Enter" ready main_page) > "$BASE/40x16" & # the lowest window: the longest list still fits
pages 45x60 > "$BASE/45x60" & # a phone
pages 60x50 NO_COLOR=1 > "$BASE/plain" &
wait
cat "$BASE"/{100x40,80x40,60x50,45x60,80x30,40x16,plain,walk-*,long-*} | tee "$BASE/all"
while IFS='|' read -r page text; do contains "$page says what will be installed: $text" "$(cat "$SHOTS/80x40-$page.ansi")" "$text"; done <<'EOF' | tee -a "$BASE/all"
09-docker|/etc/docker/daemon.json
10-self-steal|/opt/caddy
11-psiphon-warp|с правами root
11-psiphon-warp|у Cloudflare
EOF
contains "40x16: the list of sites begins with its first line" "$(cat "$SHOTS/40x16-24-self-steal-sites.ansi")" "Случайный" | tee -a "$BASE/all"
colour() { grep -F '10. Обновить скрипт' "$SHOTS/80x40-$1.ansi" | grep -c $'\e\\[33m'; } # <page>: is item 10 yellow?
same "item 10 is yellow only as long as there is a new version" "1 0" "$(colour 01-main-new-server) $(colour 02-main-finished-server)" | tee -a "$BASE/all"
contains "40x16: the main page has both numbers after the update of the script" "$(cat "$SHOTS/40x16-02-main-finished-server.ansi")" "1.1 → 1.10" | tee -a "$BASE/all"
same "every size was drawn up to the last page" 5 "$(grep -c '25-self-steal-wrong-domain: no error' "$BASE/all")" | tee -a "$BASE/all"
PASSED=$(grep -c ^PASS "$BASE/all") FAILED=$(grep -c ^FAIL "$BASE/all")
summary pages
