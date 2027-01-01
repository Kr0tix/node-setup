#!/usr/bin/env bash
# The menu in a real terminal (tmux), from the first page to the undo. See server.sh
#   tests/menu.sh [folder for the pictures of the pages] [plain]     plain: only the menu without a frame, for narrow windows
# shellcheck disable=SC1091,SC2016,SC2034 # sourced files; texts for other shells; variables for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"
SHOTS=$(realpath -m "${1:-/tmp/node-setup-screens}")
mkdir -p "$SHOTS"

server plain
export SSH_CONNECTION="198.51.100.7 50000 192.0.2.10 22" EDITOR=true TERM=xterm-256color
unset SUDO_USER # "sudo tests/run.sh" sets it, and the pages name this user
TURN=0
screen() { tmux -S "$BASE/tmux$TURN" "$@" 2> /dev/null; }
start() { # [columns]: a tmux of its own each time, because the old one is still ending and would take a new window with it. The menu in it holds its lock until then
  screen kill-server; flock -w 10 /run/node-setup.lock true
  TURN=$((TURN + 1)); screen -f /dev/null new-session -d -s t -x "${1:-100}" -y 40 "bash -c 'node-setup; echo ENDED \$?; sleep 60'"
}
see() { # <text>: waits until it stands on the screen
  local _
  for _ in {1..60}; do SCREEN=$(screen capture-pane -p); [[ $SCREEN != *"$1"* ]] || return 0; sleep 0.25; done
  return 1
}
keys() { sleep 0.3; screen send-keys "$@"; }
if [ "${2:-}" = plain ]; then # a window too narrow for the frame, as on a phone. Whatever is pasted there by mistake, line by line
  command -v tmux > /dev/null || { echo "SKIP  tmux is not installed here"; summary menu-plain; exit; }
  chosen() { sed -n 's/^.\{16\}  Выбор: //p' /var/log/node-setup.journal | paste -sd ' '; }
  start 38; see "Выбери:"
  while IFS= read -r line; do keys -l "$line"; keys Enter; sleep 0.5; done < <(leak; printf '%s\n' "2001:db8:77::1" "secret.example" "1 2" "")
  see "Выбери:"; same "plain menu: something is pasted: none of it counts" "" "$(chosen)"
  keys 2 Enter; see "Номер = галочка"; keys -l "planted.example"; keys Enter; sleep 0.5; keys 1 Enter; see "[✔] 1. SSH"; keys 0 Enter; sleep 0.5
  same "plain menu: ... a choice is noted by the words of its line" "Безопасность Назад" "$(chosen)"
  keys 9 Enter; see "0. Назад"; keys 2 Enter; see "Нажми Enter"; keys Enter; sleep 0.5; keys 9 Enter; sleep 0.5; keys 1 Enter; sleep 0.5; see "Нажми Enter"
  sed 's/[^ ]*-microsoft[^ ]*//' /root/node-setup-report.txt > "$BASE/file"; screen capture-pane -pJ -S -300 | tac | sed '/^node-setup [0-9.]* (/q' | sed 's/[^ ]*-microsoft[^ ]*//' > "$BASE/shown"
  for file in file shown; do contains "plain menu: the report is made ($file)" "$(cat "$BASE/$file")" "Выбор: Безопасность"; same "plain menu: ... nothing private in it" "" "$(leaked "$BASE/$file")"; done
  screen kill-server; summary menu-plain; exit
