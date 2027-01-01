#!/usr/bin/env bash
# Docker with and without its own sites, the tunnel, the update of the script: everything outside is a stand-in. See server.sh
#   tests/docker.sh
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2030,SC2031,SC2034,SC2317 # sourced files; short checks; texts for other shells; variables and stand-ins for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"

# ---------- Docker ----------

OS=ubuntu CODENAME=noble PATIENCE=0
mkdir -p "$BASE/net"; echo "the key of Docker" > "$BASE/net/key"
DOCKER_KEY_SHA256=$(sha256sum < "$BASE/net/key" | cut -d ' ' -f 1)
marks() { local mark; for mark; do [ ! -e "$BASE/net/$mark" ] || return 0; done; return 1; }
count() { echo x >> "$BASE/net/n-$1"; [ "$(wc -l < "$BASE/net/n-$1")" -gt "${2:-0}" ]; } # <what> <failures>: fails so many times, then works
curl() { # what is closed and what answers: see visit
  local target="" i url=${*: -1}
  for ((i = 1; i < $#; i++)); do if [ "${!i}" = -o ]; then i=$((i + 1)); target=${!i}; fi; done
  echo "curl $url" >> "$BASE/net/log"
  case $url in
    "$DOCKER_SCRIPT" | "$DOCKER_SITE"*) if marks sites-closed; then leak >&2; return 28; fi; count sites "$SITES_FAIL" || return 28; echo "exit 0" > "$target" ;;
    *yandex*) if marks yandex-closed; then leak >&2; return 28; fi; cp "$BASE/net/key" "$target"; if marks second-key; then echo another >> "$target"; fi ;;
    *) cp "$BASE/net/key" "$target" ;;
  esac
}
sh() { echo "the installer runs" >> "$BASE/net/log"; leak; if marks installer-fails; then return 1; fi; docker_source "$DOCKER_SITE" > "$DOCKER_LIST"; touch "$BASE/net/docker"; }
timeout() { while [[ $1 == -* ]]; do if [ "$1" = -s ]; then shift; fi; shift; done; shift; "$@"; }
apt() { echo "apt $1" >> "$BASE/net/log"; if [ "$1" = install ]; then touch "$BASE/net/docker"; fi; }
apt_source() { echo "source $(grep -o "https://[^ ]*" "$1")" >> "$BASE/net/log"; ! marks index-fails; } # <file>
docker() {
  case "$1 ${2:-}" in
    "info --format") sed -n 's/.*registry-mirrors": \[\(.*\)\].*/\1/p' "$BASE/net/loaded" | tr -d '",' ;; # the daemon knows only what it has loaded
    "info "*) [ -e "$BASE/net/docker" ] ;;
    pull*)
      echo "pull $2" >> "$BASE/net/log"
      leak
      case $2 in
        "$DOCKER_HUB"/*) if marks too-many; then echo "Error: toomanyrequests: You have reached your unauthenticated pull rate limit"; return 1; fi; if marks hub-closed; then return 1; fi; count hub "$HUB_FAILS" ;;
        */*/*) if marks mirrors-limited; then echo "Error: Too Many Requests"; return 1; fi; ! marks mirrors-closed ;;
        *) if marks ordinary-limited; then echo "Error: toomanyrequests: rate limit"; return 1; fi; ! marks ordinary-fails && { ! marks hub-closed || grep -q https "$BASE/net/loaded"; } ;;
      esac ;;
  esac
}
systemctl() { case $1 in restart) if marks restart-fails; then if [ -e "$DOCKER_FILE" ]; then rm -f "$BASE/net/docker"; return 1; fi; touch "$BASE/net/docker"; return; fi ;; esac; case $1 in reload | restart) marks reload-fails || cp "$DOCKER_FILE" "$BASE/net/loaded" ;; esac; } # a reload is only a signal: systemctl never sees that Docker refuses the file
sleep() { :; }
menu() { echo "QUESTION $*"; CHOICE=$ANSWER; }
visit() { # <answer> [mark] ...: opens the item with these marks. Prints the state afterwards
  local mark
  ANSWER=$1; shift
  rm -f "$BASE"/net/{*-closed,*-fails,*-limited,second-key,too-many,n-*,log}
  for mark; do touch "$BASE/net/$mark"; done
  touch "$BASE/net/log"; [ -e "$BASE/net/loaded" ] || : > "$BASE/net/loaded"
  : "${SITES_FAIL:=0}" "${HUB_FAILS:=0}"
  try set_up_docker > "$BASE/said" 2>&1
  [ ! -e "$BASE/net/docker" ] || [ -s "$BASE/net/loaded" ] || cp "$DOCKER_FILE" "$BASE/net/loaded" # the daemon has read it at its start
  docker_now
}
none() { rm -rf /etc/docker "$DOCKER_LIST" "$DOCKER_KEY"; rm -f "$BASE"/net/{docker,loaded}; mkdir -p "${DOCKER_LIST%/*}"; }
command() { if [ "$*" = "-v docker" ]; then [ -e "$BASE/net/docker" ]; else builtin command "$@"; fi; }
GOOD="● работает, логи ограничены, пакеты: Docker, образы: Docker Hub"

none; same "Docker: not there" "○ нет" "$(docker_now)"
mktemp() { echo "mktemp: no room" >&2; return 1; }; visit 1 > /dev/null; unset -f mktemp
contains "Docker: no room for a file: it says so" "$(cat "$BASE/said")" "✘ Временная папка не создаётся, ничего не изменено."
same "Docker: its sites are open: its own script, no mirror" "$GOOD" "$(visit 1)"
contains "Docker: ... the script has run" "$(cat "$BASE/net/log")" "the installer runs"
lacks "Docker: ... no question" "$(cat "$BASE/said")" QUESTION
check "Docker: ... its settings are valid JSON" python3 -c 'import json, sys; assert json.load(open(sys.argv[1])) == {"log-driver": "json-file", "log-opts": {"max-size": "20m", "max-file": "3"}, "registry-mirrors": []}' "$DOCKER_FILE"
none; same "Docker: its sites fail twice, then answer: still its own script" "$GOOD" "$(SITES_FAIL=2; visit 1)"
none; same "Docker: its sites are closed: the packages come from the first mirror" "● работает, логи ограничены, пакеты: зеркало Яндекса, образы: Docker Hub" "$(visit 1 sites-closed)"
lacks "Docker: ... its script has not run" "$(cat "$BASE/net/log")" "the installer runs"
same "Docker: ... the key is there, readable for apt" "the key of Docker 644" "$(cat "$DOCKER_KEY") $(stat -c %a "$DOCKER_KEY")"
same "Docker: ... opened again, while they are still closed: it stays" "● работает, логи ограничены, пакеты: зеркало Яндекса, образы: Docker Hub" "$(visit 1 sites-closed)"
same "Docker: ... opened again, when they are open: back to them, without a question" "$GOOD" "$(visit 1)"
none; visit 1 sites-closed > /dev/null
same "Docker: ... they are open, but apt refuses their list: the mirror stays" "● работает, логи ограничены, пакеты: зеркало Яндекса, образы: Docker Hub" "$(visit 1 index-fails)"
contains "Docker: ... and it says so" "$(cat "$BASE/said")" "остаются с зеркала"
lacks "Docker: ... and nothing else" "$(cat "$BASE/said")" "снова оттуда"
same "Docker: ... the next visit tries again" "$GOOD" "$(visit 1)"
none; same "Docker: the first mirror is closed too: the second one" "● работает, логи ограничены, пакеты: зеркало TUNA, образы: Docker Hub" "$(visit 1 sites-closed yandex-closed)"
none; same "Docker: a key file with a second key in it is refused" "● работает, логи ограничены, пакеты: зеркало TUNA, образы: Docker Hub" "$(visit 1 sites-closed second-key)"
lacks "Docker: ... before apt has seen it" "$(cat "$BASE/net/log")" "source https://mirror.yandex"
contains "Docker: ... and it says so" "$(cat "$BASE/said")" "Ключ на зеркале не тот"
none; same "Docker: its script fails while its sites are open: the fault is shown" "○ нет" "$(visit 1 installer-fails)"
contains "Docker: ... in words" "$(cat "$BASE/said")" "Docker не ставится"
lacks "Docker: ... and no mirror is asked" "$(cat "$BASE/net/log")" yandex

none; same "images: Docker Hub fails once, then answers: no mirror" "$GOOD" "$(HUB_FAILS=1; visit 1)"
lacks "images: ... no question" "$(cat "$BASE/said")" QUESTION
none; same "images: Docker Hub answers 'too many requests': no mirror" "$GOOD" "$(visit 1 too-many)"
lacks "images: ... no question" "$(cat "$BASE/said")" QUESTION
none; same "images: Docker Hub is closed, the answer is 'No': no mirror" "$GOOD" "$(visit 2 hub-closed)"
contains "images: ... there was the question, with the cursor on 1" "$(cat "$BASE/said")" "QUESTION 1 1|Да, через зеркала 2|Нет, только Docker Hub"
contains "images: ... it says what a mirror can do" "$(tr -s '\n ' ' ' < "$BASE/said")" "Docker Hub отсюда не открывается. Брать образы через зеркала Google и Timeweb? Они станут первыми для всех образов, и ноды, и Psiphon. Подмену заметить нельзя, зеркалу придётся верить."
same "images: ... after three tries" 3 "$(grep -c "pull $DOCKER_HUB" "$BASE/net/log")"
same "images: the answer is 'Yes': both mirrors, in effect" "● работает, логи ограничены, пакеты: Docker, образы: зеркала Google и Timeweb" "$(visit 1 hub-closed)"
same "images: ... opened again, while Docker Hub is still closed: no second question" "зеркала Google и Timeweb, asked: 0" "$(visit 2 hub-closed | sed 's/.*образы: //'), asked: $(grep -c QUESTION "$BASE/said")"
same "images: ... opened again, when it is open: the mirrors are gone, without a question" "$GOOD, asked: 0" "$(visit 1), asked: $(grep -c QUESTION "$BASE/said")"
same "images: ... also from the file" "" "$(hub_mirrors)"
same "images: 'Yes', but an ordinary image does not load: the mirrors are taken out again" "$GOOD" "$(visit 1 hub-closed ordinary-fails)"
contains "images: ... and it says so" "$(cat "$BASE/said")" "снова убраны"
same "images: everything is closed: no question, no mirror" "$GOOD, asked: 0" "$(visit 1 hub-closed mirrors-closed), asked: $(grep -c QUESTION "$BASE/said")"
contains "images: ... and it says so" "$(cat "$BASE/said")" "и зеркала тоже"
same "images: the mirrors only say 'too many requests': the same" "$GOOD, asked: 0" "$(visit 1 hub-closed mirrors-limited), asked: $(grep -c QUESTION "$BASE/said")"
same "images: 'Yes', but the ordinary image gets 'too many requests': the mirrors are taken out again" "$GOOD" "$(visit 1 hub-closed ordinary-limited)"
visit 1 hub-closed > /dev/null
same "images: mirrors that were agreed to stay while nothing at all answers" "зеркала Google и Timeweb, asked: 0" "$(visit 1 hub-closed mirrors-limited ordinary-limited | sed 's/.*образы: //'), asked: $(grep -c QUESTION "$BASE/said")"
same "images: Docker Hub is open, but Docker does not take the new settings: the state is what Docker does" "зеркала Google и Timeweb" "$(visit 1 reload-fails | sed 's/.*образы: //')"
contains "images: ... and it says so" "$(cat "$BASE/said")" "Docker не принимает настройки"
lacks "images: ... and not that they are gone" "$(cat "$BASE/said")" "убраны"
same "images: ... the next visit tries again" "$GOOD" "$(visit 1)"
contains "images: ... now they are gone" "$(cat "$BASE/said")" "зеркала убраны"
visit 1 hub-closed > /dev/null
source <(declare -f docker | sed '1s/docker/docker_that_answers/')
docker() { if [ "$1 ${2:-}" = "info --format" ]; then return 1; fi; docker_that_answers "$@"; }
visit 1 > /dev/null
contains "images: Docker does not answer: that is not taken for 'no mirrors'" "$(cat "$BASE/said")" "Docker не принимает настройки"
lacks "images: ... so it does not say that they are gone" "$(cat "$BASE/said")" "убраны"
source <(declare -f docker_that_answers | sed '1s/docker_that_answers/docker/')

none; mkdir -p /etc/docker; echo '{ "debug": true }' > "$DOCKER_FILE"
same "Docker: settings of somebody else: nothing is touched" "○ нет { \"debug\": true }" "$(visit 1) $(cat "$DOCKER_FILE")"
contains "Docker: ... and it says why" "$(cat "$BASE/said")" "не от этого скрипта"
none; touch "$BASE/net/docker"; docker_source "$DOCKER_SITE" > "$DOCKER_LIST"
same "Docker: it was there already, without a limit for the logs: now it has one" "$GOOD" "$(visit 1)"
none; touch "$BASE/net/docker"; docker_source "$DOCKER_SITE" > "$DOCKER_LIST"
same "Docker: ... it does not start with our settings: they are taken away, and it runs as before" "▲ работает, логи без лимита, пакеты: Docker, образы: Docker Hub" "$(visit 1 restart-fails)"
contains "Docker: ... and it says so" "$(cat "$BASE/said")" "Docker не принимает настройки"
none; docker_settings mirror.gcr.io > /dev/null; mkdir -p /etc/docker; docker_settings > "$DOCKER_FILE"
same "Docker: broken off after the first step: opened again, it is finished" "$GOOD" "$(visit 1)"
unset -f curl sh timeout apt apt_source docker systemctl menu command sleep
source <(sed -n '/^menu() {/,/^}/p; /^apt() {/,/^}/p; /^apt_source() /p' "$PROGRAM")
mkdir -p "$LIB"

# ---------- its script in a real terminal ----------

# After dpkg, apt sets the terminal back. "timeout" makes a background group, and there the kernel stops for ever whoever does that
echo 'if [ -t 0 ]; then stty echo; fi; echo "the installer came to its end"' > "$BASE/installer"
{ declare -f quiet note why packager run_installer; echo 'mend() { :; }; run_installer "$1"; cat "$LOG"'; } > "$BASE/terminal.sh"
: > "$BASE/terminal.log"
contains "Docker: its script comes to its end in a real terminal, also when apt sets that terminal" \
  "$(LOCKED=x LOG=$BASE/terminal.log timeout 10 script -qec "bash '$BASE/terminal.sh' '$BASE/installer'" /dev/null < /dev/null)" "the installer came to its end"

# ---------- the tunnel: an installation that fails can be repeated ----------

up=$BASE/up; mkdir -p "$up"/{first,main}
TUNNEL=file://$up TUNNEL_FIRST=first TUNNEL_ENV=$BASE/tunnel-env
installer() { # <version>: like the real one it writes its settings first, and may fail afterwards
  printf '%s\n' '#!/usr/bin/env bash' "VERSION=$1" "cat > $TUNNEL_ENV <<END" 'VERSION=$VERSION' 'BIND=127.0.0.1' 'SOCKS_PORT=1080' END "[ ! -e $BASE/no-download ]"
}
installer 2.7 > "$up/first/psiphon_install.sh"; cp "$up/first/psiphon_install.sh" "$up/main/"
TUNNEL_SHA256=$(sha256sum < "$up/first/psiphon_install.sh" | cut -d' ' -f1)
psiphon_page() { # <choice> ...: opens it anew, as after leaving the menu
  ANSWERS=("$@")
  (need_docker() { :; }; tunnel_fault() { :; }; menu() { CHOICE=${ANSWERS[0]}; ANSWERS=("${ANSWERS[@]:1}"); }; NEW_TUNNEL=$(tunnel_new); psiphon) 2>&1
}
touch "$BASE/no-download"
contains "tunnel: a first installation that fails is reported" "$(psiphon_page)" "не работает"
rm "$BASE/no-download"
contains "tunnel: ... opened again, it is installed" "$(psiphon_page)" "Psiphon 2.7 работает"
contains "tunnel: ... and then there is nothing to do" "$(psiphon_page)" "новой версии нет"
mv "$up/main" "$up/away"; NEW_TUNNEL=$(tunnel_new)
contains "tunnel: GitHub does not answer: that is not 'no new version'" "$(psiphon_page)" "GitHub не отвечает: не видно, есть ли новая версия"
same "tunnel: ... the main page only names the version" "● версия 2.7" "$(tunnel_now)"
mv "$up/away" "$up/main"; cp "$TUNNEL_GOOD" "$BASE/good"; sed -i 's/^VERSION=.*/& secret.example/' "$TUNNEL_GOOD"
same "tunnel: only a number counts as its version, whatever its file says" "● версия 2.7" "$(NEW_TUNNEL=""; tunnel_now)"
cp "$BASE/good" "$TUNNEL_GOOD"
installer 2.8 > "$up/main/psiphon_install.sh"
touch "$BASE/no-download"; psiphon_page 1 0 > /dev/null; rm "$BASE/no-download" # an update that fails, "leave it as it is"
NEW_TUNNEL=$(tunnel_new)
contains "tunnel: after a failed update the main page says so" "$(tunnel_now)" "не удалось"
touch "$BASE/no-download"
contains "tunnel: ... opened again, it offers the last version that worked, and says if that one fails too" "$(psiphon_page 1)" "Версия 2.7 тоже не работает"
rm "$BASE/no-download"
contains "tunnel: ... then the main page still says so" "$(tunnel_now)" "не удалось"
contains "tunnel: ... opened again, that version works again" "$(psiphon_page 1)" "Версия 2.7 снова работает"
same "tunnel: ... the main page is satisfied" "▲ 2.7, НОВАЯ ВЕРСИЯ 2.8" "$(tunnel_now)"
contains "tunnel: ... and then the update again" "$(psiphon_page 1)" "Psiphon 2.8 работает"

