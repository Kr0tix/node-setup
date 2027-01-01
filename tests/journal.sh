#!/usr/bin/env bash
# The journal and the report: nothing private gets in, whatever programs and files say. The lines that show that a program still runs. See server.sh
# The other tests let their stand-ins say the same private things and look into the journal at their end: see leak and leaked in lib.sh
#   tests/journal.sh
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2030,SC2031,SC2034,SC2317 # sourced files; short checks; texts for other shells; variables and stand-ins for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"
export LC_ALL=C.UTF-8
OS=ubuntu CODENAME=noble

# ---------- what may stand in the words of the journal ----------
# Every variable and function in a line that writes into it. A new one has to be looked at: can it hold an address, a name, a key? Then it goes to "show"

KNOWN='1 2 3 BLOCK CADDY COUNT_FAULT DOCKER_FILE G LIB LOG N NEWS NEW_TUNNEL OLD_NUMBERS REASON SESSION SITE_PORT STAGED UNDO UPDATE VERSION WAS_CONTAINERS WAS_FIREWALL WAS_IPV6 WAS_KERNEL WAS_SETTINGS WAS_SSH
acme_cause() code date() ends failed fault file firewall_fault() firewall_now() if() ipv6_fault() ipv6_now() item items_named() kind last left listed() minutes_left() missing n name new old path refused safe script_sum() settings_now() ssh_fault() ssh_now()
steps swap_now() text title tunnel_version() uname() unfinished() version wc()'
same "every value that can get into the journal is one that has been looked at" "" "$(python3 "$HERE/journal-words.py" "$PROGRAM" | grep -vxF "$(tr ' ' '\n' <<< "$KNOWN")" | paste -sd ' ')"
journal() { cut -c 19- "$JOURNAL" | sed -E 's/, [0-9]+ с(,|$)/, N с\1/'; } # without the time, and without how long a program ran

# ---------- programs that say private things ----------

talks() { leak; leak >&2; return "$1"; }
FACE=""; quiet talks 0; quiet talks 1 "192.0.2.77" start secret-box
same "a program that says private things: the journal has only its name and how it ended" "    talks: ок, N с|    talks start: код 1, N с, сайт не отвечает" "$(journal | paste -sd '|')"
same "... the log on the server has all of it" 4 "$(grep -c hunter7 "$LOG")"
while IFS= read -r line; do note "$line"; done < <(leak | grep -E '([0-9]{1,3}\.){3}')
note "адрес ${G}192.0.2.7$N"; note "192.0.2.7"; note "вход с 192.0.2.7."; note "Пакет x: 1 → 2 192.0.2.7"; note "[192.0.2.7]:443"
same "the last barrier: no line with something like an address, even if the script itself wants to write it" 8 "$(journal | grep -c '^строка не записана')"
note "Пакет openssl: 3.0.13.1 → 3.0.13.2"; note "ядро 6.18.71-x64v3-xanmod1"; note $'\e[32mзелёное\e[0m\nв две строки'
same "... versions stay, colours and line ends go" "Пакет openssl: 3.0.13.1 → 3.0.13.2|ядро 6.18.71-x64v3-xanmod1|зелёное в две строки" "$(journal | tail -n 3 | paste -sd '|')"

# ---------- why something has failed ----------

because() { : > "$LOG"; echo "$1" >> "$LOG"; why 0; } # <what a program has said>
while IFS='|' read -r expected said; do same "reason: $said" "$expected" "$(because "$said")"; done <<'END'
на диске нет места|tar: x: Cannot write: No space left on device
не хватило памяти|dpkg-deb: error: fork: Cannot allocate memory
занято другой установкой|E: Could not get lock /var/lib/dpkg/lock-frontend. It is held by process 1234 (unattended-upgr)
занято другой установкой|dpkg: error: dpkg frontend lock was locked by another process with pid 1234
подпись не сходится|W: GPG error: The following signatures couldn't be verified because the public key is not available: NO_PUBKEY 0123
файл пришёл повреждённым|E: Failed to fetch http://secret.example/x.deb  Hash Sum mismatch
файл пришёл повреждённым|/tmp/key: FAILED
файла там нет, ошибка 404|E: Failed to fetch http://secret.example/x.deb  404  Not Found [IP: 192.0.2.77 80]
файла там нет, ошибка 404|curl: (22) The requested URL returned error: 404
имя сайта не находится (DNS)|curl: (6) Could not resolve host: secret.example
имя сайта не находится (DNS)|E: Failed to fetch http://secret.example/InRelease  Temporary failure resolving 'secret.example'
сайт не отвечает|curl: (28) Operation timed out after 45001 milliseconds
сайт не отвечает|E: Failed to fetch http://secret.example/InRelease  Could not connect to secret.example:80 (192.0.2.77), connection timed out
не настраивается пакет postfix|dpkg: error processing package postfix (--configure):
мешают зависимости пакетов|E: Unable to correct problems, you have held broken packages.
причина только в node-setup.log|something that nobody has thought of
END
echo "No space left on device" > "$LOG"; from=$(stat -c %s "$LOG"); echo "404  Not Found" >> "$LOG"
same "only the output of this program counts, not what stood in the log before" "файла там нет, ошибка 404" "$(why "$from")"