fi
N=$(wanted | wc -l) NEW=6.18.60-x64v3-xanmod1
if command -v tmux > /dev/null; then
  start
  if see "0. Выход"; then ok "menu: the main page opens"; else bad "menu: the main page opens" "$SCREEN"; fi
  echo "$SCREEN" > "$SHOTS/1-main.txt"
  for item in "1. Обновить сервер" "2. Безопасность" "3. Оптимизация" "4. Docker" "5. Self-steal" "6. Psiphon / WARP" "7. Вайт-лист" "8. Что отброшено" "9. Журнал" "10. Обновить скрипт"; do contains "menu: ... with the item $item" "$SCREEN" "$item"; done
  same "menu: ... and empty lines in front of the last two" "3" "$(sed -n '/9\. Журнал/,/10\. Обновить/p' <<< "$SCREEN" | grep -c '^ *$')"
  keys 1; sleep 0.5; keys 0; sleep 0.5; see "0. Выход"; contains "menu: 1 and 0 lead to item 10" "$SCREEN" "▸ 10. Обновить скрипт"
  keys 0; sleep 0.5; see "0. Выход"; contains "menu: ... another 0 is the exit" "$SCREEN" "▸  0. Выход"
  keys 1; keys Down; keys 0; sleep 0.5; see "0. Выход"; contains "menu: ... and so it is after an arrow" "$SCREEN" "▸  0. Выход"
  keys 10; sleep 0.5; see "0. Выход"; contains "menu: ... typed at once: item 10 again" "$SCREEN" "▸ 10. Обновить скрипт"
  keys 2

  # security, joined by optimization
  keys Enter
  check "menu: Enter opens security" see "Закрывает сервер"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/2-security.txt"
  same "menu: nothing is ticked at first" 3 "$(grep -c '\[ \]' <<< "$SCREEN")"
  lacks "menu: ... and optimization is not on this page" "$SCREEN" "настройки и подкачка"
  keys Enter; sleep 0.5; see "0. Назад"
  contains "menu: Enter without a tick does nothing, and it says what is missing" "$SCREEN" "Сначала поставь галочку: Пробел или A"
  keys 4; keys Enter; sleep 0.5; see "0. Назад"
  contains "menu: ... on the line 'apply' too" "$SCREEN" "▸      4. Применить"
  contains "menu: ... with the same words" "$SCREEN" "Сначала поставь галочку: Пробел или A"
  keys -l "a13"; sleep 0.8; see "0. Назад"
  same "menu: something is pasted into it: none of that counts" 3 "$(grep -c '\[ \]' <<< "$SCREEN")"
  keys 1; keys Space; keys Down; keys Down; keys Space; sleep 0.5; see "0. Назад"
  lacks "menu: ... they go away with the next key" "$SCREEN" "Сначала поставь"
  contains "menu: Space ticks item 1" "$SCREEN" "[✔] 1. SSH"
  contains "menu: arrows and Space tick item 3" "$SCREEN" "[✔] 3. Firewall (nftables)"
  contains "menu: item 2 stays empty" "$SCREEN" "[ ] 2. Выключить IPv6"
  keys Space; sleep 0.5; see "0. Назад"; contains "menu: Space again takes the tick away" "$SCREEN" "[ ] 3. Firewall (nftables)"
  keys "ф"; sleep 0.5; see "0. Назад"; same "menu: A on a Russian keyboard ticks all" 3 "$(grep -c '\[✔\]' <<< "$SCREEN")"
  keys 2; keys Space; sleep 0.5; see "0. Назад"; same "menu: a number moves the cursor, one tick is gone" 2 "$(grep -c '\[✔\]' <<< "$SCREEN")"
  echo "$SCREEN" > "$SHOTS/2-security-ticked.txt"
  keys 4; keys Enter
  check "menu: it asks for the port" see "Порт SSH [22]"
  keys 123456 Enter; keys "порт" Enter; sleep 0.5; see "Порт SSH"
  same "menu: ... something that is no port is asked again, without a text" "3 of 3" "$(grep -c 'Порт SSH \[22\]' <<< "$SCREEN") of $(sed -n '/Порт SSH/,$p' <<< "$SCREEN" | grep -c .)"
  keys 12340 Enter
  if see "Что изменится"; then ok "menu: a page with everything that will change"; else bad "menu: a page with everything that will change" "$SCREEN"; fi
  see "0. Назад"; echo "$SCREEN" > "$SHOTS/2-security-changes.txt"
  contains "menu: ... with old and new port" "$SCREEN" "22 → 12340"
  lacks "menu: ... and only what was ticked" "$SCREEN" "Адреса IPv6"
  keys 0 Enter; check "menu: ... 'back' leads to the ticks, which are still there" see "[✔] 1. SSH"
  see "0. Назад"; keys Enter; see "Порт SSH"; keys 12340 Enter; see "Что изменится"; see "0. Назад"; keys Enter
  if see "Перезагрузить сейчас"; then ok "menu: the page before the restart"; else bad "menu: the page before the restart" "$SCREEN"; fi
  see "0. Отмена"; echo "$SCREEN" > "$SHOTS/3-before-restart-security.txt"
  contains "menu: ... names old and new port" "$SCREEN" "порт 22 → 12340"
  contains "menu: ... how to log in again" "$SCREEN" "ssh -p 12340 root@192.0.2.10"
  contains "menu: ... that Termius needs the new port" "$SCREEN" "Termius: поменяй порт"
  contains "menu: ... and that the old one stays open at the provider" "$(tr -s '\n ' ' ' <<< "$SCREEN")" "Старый порт 22 там не закрывай"
  lacks "menu: ... and nothing of optimization" "$SCREEN" "Настройки"
  contains "menu: ... but offers to add it, under the cursor" "$SCREEN" "▸  2. Добавить оптимизацию"
  keys Enter
  check "menu: that opens optimization" see "$N настройки и подкачка"; see "0. Назад"
  keys 0 Enter; check "menu: 'back' leads to the restart page again" see "Готово к перезагрузке"; see "0. Отмена"
  contains "menu: ... with security still on it" "$SCREEN" "порт 22 → 12340"
  keys Enter; see "$N настройки и подкачка"; see "0. Назад"; keys 1; keys Space; keys Enter
  see "Настройки ядра: изменится"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/3-changes-both.txt"
  contains "menu: added: the page of changes has both parts, with the new port" "$SCREEN" "22 → 12340"
  keys 2; keys Enter; check "menu: ... every setting on request" see "tcp_congestion_control"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/3-every-setting.txt"
  keys 0 Enter; see "Настройки ядра: изменится"; see "0. Назад"; keys 1; keys Enter
  see "$N значения"; see "0. Отмена"; echo "$SCREEN" > "$SHOTS/3-before-restart-both.txt"
  contains "menu: added: both parts are on one page" "$SCREEN" "порт 22 → 12340"
  contains "menu: ... the settings too" "$SCREEN" "$N значения, подкачка уже работает"
  lacks "menu: ... and nothing more is offered" "$SCREEN" "Добавить"
  same "menu: until here nothing is changed" "" "$(find /etc/ssh/sshd_config.d /var/backups/node-setup "$SYSCTL_FILE" -mindepth 0 -type f 2> /dev/null)"
  : > "$CALLS"
  keys Enter
  if see "ENDED 0"; then ok "menu: it restarts and ends"; else bad "menu: it restarts and ends" "$SCREEN"; fi
  same "menu: the timer comes first, the restart last" "systemctl enable --now node-setup-undo.timer systemctl reboot" "$(grep -E 'timer|reboot' "$CALLS" | grep -v is-active | sed -n '1p;$p' | paste -sd ' ')"
  same "menu: ... before the first service of the settings" "systemctl enable --now node-setup-undo.timer" "$(grep -m1 ' enable ' "$CALLS")"
  same "menu: ... one restart for both" 1 "$(grep -c 'systemctl reboot' "$CALLS")"
  same "menu: ... and both are written" "12340 $((N - 1)) 1" "$(sshd_says port) $(grep -c ' = ' "$SYSCTL_FILE") $(grep -c '1080.*12340' "$PORTS_FILE")"
  start
  check "menu: after the restart only the question whether to keep" see "НЕ ПОДТВЕРЖДЕНО"; see "2. Вернуть"; echo "$SCREEN" > "$SHOTS/4-not-confirmed-with-faults.txt"
  lacks "menu: with faults it does not offer to keep" "$SCREEN" "Оставить всё"
  contains "menu: ... it says why" "$SCREEN" "✘ ты вошёл не по SSH через порт 12340"
  contains "menu: ... one question for both parts" "$SCREEN" "│ Настройки"
  contains "menu: ... settings that are not in effect only get a ▲" "$SCREEN" "▲ не действует: net."
  same "menu: ... and a long fault stays inside the frame" "$(grep -c '│' <<< "$SCREEN")" "$(grep -c '^│.*│$' <<< "$SCREEN")"
  keys 3; keys Enter; check "menu: ... and in detail what is in effect and what is not" see "Что действует"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/4-in-detail.txt"
  contains "menu: ... with old and new value where it is" "$SCREEN" "✔ Порт  22 → 12340"
  keys 0 Enter; see "2. Вернуть"
  : > "$CALLS"
  keys 2 Enter
  check "menu: 'go back' ends the menu" see "ENDED 0"
  contains "menu: ... and starts the undo" "$(cat "$CALLS")" "systemctl start --no-block node-setup-undo.service"
  (JOURNAL=/var/log/node-setup.journal; undo) # the same journal as the menu

  # optimization alone, and a cancel
  start
  check "menu: after an undo the main page says so" see "не подтверждены"; see "0. Выход"; echo "$SCREEN" > "$SHOTS/5-after-undo.txt"
  keys 3; keys Enter; check "menu: optimization alone" see "$N настройки и подкачка"; see "0. Назад"
  lacks "menu: ... without security on this page" "$SCREEN" "Выключить IPv6"
  keys Space; keys Enter; see "Что изменится"; see "0. Назад"; keys Enter; see "0. Отмена"; echo "$SCREEN" > "$SHOTS/6-before-restart-optimization.txt"
  contains "menu: ... its page before the restart" "$SCREEN" "$N значения"
  contains "menu: ... the port of now stays" "$SCREEN" "войди через тот же порт 22"
  contains "menu: ... and it offers to add security" "$SCREEN" "▸  2. Добавить безопасность"
  keys 0 Enter; check "menu: 'cancel' leads to the main page" see "0. Выход"
  check "menu: ... and nothing is written" test ! -e "$SYSCTL_FILE"
  keys 7; keys Enter; check "menu: the white list" see "Это твои адреса"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/7-white-list.txt"
  keys 0 Enter; see "0. Выход"; keys 9; keys Enter; check "menu: the journal" see "Что скрипт делал"; see "0. Назад"; echo "$SCREEN" > "$SHOTS/7-journal.txt"
  contains "menu: ... with the last actions" "$SCREEN" "✔ Безопасность, Оптимизация: записано, перезагрузка"
  contains "menu: ... also the way back" "$SCREEN" "▲ Изменения не подтверждены"
  keys 2; keys Enter; check "menu: ... the report as a file" see "Файл: /root/node-setup-report.txt"
  same "menu: ... readable for its owner only" "600 root" "$(stat -c '%a %U' /root/node-setup-report.txt)"

  # the new kernel alone: it is installed already, on an earlier visit
  server plain; touch /boot/{vmlinuz,initrd.img}-"$NEW"; mkdir -p "$LIB"; echo $NEW > "$KERNEL_OK"; kernel_first
  printf '#!/bin/sh\n[ "$1" = -m ] && echo x86_64 || echo 6.8.0-90-generic\n' > "$BASE/bin/uname"; chmod +x "$BASE/bin/uname"
  : > "$CALLS"; start
  check "menu: a new kernel that waits is named on the main page" see "▲ установлено, ждёт перезагрузки"; see "0. Выход"
  keys 3; keys Enter; see "0. Назад"; keys 2; keys Space; keys Enter; see "Что изменится"; see "0. Назад"; keys Enter; see "0. Отмена"; echo "$SCREEN" > "$SHOTS/8-before-restart-kernel.txt"
  contains "menu: the kernel alone: its own page before the restart" "$SCREEN" "Подтверждать ничего не нужно"
  contains "menu: ... with both versions" "$SCREEN" "6.8.0-90-generic → $NEW"
  keys 1; keys Enter; see "ENDED 0"
  same "menu: ... a restart without a timer" "systemctl reboot, 0 runs" "$(grep -E 'node-setup-undo|reboot' "$CALLS" | grep -v is-active), $(find "$STATE" -name run.conf | wc -l) runs"
  touch "$CALLS.no-reboot"; start
  see "0. Выход"; keys 3; keys Enter; see "0. Назад"; keys 2; keys Space; keys Enter; see "Что изменится"; see "0. Назад"; keys Enter; see "0. Отмена"; keys 1; keys Enter
  check "menu: the server refuses the restart: the menu ends with an error" see "ENDED 1"
  contains "menu: ... and says what to do" "$(tr -s '\n ' ' ' <<< "$SCREEN")" "Подожди пару минут и набери reboot."
  rm "$CALLS.no-reboot"

  # after the restart: the start is not finished yet. Then the window is closed while "keep" switches the timer off
  PORT=22 OLD_PORT=22 IPV4="" KERNEL=$NEW; run_once settings
  sed -i 's/^BOOT=.*/BOOT=another/' "$STATE/last/run.conf"
  touch "$CALLS.starting"; start
  check "menu: the server is still starting: it says what it waits for" see "▲ ждёт node-setup-tune.service"; see "2. Вернуть"
  lacks "menu: ... and does not offer to keep yet" "$SCREEN" "Оставить всё"
  rm "$CALLS.starting"; touch "$CALLS.slow"; keys 1; keys Enter
  check "menu: ... checked again, when it has ended: now it offers to keep" see "Оставить всё"; see "2. Вернуть"
  contains "menu: ... an old kernel that runs gets a ▲" "$SCREEN" "▲ работает старое, 6.8.0-90-generic"
  keys Enter
  for _ in {1..40}; do [ ! -e "$CALLS.stopping" ] || break; sleep 0.1; done
  screen kill-server; sleep 3
  same "menu: the window closes during 'keep': it is finished all the same" "kept, no timer" "$([ -e "$STATE/last/kept" ] && echo kept), $(if pending; then echo "the timer still runs"; else echo "no timer"; fi)"
  rm -f "$CALLS".{slow,stopping,starting} "$BASE/bin/uname"

  # sshd does not accept its own files: the menu stays open and says so, and it begins nothing that ends with a restart
  server plain; echo "Port abc" > /etc/ssh/sshd_config.d/00-x.conf; : > "$CALLS"; start
  check "menu: sshd -T fails: the main page says it" see "✘ не принимает свои настройки"
  for item in 2 3; do
    see "0. Выход"; keys $item; keys Enter; check "menu: ... item $item refuses, with the command that shows the line" see "покажет команда: sshd -t"; keys Enter
  done
  check "menu: ... and the main page is there again" see "0. Выход"; keys 0; keys Enter; check "menu: ... with an ordinary end" see "ENDED 0"
  same "menu: ... nothing was begun" "" "$(grep -E 'reboot|undo' "$CALLS" | grep -v is-active)"
  # the same while a run waits to be kept, here one without SSH: its undo has the files of SSH too
  rm /etc/ssh/sshd_config.d/00-x.conf; own=/etc/ssh/sshd_config.d/50-own.conf; echo "PasswordAuthentication yes" > $own
  PORT=22 OLD_PORT=22 IPV4="" KERNEL=""; run_once settings; sed -i 's/^BOOT=.*/BOOT=another/' "$STATE/last/run.conf"; echo "Port abc" > $own
  SSH_CONNECTION="198.51.100.7 5 192.0.2.10 2022" start; check "menu: ... not confirmed, and the login is not over this port: that is said first" see "✘ ты вошёл не по SSH"
  see "2. Вернуть"; lacks "menu: ... nothing to keep" "$SCREEN" "Оставить всё"
  start; check "menu: ... with the right login: ✘ for SSH" see "✘ не принимает свои настройки"
  see "2. Вернуть"; lacks "menu: ... it cannot be kept, only taken back" "$SCREEN" "Оставить всё"
  echo "PasswordAuthentication yes" > $own; keys 1 Enter; check "menu: ... repaired: now it can" see "1. Оставить всё"
  echo "Port abc" > $own; (JOURNAL=/var/log/node-setup.journal; undo) > /dev/null
  same "menu: ... the undo brings back the file that SSH accepts" "PasswordAuthentication yes 22" "$(cat $own) $(sshd_says port)"
  screen kill-server; server plain

  # the other items, and a menu that did not come to its end
  start; see "0. Выход"
  printf '#!/bin/sh\n' > "$BASE/bin/apt-get"; printf '#!/bin/sh\necho "ii |bash"\n' > "$BASE/bin/dpkg-query"; chmod +x "$BASE"/bin/{apt-get,dpkg-query} # nothing waits. The real one would write into the cache of this computer
  for item in "1 Обновить сервер" "4 Docker" "5 Self-steal" "6 Psiphon / WARP"; do
    keys "${item%% *}"; keys Enter; see "0. Назад"; contains "menu: item $item opens" "$SCREEN" "${item#* }  v$VERSION"
    keys 0 Enter; see "0. Выход"
  done
  keys 8; keys Enter; check "menu: the counters say that the firewall is off" see "считать нечего"; keys Enter; see "0. Выход"
  same "menu: ... the journal has each of them" "Обновить сервер Назад Docker Назад Self-steal Назад Psiphon / WARP Назад Что отброшено" "$(sed -n 's/^.\{16\}  Выбор: //p' /var/log/node-setup.journal | tail -n 9 | paste -sd ' ')"
  pkill -KILL -P "$(screen list-panes -F '#{pane_pid}')"
  start; see "0. Выход"
  contains "menu: broken off: the next one notes it" "$(tail -n 2 /var/log/node-setup.journal)" "прошлый запуск оборвался"
  keys 0 Enter; see "ENDED 0"; start; see "0. Выход"
  lacks "menu: ... but not after an ordinary end" "$(tail -n 2 /var/log/node-setup.journal)" "прошлый запуск оборвался"
  same "menu: nothing private in journal and report" "" "$(cat /var/log/node-setup.journal /root/node-setup-report.txt | sed 's/[^ ]*-microsoft[^ ]*//' > "$BASE/both"; leaked "$BASE/both")"

  # ---------- a new version of the script ----------
  up=$BASE/github; mkdir "$up"; export NODE_SETUP_SOURCE=file://$up
  offer() { sed "s/^VERSION=.*/VERSION=$1/" "$HERE/../node-setup.sh" > "$up/node-setup.sh"; }
  keys 0 Enter; see "ENDED 0" # the menu from above ends first. Ended by "start", it could still write its last line into the empty journal
  offer 99.1; echo "$(< /var/log/node-setup.journal)" > "$BASE/journal-before"; : > /var/log/node-setup.journal; start
  check "new version: the main page names it beside item 10" see "▲ НОВАЯ ВЕРСИЯ 99.1"; echo "$SCREEN" > "$SHOTS/9-new-version.txt"
  keys 10 Enter
  check "new version: item 10 opens it, nothing has to be typed" see "✔ $VERSION → 99.1, обновлён"; echo "$SCREEN" > "$SHOTS/9-updated.txt"
  contains "new version: ... with its number above" "$(head -n 3 <<< "$SCREEN")" "v99.1"
  back=$(screen capture-pane -p -S - | grep -A1 'Если новая версия не запустится' | tail -n 1)
  same "new version: ... the way back stood above it, as a line of its own" "mv -f /var/lib/node-setup/node-setup-$VERSION /usr/local/sbin/node-setup" "$back"
  same "new version: ... one menu has the lock" "Меню уже открыто в другом окне." "$(script -qec node-setup /dev/null < /dev/null | tr -d '\r')"
  keys 10 Enter; check "new version: ... once more: there is no newer one" see "✔ Новой версии нет, здесь 99.1."; keys Enter; see "0. Выход"; keys 0 Enter
  check "new version: ... an ordinary end" see "ENDED 0"
  same "new version: the journal: one menu closes, the next one opens" "Меню открыто: версия $VERSION Меню закрыто Меню открыто: версия 99.1 Меню закрыто" "$(grep -oE 'Меню (открыто: версия [0-9.]+|закрыто)|оборвался' /var/log/node-setup.journal | paste -sd ' ')"
  printf '#!/usr/bin/env bash\nVERSION=99.2\nexit 1\n# end of node-setup\n' > "$up/node-setup.sh"; start; see "НОВАЯ ВЕРСИЯ 99.2"; keys 10 Enter
  check "new version: it does not start" see "ENDED 1"
  bash -c "$(grep -A1 'Если новая версия не запустится' <<< "$SCREEN" | tail -n 1)"; start
  check "new version: ... the line on the screen brings back the one before" see "НОВАЯ ВЕРСИЯ 99.2"; contains "new version: ... and that one opens" "$SCREEN" "v99.1"

  # GitHub takes the question and never answers
  python3 -c 'import socket, sys
