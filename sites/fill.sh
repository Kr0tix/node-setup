#!/usr/bin/env bash
# Makes a finished static site out of one site.tpl. Only bash 5.1 or newer, mkdir, sort, find and touch are needed.
#   fill.sh <site.tpl> <new folder> [seed] [time]
# The same seed and time (seconds since 1970) give the same site again.
#
# The format:
#   @@ words                       lines "key: a | b | c". "k1, k2: a ~ b | c ~ d" keeps values together. "12..40" is a number between
#   @@ part KEY                    a value with many lines; the same KEY again is one more value to choose from
#   @@ file PATH [for i KEY]       a file of the site, or one for every i
#   {{key}} {{key#2}} {{key#i}}    the first, second, i-th value in shuffled order, never the same twice; {{key%i}} begins again at the end, {{key#i+1}} is the next one of the loop; {{key[i]}} is key1, key2 and so on
#                                  "300..400 - 5..20": every further one is smaller by 5 to 20, with "+" larger. "key!: a | b" is not shuffled
#   {{for i 8}} ... {{end i}}      repeats, {{i}} is the number; the count may be a key
#   {{time k}} seconds as 1:05     {{date 12}} {{iso k}} {{year k}} {{month k}}   so many days before the installation; {{date k 3}}: the last Wednesday before it
#                                  {{date.x 12}} takes its form from the key x. In a form, <names:%m> is the value of "names!" with the number of the month, for other languages
#   {{n k one|few|many}}           a number and the word that agrees with it, as Slavic languages need it: 21 one, 22 few, 25 many
#   {{sum a b c}}                  adds numbers and writes 12 400
#   {{calc a * 24 / b}}            whole numbers, written in groups too; {{calc.1 a * 10 / b}} the last digit behind the value of "point" (or a point): 1,7
#   {{xy a * 50 - 60}}             the same without groups, for drawings and sizes; may be below zero
#   {{let x a * 50}} {{let x#i a}}  writes nothing, keeps the number for {{x}}, {{x#i}}, {{x#i+1}} and for key[x]
#   {{hex 64}} {{letters 43}}      so many random signs; {{hex 64 x}} is the same wherever x stands again
#   "last 08-13" as a value        days since that day came last, for {{date k}} and the like
set -euo pipefail

declare -A POOL SIZE LEAD FIXED PARTS ORDER DRAWN AT # values, how many, first key of the row, not shuffled, written as parts, order, numbers and signs already drawn, loops
DEPTH=0
declare -a PATHS BODIES LOOPS LOOPVARS

stop() { echo "fill.sh: $*" >&2; exit 1; }

