#!/usr/bin/env bash
# What live-check.sh says about the counters of the firewall. Its rows about the site are in self-steal.sh, whole servers in vm.sh. See server.sh
#   tests/counters.sh
# shellcheck disable=SC1091,SC2154 # sourced file, with its variables
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"

# UP: the rules are never older than the last start, and the computers of GitHub have only just started. CARD: here is no other one to look at
sed -e 's/^WINDOW=20 /WINDOW=1 /' -e 's/^UP=.*/UP=1000000/' -e 's/^CARD=.*/CARD=lo/' "$HERE/../live-check.sh" > "$BASE/live"
cat > "$BASE/bin/nft" <<'STUB'
#!/bin/sh
case "$*" in
  "list counters table inet sysfilter") [ ! -e "$CALLS.no-counters" ] || exit 1; ! rm "$CALLS.not-once" 2> /dev/null || exit 1; printf 'counter %s {\npackets %s bytes 1\n}\n' other 7 foreign 650; [ -e "$CALLS.no-broken" ] || printf 'counter broken {\npackets 30 bytes 1\n}\n' ;;
  *"list table inet sysfilter") echo "table inet sysfilter {" ;;
esac
STUB
chmod +x "$BASE/bin/nft"; mkdir -p "${RULES%/*}"
counted() { touch -d "$1 seconds ago" "$RULES"; bash "$BASE/live" 2>&1 | sed -n '/^== Что отброшено/,/^== Итог/p' | grep -v '^== Итог'; } # <seconds since the rules were loaded>
text=$(counted 130)
contains "counters: two minutes are two, not three" "$text" "Не этому серверу: 650 за 2 мин, это "
rate=$(sed -n 's/.*за 2 мин, это \([0-9]*\) в минуту.*/\1/p' <<< "$text")
check "counters: ... 650 in them are about 300 in a minute (${rate:-nothing})" test "${rate:-0}" -gt 240 -a "${rate:-0}" -le 300
check "counters: in the first two minutes it counts seconds" grep -qE 'Не этому серверу: 650 за [5-9][0-9] с, это [4-7][0-9]{2} в минуту' <<< "$(counted 50)"
contains "counters: ... the others are there" "$text" "Закрытые порты: 7, ping 0"
contains "counters: ... and what came in the last seconds" "$text" "обрывков 0, не этому серверу 0: рассылки 0"
touch "$CALLS.no-broken"
contains "counters: one of these two is not there: no 0 in its place" "$(counted 130)" "секунд: рассылки 0"
rm "$CALLS.no-broken"; touch "$CALLS.not-once"
contains "counters: the first of two readings fails: not everything since the start counts as new" "$(counted 130)" "секунд: рассылки 0"
touch "$CALLS.no-counters"; text=$(counted 130)
contains "counters: they cannot be read: it says so" "$text" "NONE Счётчики: прочитать не вышло"
lacks "counters: ... and does not show them as 0" "$text" "Закрытые порты"
contains "counters: ... the packets that it has seen itself are there" "$text" "секунд: рассылки 0"

summary counters
