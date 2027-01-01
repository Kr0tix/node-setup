#!/usr/bin/env bash
# Item 1, the update: what it shows, that nothing else is installed, every step that can fail, and that nothing but a complete success ends with a restart.
# apt and dpkg are stand-ins that keep a small list of packages. The real ones are at "real" and in vm.sh, see "update" there. See server.sh
#   tests/update.sh [signs | real]     signs: only what has to be right before a restart. real: with the real apt and dpkg. Without a word: all the rest
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2030,SC2031,SC2034,SC2153,SC2317 # sourced files; short checks; texts for other shells; variables and stand-ins for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"
export LC_ALL=C.UTF-8
OS=ubuntu CODENAME=noble WAIT=0 PATIENCE=0 BOOT_ID=$BASE/boot-id WHERE=$BASE/world PROGRAM=/usr/local/sbin/node-setup
KERNEL_1=6.8.0-90-generic KERNEL_2=6.8.0-95-generic

# ---------- a server with packages ----------
# installed: "<name> <version> <ii, iF = not configured>". offers: "<name> <version> <where from> [new, phased, held, conflict]"
# lacks: what an unfinished package waits for, "<name> <version> <where from>": nothing can be counted or configured before "install -f" has brought it

marks() { local mark; for mark; do [ ! -e "$WHERE/$mark" ] || return 0; done; return 1; }
times() { echo x >> "$WHERE/n-$1"; [ "$(wc -l < "$WHERE/n-$1")" -le "$(cat "$WHERE/$1" 2> /dev/null || echo 0)" ]; } # <mark>: true for as many calls as the mark has as its number
happens() { if [ -e "$WHERE/$1" ]; then mv "$WHERE/$1" "$WHERE/now"; bash "$WHERE/now"; fi; } # <moment>: what the test has planted for it happens now, once
version_of() { awk -v name="$1" '$1 == name { print $2 }' "$WHERE/installed"; }
world() { # [mark or mark=number] ...: a new server with two updates and a new kernel
  local mark
  server plain
  rm -rf "$WHERE" "$UPDATE" "$UPDATED" "$WORK" "$CALLS"* "$LOG" /run/reboot-required
  mkdir -p "$WHERE" "$WORK"
  touch "$LOG" "$CALLS"
  cat "$JOURNAL" >> "$BASE/journals"
  : > "$JOURNAL"
  echo first > "$BOOT_ID"
  printf '%s\n' "libc6 2.39-1 ii" "openssh-server 9.6 ii" "vim 9.1 ii" "linux-image-$KERNEL_1 6.8.0-90 ii" > "$WHERE/installed"
  printf '%s\n' "libc6 2.39-2 Ubuntu:24.04/noble-security" "vim 9.2 Ubuntu:24.04/noble-updates" "linux-image-$KERNEL_2 6.8.0-95 Ubuntu:24.04/noble-security new" > "$WHERE/offers"
  echo 22 > "$WHERE/listens"
  echo x | tee /boot/{vmlinuz,initrd.img}-"$KERNEL_1" > /dev/null
  update-grub
  : > "$CALLS"
  for mark; do echo "${mark#*=}" > "$WHERE/${mark%%=*}"; done
  ! marks no-grub || touch "$CALLS.no-grub"
  ! marks logind || touch "$CALLS.logind"
}
sleep() { :; }
nft() { ! marks bad-rules; }
dpkg-reconfigure() { if marks no-rebuild; then return 1; fi; echo x > "/boot/initrd.img-${1#linux-image-}"; }
systemd-inhibit() { # another installation. busy: at which of these questions it is there. It can bring one more kernel, or have a package half installed at one question and ready at a later one
  local n
  if marks no-answer; then return 1; fi
  echo x >> "$WHERE/n-asked"; n=$(wc -l < "$WHERE/n-asked")
  if [ "$(cat "$WHERE/half-at" 2> /dev/null)" = "$n" ]; then echo "postfix 3 iF" >> "$WHERE/installed"; fi
  if [ "$(cat "$WHERE/ready-at" 2> /dev/null)" = "$n" ]; then sed -i 's/^postfix 3 iF/postfix 3 ii/' "$WHERE/installed"; fi
  case " $(cat "$WHERE/busy" 2> /dev/null) " in *" $n "* | " always ") ;; *) return 0 ;; esac
  echo busy >> "$CALLS"
  echo "APT 0 root 99 apt-get shutdown APT is installing or removing packages block"
  if marks late-kernel; then echo x | tee /boot/{vmlinuz,initrd.img}-6.8.0-99-generic > /dev/null; fi
}
uname() { if [ "${1:-}" = -r ]; then cat "$WHERE/kernel" 2> /dev/null || echo "$KERNEL_1"; else echo x86_64; fi; }
initrd_ok() { [ -e "/boot/initrd.img-$1" ] && ! marks "bad-start-$1"; }
driver_ok() { ! marks no-driver; }
ss() { marks deaf || echo "LISTEN 0 128 $(cat "$WHERE/address" 2> /dev/null || echo 0.0.0.0):$(cat "$WHERE/listens") 0.0.0.0:*"; }
ip() { case "$*" in "-4 route show default") marks no-route || echo "default via $(cat "$WHERE/gateway" 2> /dev/null || echo 192.0.2.1) dev eth0" ;; esac; }
df() { printf '%s\n' "Filesystem 1048576-blocks Used Available Capacity Mounted" "/dev/x 9 9 $(cat "$WHERE/free-${2//\//root}" 2> /dev/null || echo 9000) 1% /"; }
cat > "$BASE/bin/docker" <<'STUB'
#!/bin/sh
[ ! -e "$WHERE/no-docker" ] || exit 1
# containers: "<name> <rule for the restart>"
case "$1 $2" in "ps -q" | "ps --format") cut -d' ' -f1 "$WHERE/containers" ;; "inspect -f") sed 's|^|/|' "$WHERE/containers" ;; esac 2> /dev/null
STUB
chmod +x "$BASE/bin/docker"
firewall_now() { cat "$WHERE/firewall" 2> /dev/null || echo "▲ выключен"; }
firewall_fault() { if marks rules-gone; then echo gone; fi; }
settings_now() { echo "○ 12 из 64"; }
ipv6_now() { echo "● выключен"; }
apt-cache() { if marks bad-list; then return 100; fi; cat "$WHERE/policy" 2> /dev/null || printf '%s\n' " 500 http://archive.ubuntu.com/ubuntu noble-security/main amd64 Packages" "     release v=24.04,o=Ubuntu,a=noble-security,n=noble,l=Ubuntu,c=main,b=amd64"; }
apt-mark() { awk '$4 == "held" { print $1 }' "$WHERE/offers"; }
dpkg-query() { if marks no-list; then return 2; fi; case "$*" in *Status-Abbrev*) awk '{ print $3 " |" $1 }' "$WHERE/installed" ;; *Status-Status*) if [[ $* == *binary:Package* ]]; then awk '{ print "installed", $1 ":amd64", $2 }' "$WHERE/installed"; else awk '{ print "installed", $1, $2 }' "$WHERE/installed"; fi ;; esac; } # the real one adds this to libraries
dpkg() {
  echo "dpkg $*" >> "$CALLS"
  leak
  if times never-ready; then echo "dpkg: error processing package vim (--configure):"; return 1; fi
  if times configure-locked; then echo "dpkg: error: dpkg frontend lock was locked by another process with pid 99"; return 2; fi
  if [ -s "$WHERE/lacks" ]; then echo "dpkg: dependency problems prevent configuration of vim:"; return 1; fi
  sed -i 's/ iF$/ ii/' "$WHERE/installed"
}
apt-get() {
  local command="" word dry="" phased="" hold="" load="" name version from kind left
  for word; do case $word in update | upgrade | full-upgrade | autoremove | purge | install) command=$word ;; -s) dry=yes ;; *Phased-Updates=true) phased=yes ;; --download-only) load=yes ;; --ignore-hold) hold=yes ;; esac; done
  [ -n "$dry" ] || echo "apt-get $command${load:+ load}" >> "$CALLS"
  if [ -z "$dry$load" ] && [ "$command" != update ]; then grep -oE 'Lock::Timeout=[0-9]+' <<< "$*" | tail -n 1 | sed "s/.*=/$command waits /" >> "$WHERE/waits"; fi # apt takes the last one
  if [ -z "$dry$load" ] && times "$command-locked"; then happens locked; echo "E: Could not get lock /var/lib/dpkg/lock-frontend. It is held by process 99 (apt-get)"; return 100; fi
  case $command in
    update) happens reading; if marks bad-list; then echo "E: Malformed entry 1 in list file /etc/apt/sources.list (Component)"; echo "E: The list of sources could not be read."; return 100; fi
      if marks silent; then echo "Err:3 https://$(cat "$WHERE/silent") noble InRelease"; echo "E: Failed to fetch https://$(cat "$WHERE/silent")/x  Could not connect"; return 100; fi
      if marks silent-file; then echo "Err:3 file:/srv/secret-box ./ Release"; echo "W: Some index files failed to download. They have been ignored, or old ones used instead."; fi ;;
    autoremove) sed 's/.*/Remv & [1]/' "$WHERE/old" 2> /dev/null ;;
    purge)
      if [ -n "$dry" ]; then for word; do [[ $word != linux-* ]] || echo "Purg $word [1]"; done; if marks takes-more; then echo "Purg nginx [1]"; fi; return 0; fi
      if marks no-purge; then echo "No space left on device"; return 100; fi
      for word; do if [[ $word == linux-* ]]; then sed -i "/^$word /d" "$WHERE/installed"; rm -f "$WHERE/old" /boot/{vmlinuz,initrd.img}-"${word#linux-image-}"; fi; done ;;
    install)
      if [ -n "$dry" ]; then
        if marks lacks-gone; then echo "E: Packages need to be removed but remove is disabled." >&2; return 100; fi
        while read -r name version from; do echo "Inst $name ($version $from [amd64])"; done < <(cat "$WHERE/lacks" 2> /dev/null); return 0
      fi
      if marks never-ready; then return 100; fi
      while read -r name version from; do echo "$name $version ii" >> "$WHERE/installed"; done < <(cat "$WHERE/lacks" 2> /dev/null)
      rm -f "$WHERE/lacks"; sed -i 's/ iF$/ ii/' "$WHERE/installed" ;;
    upgrade | full-upgrade)
      if [ -n "$dry" ] && { marks cannot-count bad-list || [ -s "$WHERE/lacks" ]; }; then echo "E: Unmet dependencies" >&2; return 100; fi
      if [ -n "$load" ]; then if marks no-download; then echo "E: Failed to fetch http://x  404  Not Found"; return 100; fi; return 0; fi
      if [ -z "$dry" ] && times install-fails; then happens failing; echo "No space left on device"; return 100; fi
      while read -r name version from kind; do
        case $kind in phased) [ -n "$phased" ] || continue ;; held) [ -n "$hold" ] || continue ;; conflict) [ "$command" = full-upgrade ] || continue; [ -n "$dry" ] || echo "REMOVED something" >> "$CALLS" ;; esac
        left=$(awk -v name="$name" '$1 == name { print $2 }' "$WHERE/installed")
        [ "$left" != "$version" ] || continue
        if [ -n "$dry" ]; then echo "Inst $name ${left:+[$left] }($version $from [amd64])"; continue; fi
        sed -i "/^$name /d" "$WHERE/installed"; echo "$name $version $(if marks stays-unready; then echo iF; else echo ii; fi)" >> "$WHERE/installed"
        if [[ $name == linux-image-* ]]; then echo x > "/boot/vmlinuz-${name#linux-image-}"; marks no-start-file || echo x > "/boot/initrd.img-${name#linux-image-}"; update-grub; fi
      done < "$WHERE/offers"
      if [ -z "$dry" ]; then leak; fi
      if [ -z "$dry" ] && [ -e "$WHERE/during" ]; then bash "$WHERE/during"; fi ;; # what else a package does
  esac
}
export WHERE