trim() { T=${1#"${1%%[![:space:]]*}"}; T=${T%"${T##*[![:space:]]}"}; }

add() { # key, first key of the row, value
  local key=${1%!}
  SIZE[$key]=$((${SIZE[$key]:-0} + 1)); LEAD[$key]=${2%!}; POOL[$key,${SIZE[$key]}]=$3
  if [[ $2 == *! ]]; then FIXED[${2%!}]=1; fi
}

words() { # one line "keys: values"
  local keys=() row rest="${1#*:} | " cells key T
  IFS=, read -ra keys <<< "${1%%:*}"
  for key in "${!keys[@]}"; do trim "${keys[key]}"; keys[key]=$T; [ -z "${SIZE[${T%!}]:-}" ] || stop "used twice: $T"; done
  while [ -n "$rest" ]; do
    row=${rest%%" | "*}; rest=${rest:${#row}+3}; cells="$row ~ "
    for key in "${keys[@]}"; do
      [ -n "$cells" ] || stop "too few values for $key: $row"
      row=${cells%%" ~ "*}; cells=${cells:${#row}+3}; trim "$row"
      add "$key" "${keys[0]}" "$T"
    done
    [ -z "$cells" ] || stop "too many values: ${1%%:*}: $cells"
  done
}

shuffle() { # the same order for all keys of a row
  local key n i j swap order
  for key in $(printf '%s\n' "${!SIZE[@]}" | sort); do
    [ "${LEAD[$key]}" = "$key" ] || continue
    n=${SIZE[$key]}; order=()
    for ((i = 1; i <= n; i++)); do order+=("$i"); done
    for ((i = n - 1; i > 0 && !${FIXED[$key]:-0}; i--)); do j=$((RANDOM % (i + 1))); swap=${order[i]}; order[i]=${order[j]}; order[j]=$swap; done
    ORDER[$key]="${order[*]}"
  done
}

draw() { # key, n -> V, for keys that hold numbers
  local key=$1 n=$2 low high sign small big i step
  read -r low high sign small big <<< "${POOL[$key,1]//../ }"
  if [ -z "$sign" ]; then
    [ -n "${DRAWN[$key#$n]:-}" ] || DRAWN[$key#$n]=$((low + RANDOM % (high - low + 1)))
  else
    [ -n "${DRAWN[$key#1]:-}" ] || DRAWN[$key#1]=$((low + RANDOM % (high - low + 1)))
    for ((i = 2; i <= n; i++)); do
      [ -z "${DRAWN[$key#$i]:-}" ] || continue
      step=$((small + RANDOM % (big - small + 1)))
      if [ "$sign" = - ]; then step=-$step; fi
      DRAWN[$key#$i]=$((${DRAWN[$key#$((i - 1))]} + step))
    done
  fi
  V=${DRAWN[$key#$n]}
}

value() { # key, key#2, key#i, key#i+1, key%i, key[i] -> V
  local key n=1 plus=0 order
  if [[ $1 == *"["*"]"* ]]; then n=${1#*"["}; set -- "${1%%"["*}${AT[${n%%"]"*}]}${1#*"]"}"; n=1; fi
  key=${1%%[#%]*}
  if [ "$key" != "$1" ]; then
    n=${1:${#key}+1}
    if [[ $n == *+* ]]; then plus=${n#*+}; n=${n%+*}; plus=$(((AT[$n] + plus - 1) % AT[$n.count] + 1)); fi
    n=${AT[$n]:-$n}
    if [ "$plus" != 0 ]; then n=$plus; fi
  fi
  [ -n "${SIZE[$key]:-}" ] || stop "unknown key: $1"
  [[ $n =~ ^[0-9]+$ ]] || stop "no such loop: $1"
  if [[ ${POOL[$key,1]} =~ ^[0-9]+\.\.[0-9]+(\ [+-]\ [0-9]+\.\.[0-9]+)?$ ]]; then draw "$key" "$n"; return 0; fi
  if [[ $1 == *%* ]]; then n=$(((n - 1) % SIZE[$key] + 1)); fi
  [ "$n" -le "${SIZE[$key]}" ] || stop "only ${SIZE[$key]} values: $1"
  read -ra order <<< "${ORDER[${LEAD[$key]}]}"
  V=${POOL[$key,${order[n-1]}]}
  if [[ $V =~ ^last\ ([0-9]{2})-([0-9]{2})$ ]]; then since "${BASH_REMATCH[1]}-${BASH_REMATCH[2]}"; fi
}

since() { # month-day -> V, days since that day came last
  local days text
  for ((days = 0; days < 366; days++)); do
    printf -v text '%(%m-%d)T' $((TODAY - days * 86400))
    if [ "$text" = "$1" ]; then V=$days; return 0; fi
  done
  stop "no such day: $1"
}

signs() { # hex|letters, how many[, name] -> V
  local all=0123456789abcdef i
  if [ "$1" = letters ]; then all=ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789; fi
  V=""; if [ -n "${3:-}" ]; then V=${DRAWN["$*"]:-}; fi
  if [ -z "$V" ]; then for ((i = 0; i < $2; i++)); do V+=${all:RANDOM % ${#all}:1}; done; fi
  if [ -n "${3:-}" ]; then DRAWN["$*"]=$V; fi
}

calc() { # calc|calc.1|xy, then keys, numbers and + - * / ( ) % with spaces between -> V
  local sum="" part last point=. n
  for part in "${@:2}"; do
    if [[ $part == [-+*/%\(\)] ]]; then sum+=$part; continue; fi
    V=${AT[$part]:-}
    if [[ -z $V && $part == *"#"* && $part != *[+%]* ]]; then # drawn before: a short cut, sums are the slowest thing here
      if [[ $part == *"["* ]]; then n=${part#*"["}; n=${part%%"["*}${AT[${n%%"]"*}]:-}${part#*"]"}; else n=$part; fi
      V=${DRAWN[${n%%"#"*}#${AT[${n#*"#"}]:-${n#*"#"}}]:-}
    fi
    [ -n "$V" ] || number "$part"
    [[ $V =~ ^-?[0-9]+$ ]] || stop "not a number: $part"
    if [[ $V == 0?* ]]; then V=$((10#$V)); fi
    sum+=" $V"
  done
  last=$((sum))
  if [ "$1" = xy ]; then V=$last; return 0; fi
  if [ "$1" = calc ]; then add_up "$last"; return 0; fi
  if [ -n "${SIZE[point]:-}" ]; then value point; point=$V; fi
  add_up $((last / 10)); V=$V$point$((last % 10))
}

keep_number() { # name or name#i, then a sum as in {{xy}}
  local key=${1%%#*} n=${1#*#}
  calc xy "${@:2}"
  if [ "$key" = "$1" ]; then AT[$key]=$V; return 0; fi
  [ "${POOL[$key,1]:-0..0}" = 0..0 ] || stop "used twice: $key"
  SIZE[$key]=1; POOL[$key,1]=0..0; DRAWN[$key#${AT[$n]:-$n}]=$V
}

nth() { # key, n -> V, the n-th value as it stands in the template
  V=${POOL[$1,$((10#$2))]:-}; [ -n "$V" ] || stop "no value $2: $1"
}

plural() { # number, one|few|many -> V, with a hard space
  local forms word n=$1
  IFS='|' read -ra forms <<< "$2"; [ ${#forms[@]} = 3 ] || stop "three forms, please: $2"
  if ((n % 10 == 1 && n % 100 != 11)); then word=${forms[0]}; elif ((n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14))); then word=${forms[1]}; else word=${forms[2]}; fi
  add_up "$n"; V=$V$'\xc2\xa0'$word
}

add_up() { # keys or numbers -> V, in groups of three with hard spaces
  local key all=0
  for key in "$@"; do number "$key"; [[ $V =~ ^[0-9]+$ ]] || stop "not a number: $key"; all=$((all + V)); done
  V=$all; while [[ $V =~ ^([0-9]+)([0-9]{3}.*)$ ]]; do V=${BASH_REMATCH[1]}$'\xc2\xa0'${BASH_REMATCH[2]}; done
}

number() { if [[ $1 =~ ^[0-9]+$ ]]; then V=$1; elif [ -n "${AT[$1]:-}" ]; then V=${AT[$1]}; else value "$1"; fi; }

day() { # time|date|date.key|iso|year|month, days ago, weekday 0-6 -> V
  local form='%Y-%m-%d' at text
  number "$2"
  if [ "$1" = time ]; then printf -v V "%d:%02d" $((V / 60)) $((V % 60)); return 0; fi
  at=$((TODAY - V * 86400))
  if [ -n "${3:-}" ]; then number "$3"; at=$((at - ((at / 86400 + 4 - V) % 7) * 86400)); fi # 1970-01-01 was a Thursday
  case $1 in date) value dateform; form=$V ;; date.*) value "${1#date.}"; form=$V ;; year) form=%Y ;; month) form='%B %Y' ;; esac
  printf -v text '%(%d)T' "$at"; form=${form//%-d/$((10#$text))} # "%-d" is not known everywhere
  printf -v text "%($form)T" "$at"; [ -n "$text" ] || stop "no date: $form"
  while [[ $text =~ ^(.*)"<"([a-z.]+):([0-9]+)">"(.*)$ ]]; do nth "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"; text=${BASH_REMATCH[1]}$V${BASH_REMATCH[4]}; done
  V=$text
}

expand() { # appends the text to OUT, with everything filled in
  local text=$1 piece token body loop count i args
  DEPTH=$((DEPTH + 1)); [ "$DEPTH" -lt 30 ] || stop "goes round in circles: ${text:0:60}"
  while [[ $text == *"{{"* ]]; do
    piece=${text%%"{{"*}; OUT+=$piece; text=${text:${#piece}+2}
    token=${text%%"}}"*}; text=${text:${#token}+2}
    case $token in
      "for "*)
        read -r _ loop count <<< "$token"
        body=${text%%"{{end $loop}}"*}
        [ "$body" != "$text" ] || stop "no end: $token"
        text=${text:${#body}+${#loop}+8}
        number "$count"; count=$V; AT[$loop.count]=$count
        for ((i = 1; i <= count; i++)); do AT[$loop]=$i; expand "$body"; done
        ;;
      "n "*) read -ra args <<< "$token"; number "${args[1]}"; plural "$V" "${args[2]:-}"; OUT+=$V ;;
      "sum "*) read -ra args <<< "$token"; add_up "${args[@]:1}"; OUT+=$V ;;
      "calc "* | "calc.1 "* | "xy "*) read -ra args <<< "$token"; calc "${args[@]}"; OUT+=$V ;;
      "let "*) read -ra args <<< "$token"; keep_number "${args[@]:1}" ;;
      "hex "* | "letters "*) read -ra args <<< "$token"; signs "${args[@]}"; OUT+=$V ;;
      "time "* | "date "* | "date."* | "iso "* | "year "* | "month "*) read -ra args <<< "$token"; day "${args[@]}"; OUT+=$V ;;
      *) if [ -n "${AT[$token]:-}" ]; then OUT+=${AT[$token]}; else value "$token"; expand "$V"; fi ;;
    esac
  done
  OUT+=$text; DEPTH=$((DEPTH - 1))
}

read_template() {
  local line kind="" name="" text="" rest
  while IFS= read -r line || [ -n "$line" ]; do
    if [[ $line == "@@ "* ]]; then
      keep "$kind" "$name" "$text"
      read -r _ kind rest <<< "$line"; name=$rest; text=""
    elif [ "$kind" = words ]; then
      if [[ $line == *:* && $line != "#"* ]]; then words "$line"; fi
    else
      text+=$line$'\n'
    fi
  done < "$1"
  keep "$kind" "$name" "$text"
}

keep() { # what stood between two lines with @@
  local loop=() rest
  case $1 in
    part)
      if [ -n "${SIZE[$2]:-}" ] && [ -z "${PARTS[$2]:-}" ]; then stop "used twice: $2"; fi
      PARTS[$2]=1; add "$2" "$2" "${3%$'\n'}"
      ;;
    file)
      rest=$2; if [[ $2 == *" for "* ]]; then rest=${2%% for *}; read -ra loop <<< "${2##* for }"; fi
      PATHS+=("$rest"); BODIES+=("$3"); LOOPVARS+=("${loop[0]:-}"); LOOPS+=("${loop[1]:-1}")
      ;;
    words | "") ;;
    *) stop "unknown: @@ $1" ;;
  esac
}

fill() {
  local out=$1 f i count path
  for f in "${!PATHS[@]}"; do
    number "${LOOPS[f]}"; count=$V; AT[${LOOPVARS[f]}.count]=$count
    for ((i = 1; i <= count; i++)); do
      [ -z "${LOOPVARS[f]}" ] || AT[${LOOPVARS[f]}]=$i
      OUT=""; expand "${PATHS[f]}"; path=$out/$OUT
      [ ! -e "$path" ] || stop "written twice: $OUT"
      mkdir -p "${path%/*}"
      OUT=""; expand "${BODIES[f]}"; printf '%s' "$OUT" > "$path"
    done
  done
  number touched; find "$out" -exec touch -d "@$((TODAY - V * 86400 + 28800 + RANDOM))" {} + # the date browsers see as "last changed"
}

export LC_ALL=C TZ=UTC
[ $# -ge 2 ] || stop "usage: fill.sh <site.tpl> <new folder> [seed] [time]"
[ ! -e "$2" ] || stop "already there: $2"
SEED=${3:-$SRANDOM}; NOW=${4:-$EPOCHSECONDS}
RANDOM=$((SEED * 40503 % 2147483647 ^ SEED >> 7)); for _ in {1..20}; do : $RANDOM; done # neighbouring seeds must not look alike
TODAY=$((NOW / 86400 * 86400 - RANDOM % 9 * 86400))
read_template "$1"
shuffle
fill "$2"
echo "$SEED $NOW"
