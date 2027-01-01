#!/usr/bin/env bash
# Everything that needs no virtual machine, side by side, in up to two minutes. Needs root, changes nothing outside.
#   sudo tests/run.sh [folder for the full outputs and the pictures of the pages] [part] ...
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$(realpath -m "${1:-/tmp/node-setup-tests}")
PARTS=("${@:2}")
ALL=(syntax texts files-plain files-static files-ifupdown files-rest optimization docker self-steal-{first,site,ready,own,old,rest,page} sites counters menu menu-plain pages update update-{signs,real} journal limits-open limits-rest)
[ "${#PARTS[@]}" != 0 ] || PARTS=("${ALL[@]}")
mkdir -p "$OUT"
export PATH=$PATH:/usr/sbin:/sbin

syntax() {
  source "$HERE/lib.sh"
  local file
  for file in "$HERE"/../*.sh "$HERE"/*.sh; do
    check "syntax: $(basename "$file")" bash -n "$file"
    if command -v shellcheck > /dev/null; then check "shellcheck: $(basename "$file")" shellcheck -x -P "$HERE" "$file"; fi
  done
  for file in "$HERE"/../cfreg.py "$HERE"/*.py; do check "syntax: $(basename "$file")" python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$file"; done
  same "cfreg.py is the version that the script expects" "$(sed -n 's/^CFREG_SHA256=//p' "$HERE/../node-setup.sh")" "$(sha256sum < "$HERE/../cfreg.py" | cut -d' ' -f1)"
  same "live-check.sh knows the node-setup.sh next to it" "$(sed -n 's/^VERSION=//p' "$HERE/../node-setup.sh") $(sha256sum < "$HERE/../node-setup.sh" | cut -d' ' -f1)" "$(sed -nE 's/^(FOR|SHA256)=([^ ]+) .*/\2/p' "$HERE/../live-check.sh" | paste -sd ' ')"
  same "the groups of the workflow have every part once" "$(printf '%s\n' "${ALL[@]}" | sort)" "$(sed -n 's/^ *parts: //p' "$HERE/../.github/workflows/test.yml" | tr ' ' '\n' | sort)"
  summary syntax
}

part() { # <name>: its results come out as soon as it has ended, in one piece. So a run that is broken off shows what was still at work
  local began=$SECONDS code
  case $1 in
    syntax) syntax ;;
    menu* | pages) bash "$HERE/${1%-*}.sh" "$OUT/$1" "${1#*-}" ;;
    *-*) bash "$HERE/${1%-*}.sh" "${1##*-}" ;;
    *) bash "$HERE/$1.sh" ;;
  esac > "$OUT/$1.txt" 2>&1
  code=$?
  {
    flock 9
    grep -E '^(PASS|FAIL|SKIP|SAME|SUMMARY)  ' "$OUT/$1.txt"
    grep -q '^SUMMARY' "$OUT/$1.txt" || { echo "FAIL  $1 did not come to its end. The last lines:"; tail -n 5 "$OUT/$1.txt"; }
    echo "$1: exit code $code, $((SECONDS - began)) s" >> "$OUT/times"
  } 9> "$OUT/lock"
}

: > "$OUT/times"
echo "Side by side: ${PARTS[*]}"
for name in "${PARTS[@]}"; do part "$name" & done
wait
echo "All ${#PARTS[@]} have ended"
cat "$OUT/times"
! grep -v 'exit code 0,' "$OUT/times" > /dev/null