s = socket.create_server(("127.0.0.1", 8099)); s.settimeout(40); kept = []
while True: kept.append(s.accept())' 2> /dev/null & silent=$!
  for _ in {1..50}; do [ -z "$(ss -Hltn 'sport = :8099')" ] || break; sleep 0.1; done
  export NODE_SETUP_SOURCE=http://127.0.0.1:9; start; began=$(date +%s%N); see "0. Выход"; plain=$((($(date +%s%N) - began) / 1000000))
  contains "GitHub refuses: it says so" "$SCREEN" "не проверено, GitHub не ответил"
  export NODE_SETUP_SOURCE=http://127.0.0.1:8099; start; began=$(date +%s%N); see "0. Выход"; took=$((($(date +%s%N) - began) / 1000000))
  contains "GitHub is silent: it says so" "$SCREEN" "не проверено, GitHub не ответил"
  check "GitHub is silent: ... the page comes at most three seconds later ($plain and $took ms)" test $((took - plain)) -le 3000
  start; sleep 0.9; lacks "GitHub is silent: the page waits for it" "$(screen capture-pane -p)" "0. Выход"; began=$(date +%s%N); screen send-keys C-c
  check "GitHub is silent: ... Ctrl+C ends the menu at once" see "ENDED 130"; check "GitHub is silent: ... and its lock is free" flock -n /run/node-setup.lock true
  check "GitHub is silent: ... without the rest of the two seconds" test $((($(date +%s%N) - began) / 1000000)) -lt 900
  kill "$silent"; unset NODE_SETUP_SOURCE
  screen kill-server
else echo "SKIP  tmux is not installed here"; fi

summary menu