# ---------- the pages: every value with something private behind it ----------

server static
printf '%s\n' "192.0.2.77 secret-box" "198.51.100.77 friend, planted" > "$ADDRESSES"
hostname() { echo secret-host; }
ip() { case "$*" in *-6*) echo "2: eth0 inet6 2001:db8:77::1/64 scope global" ;; *) echo "2: eth0 inet 192.0.2.77/24 scope global" ;; esac; }
ss() { printf '%s\n' 'LISTEN 0 128 192.0.2.77:22 0.0.0.0:* users:(("sshd",pid=1,fd=3))'; }
docker() { leak; [ "$1" != ps ] || echo secret-box; }
uname() { if [ "$1" = -r ]; then echo 6.8.0-90-generic; else echo x86_64; fi; }
memory() { echo 2097152; }; swapon() { :; }
IPV4=$(ipv4) ITEMS="ssh ipv6 firewall settings " SESSION="198.51.100.77 5 192.0.2.77 22" KERNEL="" PORT=12340 OLD_PORT=22 OTHER=""
fresh() { :; }; pause() { :; }; sleep() { :; }
menu() { CHOICE=${ANSWERS%% *} ANSWERS=${ANSWERS#* }; }
restart_server() { :; }
(ANSWERS="1 "; restart_page) > "$BASE/said" 2>&1
contains "the page before the restart, with all items: the plan is in the journal" "$(journal)" "    Порт: 22 2022 → 12340"
sed -i 's/^BOOT=.*/BOOT=another/' "$STATE/last/run.conf"
(ANSWERS="0 "; firewall_fault() { quiet talks 1; echo "правила не загружены"; }; confirm_page) > "$BASE/said" 2>&1
contains "the page after it: its faults are there too" "$(journal)" "✘ Firewall (nftables): правила не загружены"
for kernel in 6.18.60-x64v3-xanmod1 6.8.0-90-generic; do for fault in "" "net.a"; do
  (ANSWERS="0 " KERNEL=x; sed -i "s/^KERNEL=.*/KERNEL=6.18.60-x64v3-xanmod1/" "$STATE/last/run.conf"; uname() { echo "$kernel"; }; settings_fault() { echo "$fault"; }; confirm_page) > "$BASE/said" 2>&1
  same "... settings and kernel as on the page ($kernel, ${fault:-no fault})" "$(sed -nE 's/^.*(Настройки|Ядро) +([✔▲]) (.*[^ ]) *(│.*)?$/\2 \1 \3/p' "$BASE/said" | tr -d ':,')" "$(journal | tail -n 2 | sed -E 's/^ *//' | tr -d ':,')"
done; done
touch "$CALLS.no-undo"
contains "'put it back' does not begin: it says when the timer does it" "$( (minutes_left() { echo 9; }; go_back) 2>&1; journal | tail -n 1)" "✘ Возврат не запустился. Таймер работает: старое состояние вернётся само через 9 мин."
(undo) > /dev/null 2>&1
contains "the undo" "$(journal)" "= ▲ Изменения не подтверждены: старое состояние возвращено, перезагрузка"
for text in "secret-box 192.0.2.77" "192.0.2.77 192.0.2.78" ""; do
  printf '#!/bin/sh\nprintf "%%s\\n" "%s" > "$1"\n' "$text" > "$BASE/bin/editor"; chmod +x "$BASE/bin/editor"
  (ANSWERS="1 0 0 "; EDITOR=editor list_page) > "$BASE/said" 2>&1
  contains "a white list that is wrong ($text): the reason only on the screen" "$(grep -c 'Пока действует старый' "$BASE/said") $(journal | tail -n 1)" "1 ✘ Вайт-лист не принят"
done
contains "... with the line" "$(printf 'secret-box 192.0.2.77\n' > "$BASE/list"; list_fault "$BASE/list")" "строка 1: сначала адрес IPv4, потом название, а там «secret-box 192.0.2.77»"
printf '#!/bin/sh\n' > "$BASE/bin/editor"
(ANSWERS="1 "; EDITOR=editor list_page) > /dev/null 2>&1
contains "... and a good one" "$(journal | tail -n 1)" "✔ Вайт-лист сохранён"

# ---------- the actions and the report ----------

BEGAN=$(wc -l < "$JOURNAL"); say "что-то"; wrong "Не вышло. Подробности: $LOG"; outcome Docker
same "the last result of an item is one of the actions" "= ✘ Docker: Не вышло." "$(journal | tail -n 1)"
BEGAN=$(wc -l < "$JOURNAL"); outcome Docker
same "... an item without a result is none" "= ✘ Docker: Не вышло." "$(journal | tail -n 1)"
mkdir -p "$BASE/home/tester" "$LIB"; echo "tester:x:12345:12345::$BASE/home/tester:/bin/sh" >> /etc/passwd
FILE=$BASE/home/tester/node-setup-report.txt
chown() { [ ! -e "$FILE" ] || echo "too early" > "$BASE/early"; echo "$1" > "$BASE/owner"; command chown "$@" 2> /dev/null || true; } # the sandbox of a developer may not know this user
(ANSWERS="2 "; SUDO_USER=tester; umask 022; journal_page) > "$BASE/said" 2>&1
same "the report belongs to the user who has logged in, and nobody else can read it" "600 tester:" "$(stat -c %a "$FILE") $(cat "$BASE/owner")"
same "... it is not there before it is complete, and nothing is left over" "no 0" "$([ -e "$BASE/early" ] && echo yes || echo no) $(find /root -name '.node-setup-report*' | wc -l)"
contains "... the page says where" "$(cat "$BASE/said")" "Файл: $FILE"
lacks "... the journal does not: the name of the user is in it" "$(journal)" "$FILE"
contains "... it has version, system and state" "$(head -n 4 "$FILE")" "node-setup $VERSION"
contains "... and the journal" "$(cat "$FILE")" "    Порт: 22 2022 → 12340"
same "nothing private in the journal" "" "$(leaked "$JOURNAL")"
same "... nor in the file" "" "$(leaked "$FILE")"
for i in {1..150}; do note "line $i"; done
SAID=$(report_page)
same "the report on the screen: the head and the last 100 lines" "1 100 line 150" "$(grep -c "^node-setup $VERSION" <<< "$SAID") $(grep -c 'line [0-9]' <<< "$SAID") $(tail -n 1 <<< "$SAID" | cut -c 19-)"
same "... nothing private" "" "$(leaked <(echo "$SAID"))"
unset -f uname hostname ip ss docker sleep chown swapon

# ---------- the two files ----------

for call in "undo timer" "a word that it does not know"; do
  rm -f /var/log/node-setup.{log,journal}
  (umask 022; IFS=" "; read -ra words <<< "$call"; node-setup "${words[@]}") > /dev/null 2>&1
  same "both files are only for root, whoever makes them (node-setup $call)" "600 600" "$(stat -c %a /var/log/node-setup.{log,journal} | paste -sd ' ')"
done
mkdir "$BASE/full"; mount -t tmpfs -o size=8k tmpfs "$BASE/full"; head -c 9000 /dev/zero > "$BASE/full/zero" 2> /dev/null
LOG=$BASE/full/log JOURNAL=$BASE/full/journal
try quiet true; one=$RC; try quiet false; same "a full disk: a program runs, and its result is the right one" "0 1" "$one $RC"
try note "a line"; same "... a line that does not fit into the journal stops nothing" 0 "$RC"
LOG=$BASE/log JOURNAL=$BASE/journal
server static; tree > "$BASE/before"; PORT=12340 OLD_PORT=22; run_once "ssh ipv6 firewall settings"
(LOG=$BASE/full/log JOURNAL=$BASE/full/journal; undo) > /dev/null 2>&1
same "... the undo brings back everything all the same" "" "$(diff "$BASE/before" <(tree) | head -n 5)"

# ---------- the lines that show that something runs ----------

cat > "$BASE/works" <<'END'
sleep 2.4; echo "one"; sleep 1.2; echo "the last words" >&2; sleep 1.2; exit "$1"
END
cat > "$BASE/shows" <<'END'
source "$1"; set +e
face; FACE=80 LOG=$2.log JOURNAL=$2.journal; : > "$LOG"
if [ "$4" = still ]; then timeout 1 cat /dev/zero > /dev/tty; fi # until the terminal takes nothing more
protect; trap '' TERM
quiet bash "${2%/*}/works" "$3"; echo "code $?" > "$2.code"
set -e; show "it goes on"; echo "after it" >> "$2.code"
END
terminal() { python3 "$HERE/terminal.py" "$1" bash "$BASE/shows" "$PROGRAM" "$BASE/$1$2" "$2" "$1" > "$BASE/$1$2.said" 2>&1; }
terminal read 0 & terminal read 7 & terminal close 7 & terminal still 7 &
wait
for case in read0 read7 close7 still7; do
  same "the lines do not change how a program ends ($case)" "code ${case: -1} after it" "$(paste -sd ' ' "$BASE/$case.code")"
  same "... nor what it says" "one the last words" "$(grep -v '^\$' "$BASE/$case.log" | paste -sd ' ')"
  contains "... no process is left over" "$(tail -n 1 "$BASE/$case.said" | sed 's/$/|/')" "PROCESSES |"
done
lines() { tr -d '\r' < "$BASE/$1.said" | sed -n '/^ .*[0-9]:[0-9][0-9]  /s/^ *//p'; }
same "every word of the program is a line of its own, once and in order" "one the last words" "$(lines read0 | cut -c 7- | paste -sd ' ')"
same "... with the time" 2 "$(lines read0 | grep -cE '^0:0[3-5]  ')"
lacks "... and none is wiped away" "$(cat "$BASE/read0.said")" $'\e[K'
lacks "... our own line with the command does not count" "$(cat "$BASE/read0.said")" '$'
unset EPOCHSECONDS # from here on it is a clock that the test sets
FACE=80; TOLD="" TOLD_AT=100; echo '$ program' > "$LOG"
at() { for EPOCHSECONDS; do progress 100; done; } # <second> ...
same "a program that says nothing: after ten seconds a sign of life, then every ten" "0:10  ещё работает 0:20  ещё работает" "$(at {102..125} | sed 's/^ *//' | paste -sd ' ')"
at 102 > /dev/null; echo "step one" >> "$LOG"
same "the same words again and again: at once, and then every ten seconds" "0:03  step one 0:13  step one" "$(at {103..115} | sed 's/^ *//' | paste -sd ' ')"
same "... new words at once" "0:03  step one 0:05  step two" "$( (at 103 104; echo "step two" >> "$LOG"; at 105 106) | sed 's/^ *//' | paste -sd ' ')"
# the page that watches the update, on the same clock. What happens in a second happens after the page has looked
WORK=$BASE/watched UPDATE=$BASE/none; mkdir -p "$WORK"; : > "$LOG"
eval "its_$(declare -f progress)"
progress() {
  its_progress "$@"
  case $EPOCHSECONDS in
    100) step "Скачиваю пакеты: 3"; touch -d @100 "$WORK/steps"; printf '$ apt-get\nGet:1 libc6\n' >> "$LOG" ;;
    105) echo "Fetched 3 packages" >> "$LOG" ;;
    108) step "Ставлю пакеты"; touch -d @108 "$WORK/steps" ;; # it counts once more at first, and that is silent
    120) printf '$ apt-get\nSetting up vim\n' >> "$LOG" ;;
  esac
  EPOCHSECONDS=$((EPOCHSECONDS + 1))
}
SAID=$(update_runs() { [ "$EPOCHSECONDS" -lt 124 ]; }; fresh() { :; }; lock() { :; }; pause() { :; }; EPOCHSECONDS=100; watch_update < /dev/null 2>&1)
same "the page that watches the update: nothing in the first two seconds of a step, and no words from the step before" \
  "Скачиваю пакеты: 3 0:02 Get:1 libc6 0:06 Fetched 3 packages Ставлю пакеты 0:11 ещё работает 0:13 Setting up vim" "$(sed -n '3,$p' <<< "$SAID" | sed '$d' | sed -E 's/^ *(• [0-9:]* )?//' | tr -s '\n ' ' ' | sed 's/^ //; s/ $//')"

summary journal