systemd-run() { if marks no-systemd; then return 1; fi; (update_work); }
agree() { (refusal() { :; }; systemd-run() { :; }; watch_update() { :; }; ANSWERS="1 " ANY=yes; plan_page) > /dev/null 2>&1; } # the page and a yes, whatever it says about the server: the service has to find each fault by itself
work() { agree; (update_work) > "$BASE/said" 2>&1; }                            # ... and the service
eval "its_$(declare -f step)"; step() { its_step "$1"; happens "at ${1%%[ ,]*}"; } # "at <first word of a step>": what happens just then
restarts() { grep -c '^systemctl reboot' "$CALLS"; }
fault() { cat "$UPDATE/fault" "$WORK/result" 2> /dev/null; }
found() { [[ "$(restarts) $(fault)" == "$1"*"$2"* ]] || { echo "got: $(restarts) $(fault)"; false; }; }
menu() { printf 'MENU %s\n' "${@:2}"; CHOICE=${ANSWERS%% *} ANSWERS=${ANSWERS#* }; if [ "$CHOICE$ANY" = 1 ] && [[ $2 != "1|"* ]]; then echo "NOT OFFERED"; CHOICE=0; fi; }
ANY="" # see agree
pause() { :; }
fresh() { :; }
drop() { :; } # it would take the lines that a loop of this file still has to read
page() { ANSWERS="$1 0 0 0"; (update_page) 2>&1; } # <what is chosen, one after the other>
login() { ANSWERS="$1 0 0 0"; (update_left) 2>&1; } # the same for the first login after an update
rebooted() { echo "after $(< "$BOOT_ID")" > "$BOOT_ID"; grub_entry | cut -d' ' -f1 > "$WHERE/kernel"; rm -rf "$WORK"; : > "$CALLS"; }

CHANGED="Список пакетов изменился, работа остановлена. Посмотри его ещё раз."

# ---------- the real apt and dpkg ----------
# In folders of their own, and they know only a few small packages of ours, see planted.sh. "The cut": only "needs" is unpacked, but not "base" and "extra", which it waits for

if [ "${1:-}" = real ]; then
unset -f apt-get dpkg dpkg-query apt-cache apt-mark
mount -t tmpfs tmpfs /var/cache
[ "$(stat -f -c %T /var/cache) $(stat -f -c %T /etc)" = "tmpfs tmpfs" ] || { echo "FAIL  no copies of the folders, stopped before anything was touched"; exit 1; }
rm -rf /etc/apt/{sources.list,sources.list.d,preferences.d,apt.conf.d}; mkdir -p /etc/apt/{sources.list.d,preferences.d,apt.conf.d}
echo 'APT::Sandbox::User "root";' > /etc/apt/apt.conf.d/99-test # the folders of this test are only for root
export PLACE=$BASE/planted PLANTED=$HERE/planted.sh
packages() { # version 1 of all but "extra", and version 2 is offered
  world
  rm -rf -- "${PLACE:?}" /var/lib/{dpkg,apt} /var/cache/*
  mkdir -p /var/lib/dpkg/{info,updates,triggers,alternatives} /var/lib/apt/lists/partial /var/cache/{apt/archives/partial,debconf} /var/log/apt; : > /var/lib/dpkg/status
  bash "$PLANTED" needs base extra plain > "$BASE/said" 2>&1 || { bad "the packages for this test" "$(cat "$BASE/said")"; summary update-real; exit 1; }
}
CUT='dpkg --unpack "$PLACE/repository/planted-needs_2.deb" > /dev/null 2>&1' OTHER='bash "$PLANTED" offer extra 3; apt-get -q update'
have() { dpkg-query -W -f '${Package} ${Version} ${db:Status-Abbrev}\n' | sed 's/planted-//' | sort | paste -sd ' ' | sed 's/  */ /g; s/ $//'; }
unfinished_list() { sed -n '/^Не закончено$/,/^[^ ]/p' <<< "$SAID" | grep '^ ' | tr -s ' \n' ' ' | sed 's/ $//'; }
ALL="base 2 ii extra 2 ii needs 2 ii plain 2 ii" LEFT="base 1 ii needs 2 iU plain 1 ii"

packages; SAID=$(page "1")
contains "real apt: an ordinary update, a package that comes along is on the page too" "$(tr -s ' ' <<< "$SAID")" " planted-extra нет → 2"
same "... all of it is installed, then the restart" "$ALL 1" "$(have) $(restarts)"

packages; eval "$CUT"; SAID=$(page "0")
same "the cut: the page names the package, one that is too old and one that is missing, with their versions" " planted-needs planted-base 1 → 2 planted-extra нет → 2" "$(unfinished_list)"
contains "... it offers only the repair: apt cannot count the rest" "$SAID" "MENU 1|Закончить прошлую установку"
same "... and nothing is installed by looking" "$LEFT" "$(have)"
page "1" > /dev/null
same "... a yes repairs it and nothing else, then it stops" "base 2 ii extra 2 ii needs 2 ii plain 1 ii 0 $CHANGED" "$(have) $(restarts) $(fault)"
SAID=$(login "1 1")
contains "... 'continue' shows the rest" "$(tr -s ' ' <<< "$SAID")" " planted-plain 1 → 2"
same "... and brings it to the end" "$ALL 1" "$(have) $(restarts)"

packages; eval "$CUT"; echo "$OTHER" > "$WHERE/at Считаю"; work
same "the cut, and after the page another version of the missing one is offered: nothing is installed" "$LEFT 0 $CHANGED" "$(have) $(restarts) $(fault)"
saved() { sed -n 's/^planted-//p' "$UPDATE/packages" 2> /dev/null | paste -sd ' '; } # the state from before, with which the page after the restart compares
packages; echo "$CUT" > "$WHERE/at Скачиваю"; work
same "another program is cut off before the loading: what it lacks was on the page, so it goes through" "$ALL 1" "$(have) $(restarts)"
same "... the state from before this repair is kept, so the page after the restart counts its packages too" "base 1 needs 2 plain 1" "$(saved)"
packages; echo "$CUT; $OTHER" > "$WHERE/at Скачиваю"; work
same "... with another version than on the page: nothing is installed" "$LEFT 0 $CHANGED" "$(have) $(restarts) $(fault)"
same "... the state from before is kept here too, with the reason" "base 1 needs 2 plain 1 $CHANGED" "$(saved) $(cat "$UPDATE/fault")"
SAID=$(login "1 1")
contains "... 'continue' shows the other version first" "$(tr -s ' ' <<< "$SAID")" " planted-extra нет → 3"
same "... a yes repairs with it, and nothing else" "base 2 ii extra 3 ii needs 2 ii plain 1 ii 0" "$(have) $(restarts)"
login "1 1" > /dev/null
same "... the next one brings it to the end, and the state from before is still that of the beginning" "base 2 ii extra 3 ii needs 2 ii plain 2 ii 1 base 1 needs 2 plain 1" "$(have) $(restarts) $(saved)"
packages; echo "$OTHER" > "$PLACE/fail"; work
same "the first try fails halfway, and then another version is offered: no second try" "yes 0 $CHANGED" "$([ -e "$PLACE/failed" ] && echo yes) $(restarts) $(fault)"
lacks "... that version is not installed" "$(have)" "extra 3"
packages; echo : > "$PLACE/fail"; work
same "... without another version the second try brings it to the end" "$ALL 1" "$(have) $(restarts)"

packages; sed -i '/^Package: planted-plain$/,/^$/ s/^Status: .*/Status: install reinstreq half-installed/' /var/lib/dpkg/status; SAID=$(page "1")
same "a package was cut off while its files were written: it is in the list once, as what comes first" " planted-plain 1 → 2 1" "$(unfinished_list) $(grep -c '^  planted-plain' <<< "$SAID")"
same "... one yes for the repair and the rest" "$ALL 1" "$(have) $(restarts)"
packages
echo 'python3 -c "import fcntl, time; f = open(\"/var/lib/dpkg/lock-frontend\", \"w\"); fcntl.lockf(f, fcntl.LOCK_EX); open(\"$WHERE/held\", \"w\"); time.sleep(4)" & until [ -e "$WHERE/held" ]; do sleep 0.1; done' > "$WHERE/at Ставлю"
echo "$OTHER" > "$WHERE/meanwhile"
(sleep() { happens meanwhile > /dev/null 2>&1; command sleep 0.5; }; WAIT=30 work) # "patient" sleeps between two tries
same "another program has the lock, and meanwhile another version is offered: nothing is installed" "base 1 ii needs 1 ii plain 1 ii 0 $CHANGED" "$(have) $(restarts) $(fault)"

packages; eval "$CUT"; rm "$PLACE/repository/planted-extra_2.deb"; bash "$PLANTED" offer; SAID=$(page "1")
same "the cut, and nobody offers what is missing: the page has only the name" " planted-needs" "$(unfinished_list)"
same "... nothing is installed, and it says which package" "$LEFT 0 Не настраивается пакет planted-needs." "$(have) $(restarts) $(fault)"
bash "$PLANTED" offer extra 2; SAID=$(login "1 0")
same "... later it is offered: 'continue' shows it first" " planted-needs planted-base 1 → 2 planted-extra нет → 2" "$(unfinished_list)"
same "... 'back' installs nothing" "$LEFT" "$(have)"
login "1 1" > /dev/null; login "1 1" > /dev/null
same "... the repair, the rest, the restart" "$ALL 1" "$(have) $(restarts)"

packages; eval "$CUT"; apt-get -q update > /dev/null; (mend) > /dev/null 2>&1
same "the other items have no such page: their repair brings in what is missing, and only that" "base 2 ii extra 2 ii needs 2 ii plain 1 ii" "$(have)"

cat "$JOURNAL" >> "$BASE/journals"; same "nothing private in the journal" "" "$(leaked <(sed 's/planted-//g' "$BASE/journals"))"
summary update-real; exit
fi

if [ "${1:-}" != signs ]; then

# ---------- it goes well ----------

world
SAID=$(page "0")
contains "the page: how many, and how many for security" "$SAID" "▲ пакетов: 3, из них безопасность: 2"
contains "... old and new kernel" "$SAID" "▲ $KERNEL_1 → $KERNEL_2"
contains "... and the button" "$SAID" "MENU 1|Обновить и перезагрузить"
SNAPSHOT="Обновление не отменить. Если есть клиенты, сначала снимок (snapshot)."
contains "... and the line about the snapshot" "$SAID" "$SNAPSHOT"
same "opening the page has only read the lists" "apt-get update" "$(grep -v 'systemctl is-' "$CALLS")"
same "... and left nothing behind" no "$([ -e "$UPDATE" ] && echo yes || echo no)"
same "... every package is on it, in its group, with old and new version" "Безопасность libc6 2.39-1 → 2.39-2 linux-image-$KERNEL_2 нет → 6.8.0-95 Остальное vim 9.1 → 9.2" "$(sed -n '/^Безопасность/,/^$/p' <<< "$SAID" | tr -s ' \n' ' ' | sed 's/ $//')"
SAID=$(page "1")
contains "the button starts it" "$SAID" "Обновление идёт. Termius можно закрыть"
contains "... and it ends with the restart" "$SAID" "✔ Сервер перезагружается. Войди снова через минуту."
same "... one restart" 1 "$(restarts)"
same "... everything is installed, once" "1 1" "$(grep -c '^apt-get upgrade load' "$CALLS") $(grep -c '^apt-get upgrade$' "$CALLS")"
contains "... the journal has old and new version" "$(cat "$JOURNAL")" "Пакет libc6: 2.39-1 → 2.39-2"
contains "the main page until somebody has seen the end" "$(update_now)" "✘ не закончено"
rebooted
SAID=$(login "2 1")
contains "after the restart: the result" "$SAID" "✔ Сервер обновлён"
contains "... how many" "$SAID" "✔ обновлено 3, из них безопасность: 2"
contains "... nothing waits" "$SAID" "✔ ничего"
contains "... old and new kernel" "$SAID" "✔ работает $KERNEL_2, было $KERNEL_1"
same "... four lines are as before, on the page and once more on the way back from the list" 8 "$(grep -c '✔ как раньше' <<< "$SAID")"
contains "... all packages on request, a new one too" "$(tr -s ' ' <<< "$SAID")" "linux-image-$KERNEL_2 нет → 6.8.0-95"
same "... it is said only once" "" "$(login "1")"
contains "... the main page has the date" "$(update_now)" "● $(date -r "$UPDATED/before" +%d.%m.%Y)"
world; work; rebooted; echo x > "$WHERE/cannot-count"; SAID=$(login "1")
contains "after the restart apt cannot count: that is not 'nothing'" "$SAID" "▲ видно не всё: apt не может посчитать обновления: мешают зависимости пакетов"
contains "... the main page says it too" "$(update_now)" ", не всё"
world; work; rebooted; echo "apt не может посчитать обновления:|x" >> "$UPDATE/unseen"
contains "... it can again when the page is opened once more" "$(login "1") $(update_now)" "✔ ничего"
world "containers=secret-box"; work; rebooted; echo x | tee "$WHERE"/{no-list,no-docker} > /dev/null; SAID=$(login "1")
contains "after the restart dpkg does not answer: that is not '0 packages'" "$SAID" "▲ не видно, dpkg не отвечает"
lacks "... and no page is offered that would be empty" "$SAID" "Показать все пакеты"
contains "... Docker does not answer: its containers do not run" "$SAID" "▲ не поднялись: secret-box"
world; echo 'touch $WHERE/no-list' > "$WHERE/during"; work
same "dpkg does not answer after the installation: that is not 'all is ready', no restart" "0 Не настраивается пакет dpkg." "$(restarts) $(fault)"
world no-docker; SAID=$(page "1")
contains "Docker does not answer before the update: the page says so" "$SAID" "▲ не видно, Docker не отвечает"
rebooted; contains "... and so does the page after it" "$(login "1")" "▲ сравнить не с чем: до обновления Docker не отвечал"
echo "Port abc" > /etc/ssh/sshd_config.d/00-x.conf
same "SSH does not accept its settings: the main page does not show an empty port" "✘ не принимает свои настройки" "$(ssh_now)"
world; work; rebooted; login "1" > /dev/null
SAID=$(page "0")
contains "item 1 afterwards: up to date" "$SAID" "● всё свежее"
lacks "... no button" "$SAID" "MENU 1|"
lacks "... and no line about the snapshot" "$SAID" "$SNAPSHOT"

# ---------- one step fails ----------
# Never a restart, and the page tells what is already done

fails() { # <name> <what is said> <what is already done, or "nothing changed"> <mark> ...
  local name=$1 said=$2 after=$3 page
  world "${@:4}"
  work
  contains "$name: it says why" "$(fault)" "$said"
  same "$name: no restart" 0 "$(restarts)"
  if [ "$after" = "nothing changed" ]; then
    same "$name: nothing changed" "no no 0" "$([ -e "$UPDATE" ] && echo yes || echo no) $(grep -q '2.39-2' "$WHERE/installed" && echo yes || echo no) $(grep -cE '^(dpkg|apt-get (purge|upgrade$|install))' "$CALLS")"
  else
    page=$(login "0" | tr '\n' ' ')
    contains "$name: the page says that it is not finished" "$page" "✘ Обновление не закончено"
    if [ -n "$after" ]; then contains "$name: ... and what is done" "$page" "Уже сделано: $after."; else lacks "$name: ... and does not say that something is done" "$page" "Уже сделано"; fi
    contains "$name: the main page too" "$(update_now)" "✘ не закончено, пункт 1"
  fi
}
fails "the calculation" "apt не может посчитать обновления: мешают зависимости пакетов." "nothing changed" cannot-count
fails "the loading" "Не скачалось, ничего не изменено: файла там нет, ошибка 404." "nothing changed" no-download
fails "too little space" "Мало места: свободно 1,9 ГБ, нужно 2." "nothing changed" free-root=2000
fails "too little space in /boot" "В /boot свободно меньше 200 МБ, новое ядро не поместится." "" free-rootboot=100
fails "the installation, twice" "Пакеты не установились: на диске нет места." "" install-fails=2
fails "a package that never gets ready" "Не настраивается пакет" "" stays-unready
fails "GRUB" "GRUB не принимает новое меню" "пакеты установлены" no-grub
fails "no permission to restart" "Скрипт не смог перезагрузить сервер" "пакеты установлены" busy=always
fails "nobody can say whether another installation runs" "Скрипт не смог перезагрузить сервер" "пакеты установлены" no-answer logind
world install-fails=1; work; same "an installation that fails once is tried again" 1 "$(restarts)"
world update-locked=2; WAIT=99999 work; same "the lists are locked by another installation at first: it waits" 1 "$(restarts)"
world upgrade-locked=2; WAIT=99999 work; same "... the packages too" 1 "$(restarts)"
world update-locked=9; SAID=$(page "0")
contains "locked for longer than five minutes: the page says so" "$SAID" "✘ apt не может посчитать обновления: занято другой установкой."
lacks "... without a button" "$SAID" "MENU 1|"
lacks "... and without the line about the snapshot" "$SAID" "$SNAPSHOT"
world silent=packages.example.com; work; same "a source that does not answer does not stop the others" 1 "$(restarts)"
rebooted; SAID=$(login "1")
contains "... and the result names it" "$SAID" "▲ видно не всё: не отвечает packages.example.com"
lacks "... the journal does not: it can be a private one" "$(cat "$JOURNAL")" example.com
contains "... nor is the main page content" "$(update_now)" "▲ $(date -r "$UPDATED/before" +%d.%m.%Y)"

# ---------- an installation that was broken off before ----------

world; sed -i 's/^vim 9.1 ii/vim 9.1 iF/' "$WHERE/installed"
SAID=$(page "0")
contains "a half installed package: the page says so" "$SAID" "▲ пакетов: 1, прошлая установка оборвалась, начнёт с них"
contains "... and names it" "$(tr -s ' \n' ' ' <<< "$SAID")" "Не закончено vim Безопасность"
same "... and only looks" "apt-get update" "$(grep -v 'systemctl is-' "$CALLS")"
work
same "... the update begins with it, then goes on" "dpkg --force-confold --configure -a 1" "$(grep -m1 '^dpkg' "$CALLS") $(restarts)"
world no-download; sed -i 's/^vim 9.1 ii/vim 9.1 iF/' "$WHERE/installed"; work
contains "... then the loading fails: it does not say that nothing was changed" "$(fault)" "Не скачалось: файла там нет"
contains "... but what was done" "$(login "0")" "Уже сделано: закончена прошлая установка."
HALF='sed -i "s/^vim 9.1 ii/vim 9.1 iF/" "$WHERE/installed"'
world no-download; echo "$HALF" > "$WHERE/at Скачиваю"; work
contains "another one is broken off just before the loading, and the loading fails: the same" "$(fault)" "Не скачалось: файла там нет"
contains "... the page says that it is not finished" "$(login "0" | tr '\n' ' ')" "✘ Обновление не закончено"
for file in "" /before /packages; do for moment in Считаю Скачиваю; do # a folder of this name: nothing can be written there
  world; echo "$HALF" > "$WHERE/at $moment"; if [ -n "$file" ]; then mkdir -p "$UPDATE.new$file"; else mkdir -p "${UPDATE%/*}"; touch "$UPDATE.new"; fi; work
  same "the state from before the repair cannot be written ($moment${file:+, $file}): nothing begins" "Состояние до обновления не записывается, ничего не изменено. 0 0 no" \
    "$(fault) $(restarts) $(grep -cE '^(dpkg|apt-get (purge|upgrade$|install))' "$CALLS") $([ -e "$UPDATE" ] && echo begun || echo no)"
  rm -rf -- "${UPDATE:?}.new"
done; done
world no-grub; echo 'sed -i "/^vim/d" "$WHERE/offers"' > "$WHERE/at Ставлю"; work
same "one package is withdrawn before the installation: the others are installed" "2.39-2 9.1" "$(version_of libc6) $(version_of vim)"
contains "... then GRUB fails: the page names no number, it would be the wrong one" "$(login "0" | tr '\n' ' ')" "Уже сделано: пакеты установлены."
world never-ready=99; sed -i 's/^vim 9.1 ii/vim 9.1 iF/' "$WHERE/installed"; : > "$WHERE/offers"
work; contains "... it cannot be finished: its name, no restart" "$(fault) $(restarts)" "Не настраивается пакет vim. 0"

# ---------- only what was on the page ----------

MORE='echo "docker-ce 29 Docker:noble new" >> "$WHERE/offers"'
nothing() { echo "$(restarts) $(grep -cE '^(dpkg|apt-get (purge|upgrade$|install))' "$CALLS") $([ -e "$UPDATE" ] && echo begun || echo no)"; } # "0 0 no": no restart, no change, nothing begun
world; echo "$MORE" > "$WHERE/at Считаю"; SAID=$(page "1")
contains "between the page and the work one package more is offered: it stops" "$SAID" "✘ $CHANGED"
same "... nothing is installed, begun or restarted" "0 0 no" "$(nothing)"
SAID=$(page "1")
contains "... the next visit has it on the page" "$(tr -s ' ' <<< "$SAID")" " docker-ce нет → 29"
same "... and goes through" "1 29" "$(restarts) $(version_of docker-ce)"
world; echo 'sed -i "s/^vim 9.2/vim 9.3/" "$WHERE/offers"' > "$WHERE/at Считаю"; work
same "the same package in another version: it stops" "$CHANGED 0 0 no" "$(fault) $(nothing)"
world; echo 'sed -i "/^vim/d" "$WHERE/offers"' > "$WHERE/at Считаю"; work
same "one package less is no reason to stop" "1 9.1" "$(restarts) $(version_of vim)"
world; touch /run/reboot-required; : > "$WHERE/offers"; echo "$MORE" > "$WHERE/at Считаю"; SAID=$(page "1")
contains "the page had nothing but the restart" "$SAID" "MENU 1|Перезагрузить"
lacks "... so there is no line about the snapshot" "$SAID" "$SNAPSHOT"
same "... something is offered now: no installation and no restart" "$CHANGED 0 0 no" "$(fault) $(nothing)"
world; echo "$MORE" > "$WHERE/at Скачиваю"; work
same "the list changes while it loads: nothing is installed" "$CHANGED 0 2.39-1" "$(fault) $(restarts) $(version_of libc6)"
SAID=$(login "1 0"); contains "... 'continue' shows the new list first" "$(tr -s ' ' <<< "$SAID")" " docker-ce нет → 29"
same "... 'back' there installs nothing" "0 2.39-1" "$(restarts) $(version_of libc6)"
login "1 1" > /dev/null; same "... a yes does, and restarts" "1 2.39-2 29" "$(restarts) $(version_of libc6) $(version_of docker-ce)"
world upgrade-locked=1; echo "$MORE" > "$WHERE/locked"; WAIT=99999 work
same "it changes while another installation has the lock: nothing is installed" "$CHANGED 0 2.39-1" "$(fault) $(restarts) $(version_of libc6)"
world install-fails=1; echo "$MORE" > "$WHERE/failing"; work
same "it changes before the second try: that is not made" "$CHANGED 0 1" "$(fault) $(restarts) $(grep -c '^apt-get upgrade$' "$CALLS")"
# a source that answers only every second time: at the page it was silent, and then it is not asked again
world silent=packages.example.com; echo "$MORE; rm \"\$WHERE/silent\"" > "$WHERE/it answers"; echo 'mv "$WHERE/it answers" "$WHERE/reading"' > "$WHERE/reading"; SAID=$(page "1")
same "a source that is silent now and then: the first try goes through, with what was on the page" "1 1 " "$(restarts) $(grep -c '^apt-get update' "$CALLS") $(version_of docker-ce)"
contains "... and the silent one is not forgotten" "$(cat "$UPDATE/unseen")" "packages.example.com"

# ---------- ... also for what a broken-off installation still lacks ----------

cut_off() { world "$@"; sed -i 's/^vim 9.1 ii/vim 9.1 iF/' "$WHERE/installed"; echo "vim-common 9.1 Ubuntu:24.04/noble-updates" > "$WHERE/lacks"; }
cut_off; SAID=$(page "1")
contains "it lacks a package: the page counts both" "$SAID" "▲ пакетов: 1, прошлая установка оборвалась, начнёт с них, не хватает ещё: 1"
contains "... names both, the missing one with its version" "$(tr -s ' \n' ' ' <<< "$SAID")" "Не закончено vim vim-common нет → 9.1"
contains "... and apt cannot count the rest: only this repair is offered" "$SAID" "MENU 1|Закончить прошлую установку"
contains "... with the line about the snapshot" "$SAID" "$SNAPSHOT"
lacks "... and no restart is announced" "$SAID" "сервер перезагрузится"
same "... it is repaired, then it stops: nobody has seen the rest yet" "$CHANGED 0 ii 9.1 2.39-1" "$(fault) $(restarts) $(awk '$1 == "vim" { print $3 }' "$WHERE/installed") $(version_of vim-common) $(version_of libc6)"
contains "... the page says what is done" "$(login "0")" "Уже сделано: закончена прошлая установка."
SAID=$(login "1 1"); contains "... 'continue' shows the rest" "$(tr -s ' ' <<< "$SAID")" " libc6 2.39-1 → 2.39-2"
same "... and a yes brings it to the end" "1 2.39-2" "$(restarts) $(version_of libc6)"
same "... between comparing and installing nothing waited for a lock" "install waits 0 upgrade waits 0" "$(paste -sd ' ' "$WHERE/waits")"
cut_off; : > "$WHERE/offers"; work
same "nothing else is waiting: no restart either, because the page could not say that" "$CHANGED 0" "$(fault) $(restarts)"
contains "... 'continue' offers the restart" "$(login "1 1")" "MENU 1|Перезагрузить"; same "... and does it" 1 "$(restarts)"
OTHER='echo "vim-common 9.9 Ubuntu:24.04/noble-updates" > "$WHERE/lacks"'
cut_off; echo "$OTHER" > "$WHERE/at Считаю"; work
same "what it lacks is now another version: it stops before that is installed" "$CHANGED 0 0 " "$(fault) $(restarts) $(grep -c '^apt-get install' "$CALLS") $(version_of vim-common)"
for moment in "at Скачиваю" "at Ставлю" failing; do
  world "install-fails=$([ "$moment" != failing ]; echo $?)"; echo "sed -i 's/^vim 9.1 ii/vim 9.1 iF/' \"\$WHERE/installed\"; $OTHER" > "$WHERE/$moment"; work
  same "an installation breaks off later on (${moment#at }), and it lacks a package that was on no page: not installed" "$CHANGED 0 0 " "$(fault) $(restarts) $(grep -c '^apt-get install' "$CALLS") $(version_of vim-common)"
done
world; echo 'sed -i "s/^vim 9.1 ii/vim 9.1 iF/" "$WHERE/installed"; echo "vim-common 9.1 x" > "$WHERE/lacks"; touch "$WHERE/lacks-gone"' > "$WHERE/at Скачиваю"; work
same "... and nobody offers it: apt is not asked to go on with an unfinished package, nor to install what nobody has seen" "0 0" "$(restarts) $(grep -cE '^apt-get (upgrade|install)' "$CALLS")"
cut_off lacks-gone; SAID=$(page "0"); contains "nobody offers what it lacks: the page names what it knows" "$(tr -s ' \n' ' ' <<< "$SAID")" "▲ пакетов: 1, прошлая установка оборвалась, начнёт с них "
work; same "... nothing is installed, and it says which package" "Не настраивается пакет vim. 0 0" "$(fault) $(restarts) $(grep -c '^apt-get install' "$CALLS")"
world configure-locked=2; sed -i 's/^vim 9.1 ii/vim 9.1 iF/' "$WHERE/installed"; WAIT=99999 work; same "dpkg itself is locked at first: it waits" "3 1" "$(grep -c '^dpkg' "$CALLS") $(restarts)"
cut_off; (mend) > /dev/null 2>&1; same "the other items have no such page: they bring in what is missing, as before" "ii 9.1" "$(awk '$1 == "vim" { print $3 }' "$WHERE/installed") $(version_of vim-common)"

else

# ---------- the signs before the restart ----------
# Each one is lost alone, while everything else is right: first during the update, then before it

signs() {
  cat <<'SIGNS'
порт SSH был 22, а теперь 2200|echo "Port 2200" > /etc/ssh/sshd_config.d/00-x.conf; echo 2200 > $WHERE/listens
SSH не принимает свои настройки|echo "Port abc" > /etc/ssh/sshd_config.d/00-x.conf
SSH не отвечает на порту 22|touch $WHERE/deaf
SSH слушает не те адреса|echo 192.0.2.10 > $WHERE/address
SSH не включён при старте|printf "disabled\ndisabled\n" > $CALLS.ssh-starts
SSH включается при старте не так|printf "enabled\ndisabled\n" > $CALLS.ssh-starts
нет маршрута в интернет|touch $WHERE/no-route
маршрут в интернет не тот|echo 192.0.2.254 > $WHERE/gateway
маршрут в интернет не тот|echo "192.0.2.1 linkdown" > $WHERE/gateway
Firewall (nftables) не работает|touch $WHERE/rules-gone
Firewall (nftables) не работает|touch $WHERE/bad-rules
нет драйвера сетевой карты|touch $WHERE/no-driver
не читается стартовый файл|touch $WHERE/bad-start-6.8.0-95-generic $WHERE/bad-start-6.8.0-90-generic
не видно, какое ядро|echo "next_entry=1" > /boot/grub/grubenv
не видно, какое ядро|echo GRUB_DEFAULT=2 > /etc/default/grub.d/60-provider.cfg; update-grub
не видно, какое ядро|echo GRUB_DEFAULT=saved > /etc/default/grub.d/60-provider.cfg; echo saved_entry=gnulinux-6.8.0-90-generic-advanced-1111 > /boot/grub/grubenv; update-grub
SIGNS
}
while IFS='|' read -r text command; do
  world "firewall=● включён, в вайт-листе: 2"
  echo "$command" > "$WHERE/during"
  work
  check "lost during the update ($command): no restart, and it says why" found "0 Перезагружать нельзя: " "$text"
  rm "$WHERE/during"; work # once more, now with nothing to install
  check "... the second try finds the same" found "0 Перезагружать нельзя: " "$text"
  contains "... the page still says that it is not finished" "$(update_now)" "✘ не закончено"
done < <(signs)
while IFS='|' read -r text command; do
  case $text in *"а теперь"* | *"не те адреса"* | *"не так"* | *"не тот"* | Firewall*) continue ;; esac # these need something to compare with
  world; bash -c "$command"
  work
  check "lost before the update ($command): refused, and it says why" found "0 Уже сейчас " "$text"
  same "... nothing changed" "0 no" "$(grep -cE '^(dpkg|apt-get (purge|upgrade))' "$CALLS") $([ -e "$UPDATE" ] && echo yes || echo no)"
done < <(signs)

fi; if [ "${1:-}" != signs ]; then

# ---------- it goes on ----------

world "containers=secret-box"; echo 'echo "Port 2200" > /etc/ssh/sshd_config.d/00-x.conf; echo 2200 > $WHERE/listens; : > $WHERE/containers' > "$WHERE/during"
work; before=$(cat "$UPDATE/before")
rm "$WHERE/during" /etc/ssh/sshd_config.d/00-x.conf; echo 22 > "$WHERE/listens"
SAID=$(login "1 1")
contains "the port is put back: 'continue' ends with the restart" "$(restarts) $SAID" "1 "
same "... the state from before is still the one from before the first try" "$before" "$(cat "$UPDATE/before")"
rebooted; SAID=$(login "1")
contains "... the journal only counts it" "$(cat "$JOURNAL")" "Контейнеры: ▲ не поднялось 1"
contains "... the container that the first try has stopped is missed" "$SAID" "▲ не поднялись: secret-box"
contains "... all packages count, also those of the first try" "$SAID" "✔ обновлено 3"
world; echo 'touch $WHERE/no-route' > "$WHERE/during"; work
SAID=$( (ITEMS="" apply security) 2>&1)
contains "items 2 and 3 wait for the end of the update" "$SAID" "Сначала закончи обновление: пункт 1."
world; work; echo second > "$BOOT_ID" # GRUB has started the old kernel
SAID=$(login "0" | tr '\n' ' ')
contains "another kernel than the checked one: not finished" "$SAID" "Работает старое ядро $KERNEL_1, а не $KERNEL_2."
lacks "... and not 'the server works, do not restart it'" "$SAID" "пока это не исправлено"
world; work; rm -f "$UPDATE/restart"
contains "broken off in the middle: it says so" "$(login "0")" "✘ Обновление прервано"
world busy=2; work
same "another installation begins just before the restart: checked again, then restarted" "1 2" "$(restarts) $(grep -c 'Проверяю ядро' "$WORK/steps")"
world "busy=1 2 3"; work
same "it runs before the checks: nothing in /boot is touched until it has ended" "update-grub busy busy busy update-grub systemctl reboot" "$(sed '1,/^apt-get upgrade$/d' "$CALLS" | grep -xE 'busy|update-grub|systemctl reboot' | paste -sd ' ')"
world half-at=1 "busy=2 3" ready-at=4; work
same "it begins during the checks and has a package half installed: that is no result, checked again when it has ended" "1 2" "$(restarts) $(grep -c 'Проверяю ядро' "$WORK/steps")"
world no-answer; work; same "without systemd-logind nobody can forbid a restart, and nobody can be asked" 1 "$(restarts)"
world; mkdir -p /var/lib/dpkg
python3 -c 'import fcntl, sys, time; f = open(sys.argv[1], "w"); fcntl.lockf(f, fcntl.LOCK_EX); print("held", flush=True); time.sleep(60)' /var/lib/dpkg/lock > "$BASE/held" & holder=$!
for _ in {1..50}; do [ ! -s "$BASE/held" ] || break; command sleep 0.1; done
same "the lock of dpkg, as the kernel shows it: somebody has it" "held yes" "$(cat "$BASE/held") $(if busy; then echo yes; else echo no; fi)"
kill "$holder"; wait "$holder" 2> /dev/null
same "... nobody has it" no "$(if busy; then echo yes; else echo no; fi)"
world busy=2; echo 'x' > "$WHERE/late-kernel"; work
same "... and this one has brought another kernel: that is the one that is expected afterwards" "1 6.8.0-99-generic" "$(restarts) $(sed -n 's/^NEXT_KERNEL=//p' "$UPDATE/restart")"
world busy=2 half-at=2; work
check "... or it has left a package half installed: no restart" found "0 Перезагружать нельзя: " "не закончена установка пакетов"
same "... what was checked before the refusal does not hold any longer" no "$([ -e "$UPDATE/restart" ] && echo yes || echo no)"
rebooted; contains "... somebody restarts the server by hand: still not finished" "$(login "0")" "✘ Обновление не закончено"
world; work; echo "Не настраивается пакет vim." > "$UPDATE/fault"; rebooted
contains "a later fault counts more than an earlier check" "$(login "0")" "✘ Обновление не закончено"
world busy=always; work; rebooted; rm "$WHERE/busy"; SAID=$(login "1 1" | tr '\n' ' ')
contains "the server was always busy, then somebody restarts it: what the page says is still true" "$SAID" "Скрипт не смог перезагрузить сервер: он всё время занят"
same "... and 'continue' checks everything and restarts" 1 "$(restarts)"
world no-rebuild; echo vim 9.2 Ubuntu:24.04/noble-updates > "$WHERE/offers"; echo the only one > "/boot/initrd.img-$KERNEL_1"; echo "touch \$WHERE/bad-start-$KERNEL_1" > "$WHERE/during"; work
contains "a start file that cannot be read, and no new one can be made: no restart" "$(restarts) $(fault)" "0 Перезагружать нельзя: у ядра $KERNEL_1 не читается стартовый файл"
same "... the one that is there stays: perhaps only the reader has failed" "the only one" "$(cat "/boot/initrd.img-$KERNEL_1")"
XANMOD=6.18.71-x64v3-xanmod1
world; echo x > "/boot/vmlinuz-$XANMOD"; work
contains "the new kernel of item 3 was never finished: refused" "$(fault) $(restarts)" "Новое ядро установлено не до конца. Сначала пункт 3. 0"
world kernel=6.18.69-x64v3-xanmod1; echo x | tee /boot/{vmlinuz,initrd.img}-6.18.69-x64v3-xanmod1 > /dev/null; echo 6.18.69-x64v3-xanmod1 > "$KERNEL_OK"; update-grub
echo "linux-image-$XANMOD 6.18.71 XanMod:bookworm new" > "$WHERE/offers"; work
same "a newer kernel of item 3: checked, so it counts as finished" "1 $XANMOD" "$(restarts) $(cat "$KERNEL_OK")"
for saved in "" saved_entry=gnulinux-simple-1111; do
  world; echo GRUB_DEFAULT=saved > /etc/default/grub.d/60-provider.cfg; echo "$saved" > /boot/grub/grubenv; update-grub; work
  same "the default is the saved entry, and that is the first one (${saved:-nothing saved}): updated like any other server" "1 $KERNEL_2" "$(restarts) $(sed -n 's/^NEXT_KERNEL=//p' "$UPDATE/restart")"
done
world "kernel=$XANMOD"; echo x | tee /boot/{vmlinuz,initrd.img}-"$XANMOD" > /dev/null; echo GRUB_DEFAULT=saved > /etc/default/grub.d/60-provider.cfg; echo saved_entry=gnulinux-old > /boot/grub/grubenv
(kernel_first) > /dev/null 2>&1; echo "linux-image-7.0.0-56-generic 1 Ubuntu:24.04/noble-updates new" > "$WHERE/offers"; work
same "the new kernel of item 3 is the default, although another choice is still saved: updated, and it starts again" "1 $XANMOD" "$(restarts) $(sed -n 's/^NEXT_KERNEL=//p' "$UPDATE/restart")"
world; mkdir -p "${BOOT_ORDER%/*}"; touch "$BOOT_ORDER"
contains "the page names the kernel that will start. Our order, but no such kernel is left" "$(page "0")" "▲ $KERNEL_1 → $KERNEL_2"
while IFS='|' read -r order waits row; do # with the order of item 3 the kernels of XanMod come first, whatever their number is
  world "kernel=$XANMOD"; echo x > "/boot/vmlinuz-$XANMOD"
  if [ -n "$order" ]; then mkdir -p "${BOOT_ORDER%/*}"; touch "$BOOT_ORDER"; fi
  for name in $waits; do echo "linux-image-$name 1 Ubuntu:24.04/noble-updates new"; done > "$WHERE/offers"
  same "the page names the kernel that will start. ${order:-No order}, waiting: $waits" "${row:+▲ $XANMOD → $row}" "$(page "0" | grep -oE '▲ [^ ]+ → [^ ]+')"
done <<'EOF'
our order|7.0.0-56-generic|
our order|6.8.0-95-generic|
our order|7.0.0-56-generic 6.18.72-x64v3-xanmod1|6.18.72-x64v3-xanmod1
|7.0.0-56-generic 6.18.72-x64v3-xanmod1|7.0.0-56-generic
|6.8.0-95-generic|
EOF
rm -f "$BOOT_ORDER"
world busy=always; work; (update_steps() { :; }; update_work) > /dev/null 2>&1; echo second > "$BOOT_ID"
contains "a second try that breaks off: neither the reason of the first one nor 'updated'" "$(login "0")" "✘ Обновление прервано"
world no-start-file; work
same "the new kernel came without its start file: it is built, then the restart" "1 yes" "$(restarts) $([ -e "/boot/initrd.img-$KERNEL_2" ] && echo yes)"
world no-systemd; SAID=$(page "1" 2>&1)
contains "systemd does not start the work: it says so" "$SAID" "✘ Обновление не началось, ничего не изменено."
world; touch "$CALLS.update-runs"; echo "01:00  Ставлю пакеты" > "$WORK/steps"
(command sleep 1; rm "$CALLS.update-runs") &
SAID=$( (watch_update) 2>&1 < /dev/null)
contains "somebody who logs in meanwhile sees that it runs" "$SAID" "Обновление идёт"
contains "... and what has been done so far" "$SAID" "01:00  Ставлю пакеты"

# ---------- what is waiting, and what stays out ----------

counted() { (apt-get() { awk -v name="$SYSTEM" '/^==/ { on = $2 == name } on' "$HERE/apt-says.txt"; }; apt-mark() { :; }; old_kernels() { :; }; count; "$@"); } # the real words of apt on $SYSTEM
numbers() { echo "$(grep -c . <<< "$NEWS") $(grep -c ^Без <<< "$NEWS") $(paste -sd ' ' <<< "$NEW_KERNEL")$HELD$BLOCKED"; }
while read -r SYSTEM text; do same "the real apt of $SYSTEM: how many, how many for security, new kernels" "$text" "$(counted numbers)"; done <<'EOF'
ubuntu-22.04 6 5 5.15.0-217-generic 6.18.71-x64v3-xanmod1
ubuntu-24.04 6 2 6.18.71-x64v3-xanmod1 6.8.0-163-generic
ubuntu-26.04 4 2 7.0.0-56-generic
debian-12 5 3 6.1.0-60-cloud-amd64
debian-13 3 3 6.12.123+deb13-amd64
EOF
list() { echo "$NEWS"; }
same "... every line: group, name, old and new version" 'Безопасность|login|1:4.13+dfsg1-4ubuntu3.2|1:4.13+dfsg1-4ubuntu3.4|
Безопасность|vim-common|2:9.1.0016-1ubuntu7.20|2:9.1.0016-1ubuntu7.22|
Ядро|linux-image-6.18.71-x64v3-xanmod1||6.18.71-x64v3-xanmod1-0~20261225.g79db182|
Ядро|linux-image-6.8.0-163-generic||6.8.0-163.163|
Ядро|linux-image-virtual|6.8.0-155.155|6.8.0-163.163|
Ядро|linux-xanmod-lts-x64v3|1|6.18.71-xanmod1-0|' "$(SYSTEM=ubuntu-24.04; counted list)"

world; printf '%s\n' "vim 9.2 Ubuntu:24.04/noble-updates phased" "nano 8 Ubuntu:24.04/noble-updates held" "curl 8 Ubuntu:24.04/noble-updates conflict" > "$WHERE/offers"
printf '%s\n' "nano 7 ii" "curl 7 ii" >> "$WHERE/installed"
SAID=$(page "0")
contains "nothing can be installed, but not all is up to date" "$SAID" "▲ из того, что видно, ставить нечего"
contains "... held by the user" "$SAID" "▲ nano"
contains "... would need a removal" "$SAID" "▲ curl, мешают другие пакеты"
contains "... Ubuntu gives it out step by step" "$SAID" "○ 1, Ubuntu раздаёт их постепенно"
echo "libc6 2.39-2 Ubuntu:24.04/noble-security" >> "$WHERE/offers"; work
same "... none of them is touched, nothing is removed" "1 7 7 9.1 0" "$(restarts) $(for name in nano curl vim; do awk -v name=$name '$1 == name { printf "%s ", $2 }' "$WHERE/installed"; done)$(grep -c REMOVED "$CALLS")"
for case in "silent=x.example.com|не отвечает" "silent-file|один из источников, его обновлений не видно" "policy=nothing|исправлений безопасности" "held|nano" "conflict|мешают другие пакеты"; do
  world "${case%%|*}"; : > "$WHERE/offers"
  case $case in held* | conflict*) echo "nano 8 Ubuntu:24.04/noble ${case%%|*}" > "$WHERE/offers"; echo "nano 7 ii" >> "$WHERE/installed" ;; esac
  SAID=$(page "0"); lacks "nothing waits, but something is not visible (${case%%|*}): never 'up to date'" "$SAID" "всё свежее"
  contains "... it says what" "${SAID,,}" "${case#*|}"
done
world bad-list; SAID=$(set -e; page "0"; echo "THE MENU GOES ON")
contains "a mistake in the list of the sources: the page says that apt cannot count, and the menu goes on" "$(tr '\n' ' ' <<< "$SAID")" "✘ apt не может посчитать обновления: причина только в node-setup.log."
contains "... and the menu goes on" "$SAID" "THE MENU GOES ON"
world; echo "     release v=26.04,o=Ubuntu,a=resolute,n=resolute,l=Ubuntu" > "$WHERE/policy"
work; contains "the sources have another version of the system: refused" "$(fault) $(restarts)" "другая версия системы: resolute, а здесь noble. Скрипт её не меняет. 0"
world; echo "     release v=1,o=Ubuntu,a=x,n=secret.example.com,l=x" > "$WHERE/policy"
work; contains "... a name that is no code name stays out of the journal" "$(cat "$JOURNAL")" "другая версия системы: неизвестная"
world; echo "     release o=XanMod,a=releases,n=bookworm,l=XanMod" > "$WHERE/policy"
work; same "... the code name of another source does not matter" 1 "$(restarts)"
world; touch "$CALLS.starting"; work; contains "the server is still starting: refused" "$(fault)" "Сервер ещё запускается"
world; touch /run/reboot-required; : > "$WHERE/offers"
contains "all is installed, only the restart is missing" "$(update_now) $(page "0")" "▲ нужна перезагрузка"
SAID=$(page "1"); same "... the button does only that" "1 0" "$(restarts) $(grep -c 'apt-get upgrade$' "$CALLS")"

# ---------- old kernels ----------

old() { # <packages that apt no longer needs> <kernels on the disk> [mark] ...: the update with the page before it
  local name
  world "${@:3}"; echo "${1// /$'\n'}" > "$WHERE/old"
  for name in $2; do echo x | tee "/boot/vmlinuz-$name" "/boot/initrd.img-$name" > /dev/null; done
  for name in $1; do echo "$name 1 ii" >> "$WHERE/installed"; done
  update-grub
  SAID=$(page "1")
}
old "linux-image-6.8.0-70-generic linux-modules-6.8.0-70-generic" "6.8.0-70-generic 6.8.0-80-generic"
contains "an old kernel: the page names it" "$SAID" "○ удалит 6.8.0-70"
same "... it goes, and the restart comes" "0 1" "$(grep -c '6.8.0-70' "$WHERE/installed") $(restarts)"
old "linux-image-$KERNEL_1" "6.8.0-80-generic"
lacks "the running kernel is never named" "$SAID" "удалит"
old "linux-image-6.8.0-70-generic linux-image-$KERNEL_1 linux-image-$KERNEL_2" "6.8.0-70-generic 6.8.0-80-generic $KERNEL_2"
same "... nor the one that starts next, also if there are more than two" "удалит 6.8.0-70" "$(grep -o 'удалит.*' <<< "$SAID")"
old "linux-image-6.8.0-70-generic" "6.8.0-70-generic"
lacks "two kernels have to stay" "$SAID" "удалит"
old "linux-image-6.8.0-70-generic nginx" "6.8.0-70-generic 6.8.0-80-generic"
same "what is no kernel stays" "1" "$(grep -c '^nginx' "$WHERE/installed")"
old "linux-image-6.8.0-70-generic" "6.8.0-70-generic 6.8.0-80-generic" takes-more
lacks "something else would go with it: nothing is removed" "$SAID" "удалит"
old "linux-image-6.8.0-70-generic" "6.8.0-70-generic 6.8.0-80-generic" no-purge
contains "it cannot be removed: no restart" "$(restarts) $(fault)" "0 Старые ядра не удаляются: на диске нет места."
world; echo linux-image-6.8.0-70-generic > "$WHERE/old"; echo x | tee /boot/{vmlinuz,initrd.img}-6.8.0-{70,80}-generic > /dev/null; agree; sed -i "s/^SHOWN_OLD=.*/SHOWN_OLD=linux-image-6.8.0-60-generic/" "$WORK/shown"; (update_work) > /dev/null 2>&1
same "what no page has named stays" "0 1" "$(grep -c '^apt-get purge' "$CALLS") $(restarts)"

# ---------- GRUB and the page after the update ----------

world; mkdir -p "${BOOT_ORDER%/*}"; echo "# mine" > "$BOOT_ORDER"; echo "GRUB_DEFAULT=0" > /etc/default/grub.d/10-mine.cfg; work
same "of GRUB it writes only the time of the menu" "# mine GRUB_DEFAULT=0 GRUB_TIMEOUT=5" "$(cat "$BOOT_ORDER") $(cat /etc/default/grub.d/10-mine.cfg) $(grep -x 'GRUB_TIMEOUT=5' "$BOOT_MENU")"
rm -f /etc/default/grub.d/10-mine.cfg "$BOOT_ORDER"
world "firewall=● включён, в вайт-листе: 2" "containers=secret-box"; work; rebooted; echo "▲ выключен" > "$WHERE/firewall"
SAID=$(login "1")
contains "something is not as before: old and new, with a ▲" "$SAID" "▲ было: включён, в вайт-листе: 2, стало: выключен"
contains "... all containers run again" "$SAID" "✔ снова работают все 1"
world
same "a second start of the service while one runs does nothing" "1 0" "$(exec 8> /run/node-setup.lock; command flock -n 8; flock() { command flock -n 9; }; (update_work) > /dev/null 2>&1; echo "$? $(grep -c apt-get "$CALLS")")"
world; printf '%s\n' "a no" "b on-failure" "c always" "d unless-stopped" > "$WHERE/containers"
contains "containers without a rule for the restart: the page of the update names them" "$(page "0")" "▲ сами не поднимутся: a, b, у них"
contains "... the page before the restart of items 2 and 3 too" "$(ANSWERS="0 0"; ITEMS="settings " KERNEL="" OLD_PORT=22 PORT=22 SESSION=""; restart_page 2>&1)" "▲ сами не поднимутся: a, b, у них"

fi

cat "$JOURNAL" >> "$BASE/journals"
same "nothing private in the journal of all these updates" "" "$(leaked "$BASE/journals")"

summary "update${1:+-$1}"
