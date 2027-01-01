#!/usr/bin/env bash
# What the files say: every number of a menu item leads to the right one, and there is one address of this repository. Changes nothing, needs no root.
#   tests/texts.sh
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/lib.sh"
SCRIPT=$HERE/../node-setup.sh CHECKS=$HERE/../live-check.sh
NUMBER='(пункт|items?|\(item) [0-9]+( and [0-9]+)?' # as a sentence, a comment and the function of live-check.sh write it

# ---------- the numbers of the menu ----------

number() { sed -nE '/^main_page\(\)/,/^}/p' "$SCRIPT" | grep -oE '"[0-9]+\|[^|]+\|' | tr -d '"' | awk -F '|' -v name="$1" '$2 == name { print $1 }'; } # <name of an item>
places() { # <file> <lines "how often|text with @ for the number|name of the item[|name of a second one]">: each of them, and that the file has no others
  local file=$1 name=${1##*/} times text first second all=0
  while IFS='|' read -r times text first second; do
    text=${text/@/$(number "$first")}; if [ -n "$second" ]; then text=${text/@/$(number "$second")}; fi
    same "$name: '$text' is the number of: $first${second:+, $second}" "$times" "$(grep -cF -- "$text" "$file")"
    all=$((all + times))
  done
  same "$name: no other number of an item than these $all" "$all" "$(grep -cE "$NUMBER" "$file")"
}
places "$SCRIPT" <<'END'
1|(items @ and @) only write files|Безопасность|Оптимизация
1|# ---------- items @ and @: security|Безопасность|Оптимизация
1|only item @ changes the list|Вайт-лист
1|# ---------- item @: update the server|Обновить сервер
1|when item @ is opened|Обновить сервер
1|# ---------- items @ and @: the firewall|Вайт-лист|Что отброшено
1|# ---------- item @: Docker|Docker
1|# ---------- items @ and @: self-steal, Psiphon|Self-steal|Psiphon / WARP
1|site_page() { # item @|Self-steal
1|second_exit() { # item @|Psiphon / WARP
1|# ---------- items @ and @, the main page|Журнал|Обновить скрипт
1|what stands beside item @|Обновить скрипт
1|Сначала закончи обновление: пункт @.|Обновить сервер
1|не закончено, пункт @"|Обновить сервер
1|Открой пункт @ и поставь галочку у ядра|Оптимизация
1|установлено не до конца. Сначала пункт @.|Оптимизация
1|считать нечего. Включить: пункт @.|Безопасность
1|Останови её и открой пункт @ снова|Self-steal
1|Обнови этот скрипт (пункт @)|Обновить скрипт
1|Открой пункт @ и запусти ещё раз|Self-steal
1|открой пункт @, «Сменить домен»|Self-steal
1|Открой пункт @ и выбери сайт|Self-steal
1|обновление не удалось, пункт @"|Psiphon / WARP
END
places "$CHECKS" <<'END'
1|The same question as item @ of the menu|Обновить сервер
1|ещё не скачан, поэтому не видно$(item @)|Обновить сервер
1|из них безопасность $URGENT$(item @)|Обновить сервер
1|старый, дней $DAYS, поэтому не видно$(item @)|Обновить сервер
1|встало не до конца$(item @)|Оптимизация
1|HOW=$(item @)|Обновить сервер
1|а нужно сначала адрес, потом название$(item @)|Вайт-лист
1|они разные$(item @)|Вайт-лист
1|не закрывай окно$(item @)|Вайт-лист
1|нет сертификата$(item @)|Self-steal
1|${FAULTS#, }$(item @)|Self-steal
1|обновление не удалось$(item @)|Psiphon / WARP
END

# ---------- the address ----------

from() { grep -ohE 'raw\.githubusercontent\.com/[^/ ]+/node-setup/' "$1" | sort -u; } # <file>: the addresses of this repository in it
same "the script loads from one account" 1 "$(from "$SCRIPT" | wc -l)"
same "... and the README from the same" "$(from "$SCRIPT")" "$(from "$HERE/../README.md")"
# The account had another name before. Only its checksum stands here, so that this file does not hold it either: every six letters or digits in a row are compared with it
same "the former name of the account stands in no file, and in the name of none" "looked at all" "$(python3 - "$HERE/.." <<'END'
import hashlib, os, re, sys
former, known, root = "8cfa8ace33f46aa0c18a8c921327df2e117242cea0313a115846d9b2fb339328", {}, sys.argv[1]
for folder, folders, files in os.walk(root):
    if ".git" in folders + files: folders[:] = [name for name in folders if name != ".git"]; files = [name for name in files if name != ".git"]
    for name in folders + files:
        path, text = os.path.join(folder, name), name.encode()
        if name in files: text += b"\n" + open(path, "rb").read()
        for part in set(re.findall(rb"(?=([a-z0-9]{6}))", text.lower())):
            if part not in known: known[part] = hashlib.sha256(part).hexdigest() == former
            if known[part]: print(os.path.relpath(path, root)); break
print("looked at all")
END
)"

summary texts