same "WARP: no temporary folder: it says so" "✘ Временная папка не создаётся. Подробности: $LOG" "$( (need() { :; }; node_here() { :; }; export TMPDIR=$BASE/none; try warp) 2>&1 | sed 's/^ *//')"

# ---------- update of the script ----------

END=$'\n'"# end of node-setup" # the last line of every version
update_to() { # <text of the file at GitHub>: how it ended, and the program afterwards
  echo "$1" > "$up/node-setup.sh"; echo "the old one" > "$BASE/program"; rm -f "$LIB/node-setup-$VERSION"
  (GITHUB=file://$up PROGRAM=$BASE/program; try update > /dev/null; echo "$RC $(paste -sd ' ' "$PROGRAM")")
}
same "update: a page instead of the script: the old one stays" "1 the old one" "$(update_to "busy, try later")"
same "update: a script that is not complete: the old one stays" "1 the old one" "$(update_to "VERSION=9.9"$'\n'"main() {$END")"
same "update: ... also if only its last line is missing" "1 the old one" "$(update_to "VERSION=9.9")"
same "update: a newer one is taken" "10 VERSION=9.9 # end of node-setup" "$(update_to "VERSION=9.9$END")"
same "update: ... the old one is kept" "the old one" "$(cat "$LIB/node-setup-$VERSION")"
for number in "$VERSION" 0.9 1.0; do same "update: $number is not newer than $VERSION: not taken" "0 the old one" "$(update_to "VERSION=$number$END")"; done

beside() { (GITHUB=${2:-file://$up}; echo "$1" > "$up/node-setup.sh"; script_news); } # <text of the file at GitHub> [other address]: what stands beside item 10
while IFS='|' read -r number words; do
  same "beside item 10: GitHub has $number" "$words" "$(beside "VERSION=$number$END")"
  ends=0; if [[ $words == *НОВАЯ* ]]; then ends=10; fi
  same "... item 10 agrees" $ends "$(update_to "VERSION=$number$END" | cut -d ' ' -f 1)"
done <<END
$VERSION|стоит последняя версия
0.9|стоит последняя версия
1.0|стоит последняя версия
1.1.1|▲ НОВАЯ ВЕРСИЯ 1.1.1
1.2|▲ НОВАЯ ВЕРСИЯ 1.2
1.10|▲ НОВАЯ ВЕРСИЯ 1.10
3.1|▲ НОВАЯ ВЕРСИЯ 3.1
END
same "... 1.10 comes after 1.9, not before it" "▲ НОВАЯ ВЕРСИЯ 1.10" "$(VERSION=1.9; beside "VERSION=1.10$END")"
same "beside item 10: a page instead of the script" "не проверено, GitHub не ответил" "$(beside "<html>VERSION=9.9</html>")"
same "... GitHub does not answer" "не проверено, GitHub не ответил" "$(beside "VERSION=9.9" http://127.0.0.1:9)"
same "... the version before has started this one" "✔ 1.0 → $VERSION, обновлён" "$(NODE_SETUP_FROM=1.0; beside "VERSION=9.9$END")"

same "nothing private in the journal" "" "$(leaked "$JOURNAL")"

summary docker
