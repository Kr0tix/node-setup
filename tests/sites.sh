#!/usr/bin/env bash
# The ready sites of item 5: the table in the script, the files in sites/, and what a visitor gets when the script makes a site of them. See server.sh
#   tests/sites.sh
# shellcheck disable=SC1090,SC1091,SC2034,SC2153 # sourced files; variables for the functions of the script, and its table
HERE=$(cd "$(dirname "$0")" && pwd)
export NODE_SETUP_SOURCE=file://$HERE/..
source "$HERE/server.sh"
LOG=$BASE/log JOURNAL=$BASE/journal FACE=""
if [ "${#SITES[@]}" = 0 ]; then bad "sites: the table in the script is empty"; summary sites; exit 1; fi

# ---------- the table ----------

column() { printf '%s\n' "${SITES[@]}" | cut -d '|' -f "$1"; }
same "table: every line has its five fields, the words are short enough for the menu" "" "$(export LC_ALL=C.UTF-8; printf '%s\n' "${SITES[@]}" | grep -vE '^[a-z]+\|[0-9a-f]{64}\|(ru|en)\|[^|]{1,20}\|[^|]{1,40}$')"
same "table: no name of a file or in the menu twice" "" "$(column 1 | sort | uniq -d)$(column 4 | sort | uniq -d)"
for language in ru en; do
  count=$(column 3 | grep -c "^$language$")
  check "table: two to ten sites in $language ($count)" test "$count" -ge 2 -a "$count" -le 10
done
same "table: every file in sites/ stands in it, and the other way round" "$(column 1 | sort)" "$(cd "$HERE/../sites" && printf '%s\n' *.tpl | sed 's/\.tpl$//' | sort)"
same "table: the checksum of fill.sh" "$FILL_SHA256" "$(sha256sum < "$HERE/../sites/fill.sh" | cut -d ' ' -f 1)"

# ---------- every site, made three times with other random numbers ----------

files() { find "$1" -type f "${@:2}" -print0 | sort -z; } # <folder> [condition of find]
pages_of() { # <name>
  local sum language first folder run text
  IFS='|' read -r _ sum language _ <<< "$(site_line "$1")"
  same "$1: the checksum" "$sum" "$(sha256sum < "$HERE/../sites/$1.tpl" | cut -d ' ' -f 1)"
  same "$1: no word that gives the server away, in any of its texts" "" "$(grep -oiE '.{0,20}(vpn|proxy|xray).{0,20}' "$HERE/../sites/$1.tpl")"
  for run in 1 2 3; do
    CADDY=$BASE/made/$1-$run
    try new_site "$1" > "$BASE/said-$1-$run" 2>&1
    same "$1, $run: the script makes it" 0 "$RC"
    folder=$CADDY/www/current
    [ -e "$folder/index.html" ] || continue
    folder=$(realpath "$folder")
    same "$1, $run: UTF-8, and no line end of Windows" "" "$(files "$folder" -not -name '*.png' -not -name '*.ico' | while IFS= read -rd '' file; do if ! iconv -f utf-8 -t utf-8 "$file" > /dev/null 2>&1 || grep -q $'\r' "$file"; then echo "${file#"$folder"}"; fi; done)"
    same "$1, $run: the pages say their language" "" "$(files "$folder" -name '*.htm*' | xargs -0 grep -LE "<html lang=[\"']?$language")"
    same "$1, $run: the page for a wrong address works at any depth" "" "$(grep -oE '(href|src)="[^"]*"' "$folder/404.html" | grep -vE '="(/|#|data:)')"
    # Not in a random key, {{letters 42}}: one in 700 has "vpn" in it by chance. What stands in the template itself was looked at above
    same "$1, $run: no word that gives the server away" "" "$(files "$folder" | xargs -0 sed -E 's/[A-Za-z0-9]{42,}/KEY/g' | grep -aoiE '.{0,20}(vpn|proxy|xray).{0,20}')"
    text=$(files "$folder" | LC_ALL=C.UTF-8 xargs -0 grep -lP '\p{Cyrillic}')
    if [ "$language" = en ]; then same "$1, $run: no Russian letter" "" "$text"; continue; fi
    same "$1, $run: Russian words only in files for which Caddy names the charset" "" "$(grep -vE '\.(html?|css|js|txt|svg)$' <<< "$text")"
    same "$1, $run: no English month or day" "" "$(files "$folder" -name '*.htm*' | xargs -0 grep -owhE 'Jan(uary)?|Feb(ruary)?|Mar(ch)?|Apr(il)?|May|June?|July?|Aug(ust)?|Sep(tember)?|Oct(ober)?|Nov(ember)?|Dec(ember)?|(Mon|Tues?|Wed(nes)?|Thu(rs)?|Fri|Sat(ur)?|Sun)(day)?' | sort -u)"
  done
  first=$(cat "$BASE/made/$1-1/www/current/index.html" 2> /dev/null)
  check "$1: two servers never have the same page" test -n "$first" -a "$first" != "$(cat "$BASE/made/$1-2/www/current/index.html" 2> /dev/null)"
}
for name in $(column 1); do pages_of "$name" > "$BASE/result-$name" & done
wait
cat "$BASE"/result-* | tee "$BASE/all"
same "every site was looked at to the end" "$(column 1 | wc -l)" "$(grep -c ': two servers never have' "$BASE/all")"
PASSED=$((PASSED + $(grep -c ^PASS "$BASE/all"))) FAILED=$((FAILED + $(grep -c ^FAIL "$BASE/all")))
same "the random number is not in the log: with it anybody could make the same page" "" "$(grep -E '[0-9]{6,} [0-9]{9,}' "$LOG")"

summary sites
