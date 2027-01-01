#!/usr/bin/env bash
# Item 5 from the first question to the result, with everything that can go wrong on the way. See server.sh
# "docker" is a stand-in that answers with a real certificate: stand-in-docker.py. curl, timeout, try and protect are the real ones, only the limits are shorter.
# The real Caddy with a real authority is in vm.sh.
#   tests/self-steal.sh first | site | ready | own | old | rest | page     ready, own and old: the change of Caddy on a server that has this
# shellcheck disable=SC1090,SC1091,SC2015,SC2016,SC2034 # sourced files; short checks; texts for other shells; variables for the functions of the script
HERE=$(cd "$(dirname "$0")" && pwd)
source "$HERE/server.sh"

# ---------- what stands outside ----------

export BASE FAKE=$BASE/docker HOST=$BASE/github NODE_SETUP_SOURCE=file://$BASE/github
mkdir -p "$FAKE" "$HOST/sites"
install -m 755 "$HERE/stand-in-docker.py" "$BASE/bin/docker"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 90 -subj /CN=test -addext "subjectAltName=DNS:site.example,DNS:new.example,DNS:none.example" \
  -keyout "$BASE/key.pem" -out "$BASE/cert.pem" 2> /dev/null
cat "$BASE/key.pem" "$BASE/cert.pem" > "$FAKE/certificate.pem"
cat "$BASE/cert.pem" >> /etc/ssl/certs/ca-certificates.crt # /etc is a copy here
cat > "$HOST/sites/fill.sh" <<'END'
#!/usr/bin/env bash
# a small one for the tests: two pages out of one line. The second line of the template says what goes wrong
set -e
mkdir -p "$2"; order=$(sed -n 2p "$1")
echo "<title>Invented name $RANDOM</title><p>$(head -n 1 "$1")" > "$2/index.html"; echo "<a href=/>404</a>" > "$2/404.html"
case $order in code) echo "fill.sh: a fault" >&2; echo 77777 7; exit 3 ;; empty) : > "$2/404.html" ;; unfilled) echo "{{name}}" > "$2/a.css" ;; link) ln -s /etc "$2/x" ;; full) head -c 9000000 /dev/zero > "$2/big" ;; esac
echo 77777 7 # its random number
END
for name in alpha beta gamma delta; do echo "Страница $name" > "$HOST/sites/$name.tpl"; done
table() { # the table of the script, for these files
  local line sum
  echo "FILL_SHA256=$(sha256sum < "$HOST/sites/fill.sh" | cut -d ' ' -f 1) SITES=("
  for line in "alpha|ru|Первый|слова" "beta|ru|Второй|слова" "gamma|en|Third|слова" "delta|en|Fourth|слова"; do
    sum=$(sha256sum < "$HOST/sites/${line%%|*}.tpl" | cut -d ' ' -f 1)
    echo "'${line%%|*}|$sum|${line#*|}'"
  done
  echo ")"
}
table > "$BASE/table"

# ---------- the item, in a process of its own ----------

sed -e 's/timeout -k 10 120 /timeout -k 1 5 /' -e 's/EPOCHSECONDS + 110/EPOCHSECONDS + 3/' -e 's/^    sleep 5$/    sleep 0.2/' -e 's/timeout -k 2 10 docker/timeout -k 1 4 docker/' "$PROGRAM" > "$BASE/quick"
same "the limits of the tests are shorter, nothing else differs (one of them belongs to the tunnel)" 6 "$(diff "$PROGRAM" "$BASE/quick" | grep -c '^>')"
cat > "$BASE/item" <<'END'
# <answer> ...: to every menu a number, to the question for the domain a text. "-" is an empty line
source "$BASE/quick"; source "$BASE/table"
LOG=$BASE/log JOURNAL=$BASE/journal ANSWERS=("$@") FACE="" R="" G="" Y="" C="" D="" B="" SEL="" N="" DONE=yes BEGAN=$(wc -l < "$BASE/journal")
fresh() { :; }
next() { if [ "${#ANSWERS[@]}" = 0 ]; then echo "NO ANSWER LEFT"; exit 99; fi; ANSWER=${ANSWERS[0]}; ANSWERS=("${ANSWERS[@]:1}"); if [ "$ANSWER" = - ]; then ANSWER=""; fi; }
menu() {
  local line
  printf 'CURSOR %s\n' "$1"; printf 'LINE %s\n' "${@:2}"; next; CHOICE=$ANSWER
  for line in "${@:2}"; do if [ "${line%%|*}" = "$CHOICE" ]; then line=${line#*|}; note "Выбор: ${line%%|*}"; return; fi; done
  echo "NO SUCH LINE: $CHOICE"; exit 98
}
ask() { next; echo "  $2 [${!1}]: $ANSWER"; if [ -n "$ANSWER" ]; then printf -v "$1" %s "$ANSWER"; fi; }
docker_now() { echo "● работает"; }
ip() { echo "2: eth0 inet 203.0.113.5/24 scope global eth0"; }
addresses() { cat "$BASE/dns"; }
if [ -e "$BASE/more" ]; then source "$BASE/more"; fi
trap 'exit 130' INT TERM HUP
lock
site_page
outcome Self-steal
echo "DONE=$DONE"
END
item() { # <answer> ...: what it says. Every screen is kept, see the end
  { bash "$BASE/item" "$@" 2>&1; echo "CODE $?"; flock -n /run/node-setup.lock true || echo "THE LOCK IS STILL HELD"; } | tee -a "$BASE/screens"
}
own_site() { # <code of its answer, "hangs" or "off">: the website in its container. It notes every question
  [ ! -e "$BASE/own.pid" ] || kill "$(cat "$BASE/own.pid")" 2> /dev/null
  echo "" > "$BASE/own.pid"; : > "$BASE/own.asked"
  for _ in {1..50}; do [ -n "$(ss -Hltn 'sport = :3090')" ] || break; sleep 0.1; done
  [ "$1" != off ] || return 0
  python3 -c '
import http.server, sys, time
class Site(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        with open(sys.argv[2], "a") as file: file.write(self.path + "\n")
        if sys.argv[1] == "hangs": time.sleep(60)
        self.send_response(int(sys.argv[1])); self.end_headers(); self.wfile.write(b"own website")
    def log_message(self, *_): pass
http.server.ThreadingHTTPServer(("127.0.0.1", 3090), Site).serve_forever()' "$1" "$BASE/own.asked" > /dev/null 2>&1 &
  echo $! > "$BASE/own.pid"; disown
  for _ in {1..50}; do [ -z "$(ss -Hltn 'sport = :3090')" ] || break; sleep 0.1; done
}
up() { (cd /opt/caddy && docker compose up -d); }
orders() { # <name=content> ...: what Docker does from now on, and nothing else
  local order
  find "${FAKE:?}" -type f ! -name certificate.pem ! -name pid ! -name ups ! -name log ! -name restarts-seen -delete
  for order; do echo "${order#*=}" > "$FAKE/${order%%=*}"; done
}
server_with() { # <none, ready, own, or old = own with version 1.0>
  orders; echo "A 203.0.113.5" > "$BASE/dns"; : > "$BASE/more"
  [ ! -s "$FAKE/pid" ] || kill -9 "$(cat "$FAKE/pid")" 2> /dev/null
  find "${FAKE:?}" -type f ! -name certificate.pem -delete
  find /opt -mindepth 1 -delete
  own_site 200
  case $1 in
    none) return ;;
    old) mkdir -p /opt/caddy; cp "$HERE"/caddy-1.0/{Caddyfile,docker-compose.yml} /opt/caddy/; cp "$HERE/caddy-1.0/env" /opt/caddy/.env ;;
    *) mkdir -p /opt/caddy; cp -a "$BASE/made-$1/." /opt/caddy/ ;;
  esac
  up
}
files() { (cd /opt/caddy 2> /dev/null && sha256sum .env docker-compose.yml Caddyfile 2> /dev/null; readlink www/current); }
get() { curl -s -m 2 -w ' %{http_code}' --resolve "$1:9443:127.0.0.1" "https://$1:9443/"; } # <domain>: the page and the code. 000: no certificate, or nobody is there
sentence() { grep '^  [✔✘▲] ' <<< "$1" | tail -n 1 | cut -c 3-; } # the last result on the screen
ENDS=$(date -d "$(openssl x509 -noout -enddate -in "$BASE/cert.pem" | cut -d= -f2)" +%d.%m.%Y)
GOOD="✔ Сайт отвечает, сертификат действует до $ENDS."

SAID=$(server_with none; item 1 "https://Site.Example/x?y=1" 2)
if [ "$(sentence "$SAID")" != "$GOOD" ]; then bad "self-steal: a ready site is installed" "$SAID $(tail -n 20 "$BASE/log")"; summary self-steal; exit 1; fi
cp -a /opt/caddy "$BASE/made-ready"
OWN=$(server_with none; item 2 site.example)
cp -a /opt/caddy "$BASE/made-own"

PART=${1:-first}
if [ "$PART" = first ]; then

# ---------- the first installation ----------

ok "self-steal: a ready site is installed: a certificate that is valid, and the page that was chosen"
contains "self-steal: ... the first page offers both ways, the cursor is on the first" "$SAID" $'CURSOR 1\nLINE 1|Готовый сайт||страницы даст скрипт, выберешь из списка\nLINE 2|Свой сайт в Docker||он уже запущен на 127.0.0.1:3090\nLINE 0|Назад'
contains "self-steal: ... then the Russian sites, one of them by chance under the cursor, the English ones one line further" "$SAID" $'CURSOR 1\nLINE 1|Случайный||один из этого списка\nLINE 2|Первый||слова\nLINE 3|Второй||слова\nLINE 4|Английские сайты||для серверов за границей\nLINE 0|Назад'
contains "self-steal: ... then what the panel needs" "$SAID" "В профиль ноды впиши: target 127.0.0.1:9443, serverNames site.example, xver 0"
contains "self-steal: ... the browser shows it later" "$SAID" "В браузере сайт откроется, когда заработает нода"
same "self-steal: the own website is installed" "$GOOD" "$(sentence "$OWN")"
server_with ready
contains "self-steal: a ready site: the page comes from its folder" "$(get site.example)" "<p>Страница alpha"
contains "self-steal: ... which is named after it" "$(readlink /opt/caddy/www/current)" "alpha-20"
server_with own; same "self-steal: the own website: its page comes" "own website 200" "$(get site.example)"
server_with own; before=$(files); own_site off; text=$(server_with none; own_site off; item 2)
contains "self-steal: the own website does not answer: nothing changed" "$(sentence "$text")" "✘ Сначала загрузи на сервер папку с сайтом и запусти её: docker compose up -d. Он должен открываться на 127.0.0.1:3090, сейчас там ошибка или никого нет."
same "self-steal: ... really nothing, and the domain was not asked" "no 0" "$([ -e /opt/caddy ] && echo yes || echo no) $(grep -c 'Домен' <<< "$text")"
own_site 500; contains "self-steal: ... an error is no answer either" "$(item 2)" "✘ Сначала загрузи"
server_with none; same "self-steal: 'back' at every question: nothing is written" "no" "$(item 0 > /dev/null; item 1 - > /dev/null; item 1 site.example 0 > /dev/null; [ -e /opt/caddy ] && echo yes || echo no)"
seen=""; for number in 0 1 2 3; do server_with none > /dev/null; echo "unset RANDOM; RANDOM=$number" > "$BASE/more"; item 1 site.example 1 > /dev/null; seen+="$(readlink /opt/caddy/www/current | cut -d - -f 1) "; done
same "self-steal: 'by chance' takes every site of this language, and none of the other" "alpha beta alpha beta " "$seen"
server_with none; text=$(item 1 site.example 4 3)
contains "self-steal: the other list" "$text" $'LINE 2|Third||слова\nLINE 3|Fourth||слова\nLINE 4|Русские сайты||для серверов в России'
contains "self-steal: ... and one out of it" "$(get site.example)" "Страница delta"
server_with none; item 1 site.example 4 4 2 > /dev/null
contains "self-steal: ... and from there back to the Russian ones" "$(get site.example)" "Страница alpha"
server_with none; orders no-image= pull-fails=; text=$(item 1 site.example 2)
contains "self-steal: the image of Caddy does not load: it says so" "$(sentence "$text")" "✘ Образ Caddy не скачивается: сайт не отвечает. Ничего не изменено."

# ---------- the domain ----------

server_with none
for name in пример.рф "site_1.example" site 203.0.113.5 "-a.example" 'a.example;id' "$(printf 'a%.0s' {1..64}).example" "$(printf 'long.%.0s' {1..50})example"; do
  contains "domain: '${name:0:20}' is none" "$(item 1 "$name" -)" "Нужен домен латиницей, например site.example.com"
done
while IFS='|' read -r typed clean; do contains "domain: '$typed' is understood" "$(echo "A 203.0.113.5" > "$BASE/dns"; item 1 "$typed" 0; cat "$BASE/asked")" "asked: $clean"; done < <(
  echo 'addresses() { echo "asked: $1" > "$BASE/asked"; echo "A 203.0.113.5"; }' > "$BASE/more"
  printf '%s\n' "HTTP://Site.Example|site.example" " site.example |site.example" "https://site.example/a/b|site.example" "xn--e1afmkfd.xn--p1ai|xn--e1afmkfd.xn--p1ai" "a-b.c.site.example|a-b.c.site.example")
: > "$BASE/more"
told() { printf '%b' "$1" > "$BASE/dns"; item 1 site.example "${@:2}"; } # <records> <answer> ...
contains "domain: no record" "$(told "" 0)" "  ▲ У домена нет записи A. Добавь её у регистратора, адрес: 203.0.113.5. Она видна не сразу, иногда через час."
contains "domain: ... an AAAA record alone is none" "$(told "AAAA 2001:db8::5\n" 0)" "  ▲ У домена нет записи A."
contains "domain: ... three answers, 'try again' under the cursor" "$(told "" 0)" $'CURSOR 1\nLINE 1|Проверить ещё раз\nLINE 2|Всё равно поставить\nLINE 0|Назад'
contains "domain: another address" "$(told "A 198.51.100.9\n" 0)" "  ▲ Домен указывает на 198.51.100.9, а этот сервер 203.0.113.5. Если домен за Cloudflare, выключи там проксирование."
contains "domain: a second address" "$(told "A 198.51.100.9\nA 203.0.113.5\n" 0)" "  ▲ Домен указывает на 198.51.100.9, а этот"
contains "domain: an AAAA record" "$(told "A 203.0.113.5\nAAAA 2001:db8::5\n" 0)" "  ▲ У домена есть запись AAAA (IPv6). Удали её, иначе сертификат может не прийти."
for records in "A 203.0.113.5\n" "silent\n" "A 127.0.1.1\n" "silent\nAAAA 2001:db8::5\n"; do lacks "domain: in order, or not to be compared (${records//\\n/ })" "$(told "$records" 0)" "▲"; done
echo 'ip() { echo "2: eth0 inet 10.0.0.5/24 scope global eth0"; }' > "$BASE/more"
lacks "domain: behind NAT another address is no fault" "$(told "A 198.51.100.9\n" 0)" "▲"
contains "domain: ... but no record is one" "$(told "" 0)" "адрес: внешний адрес этого сервера."
: > "$BASE/more"
contains "domain: 'all the same' goes on" "$(told "A 198.51.100.9\n" 2 2)" "$GOOD"
printf 'addresses() { if [ -e "$BASE/second" ]; then echo "A 203.0.113.5"; else touch "$BASE/second"; fi; }' > "$BASE/more"
contains "domain: 'try again' asks anew" "$(server_with none; printf 'addresses() { if [ -e "$BASE/second" ]; then echo "A 203.0.113.5"; else touch "$BASE/second"; fi; }' > "$BASE/more"; item 1 site.example 1 2)" "$GOOD"
: > "$BASE/more"
cat > "$BASE/dns.py" <<'END'
import socket, struct
server = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); server.bind(("127.0.0.1", 53))
both = {1: socket.inet_aton("203.0.113.5"), 28: socket.inet_pton(socket.AF_INET6, "2001:db8::5")}
while True:
    data, client = server.recvfrom(512)
    end = data.index(0, 12); name = data[13:13 + data[12]].decode(); kind = struct.unpack("!H", data[end + 1:end + 3])[0]
    record = both.get(kind) if name == "both" or (name == "four" and kind == 1) else None
    code = 3 if name == "nobody" else 2 if name == "broken" else 0
    answer = b"\xc0\x0c" + struct.pack("!HHIH", kind, 1, 60, len(record)) + record if record else b""
    server.sendto(data[:2] + struct.pack("!HHHHH", 0x8180 | code, 1, 1 if record else 0, 0, 0) + data[12:end + 5] + answer, client)
END
python3 "$BASE/dns.py" & dns=$!
rm -f /etc/resolv.conf; echo "nameserver 127.0.0.1" > /etc/resolv.conf; sed -i 's/^hosts:.*/hosts: files dns/' /etc/nsswitch.conf
for _ in {1..50}; do [ -z "$(ss -Hlun 'sport = :53')" ] || break; sleep 0.1; done
while IFS='|' read -r name expected; do same "domain: what python3 finds with a real DNS answer ($name)" "$expected" "$(addresses "$name.example" | paste -sd ' ')"; done <<'END'
both|A 203.0.113.5 AAAA 2001:db8::5
four|A 203.0.113.5
nobody|
broken|silent silent
END
for card in all default lo; do echo 1 > /proc/sys/net/ipv6/conf/$card/disable_ipv6; done
same "domain: ... also AAAA, when IPv6 is switched off here" "A 203.0.113.5 AAAA 2001:db8::5" "$(addresses both.example | paste -sd ' ')"
kill $dns

# ---------- somebody else is there ----------

for port in 80 9443; do
  server_with none
  python3 -c 'import socket, sys, time; s = socket.create_server(("127.0.0.1", int(sys.argv[1]))); time.sleep(60)' $port & other=$!
  for _ in {1..50}; do [ -z "$(ss -Hltn "sport = :$port")" ] || break; sleep 0.1; done
  text=$(item 1 site.example); kill $other
  contains "self-steal: port $port is held by another program: the end" "$(sentence "$text")" "✘ Порт 80 или 9443 занят другой программой, ничего не изменено. Останови её и открой пункт 5 снова."
  contains "self-steal: ... its name only on the screen" "$text" "    Её имя: python3"
done
lacks "self-steal: ... not in the journal" "$(cat "$JOURNAL")" python3
for left in "" www "www .env" "www .env docker-compose.yml"; do
  server_with none
  for name in $left; do if [ "$name" = www ]; then mkdir -p /opt/caddy/www; elif [ "$name" = .env ]; then echo SITE_DOMAIN=site.example > /opt/caddy/.env; else touch "/opt/caddy/$name"; fi; done
  text=$(item 1 "$([[ $left == *env* ]] && echo - || echo site.example)" 2)
  contains "self-steal: broken off before its settings (${left:-nothing}): begun again, not foreign" "$text" "$GOOD"
  [[ $left != *env* ]] || contains "self-steal: ... with the same domain in the question" "$text" "Домен [site.example]"
done
for left in "SELF_STEAL_DOMAIN=site.example .env" "x Caddyfile" "x docker-compose.yml"; do
  server_with none; mkdir -p /opt/caddy; echo "${left% *}" > "/opt/caddy/${left#* }"; before=$(files)
  same "self-steal: a foreign Caddy (${left#* }): nothing is touched" "✘ В /opt/caddy уже стоит другой Caddy. Не трогаю. $before" "$(sentence "$(item)") $(files)"
done
contains "self-steal: ... the main page says so" "$(CADDY=/opt/caddy; site_now)" "▲ в /opt/caddy другой Caddy"

# ---------- a first installation that fails: every fault has its sentence, and the next visit shows it ----------

START="✘ Caddy не запустился, сайт не работает. Открой пункт 5 и запусти ещё раз. Подробности: $BASE/log"
LATER="Caddy повторит сам. Если через час ничего не изменилось, открой пункт 5, «Сменить домен», и нажми Enter."
for order in up-fails up-hangs restarts; do
  server_with none; orders $order=
  text=$(item 1 site.example 2)
  same "self-steal: first installation, $order: it says so" "$START" "$(sentence "$text")"
  [ $order != restarts ] || sleep 1.5
  contains "self-steal: ... the page too, and what to do" "$(item 0)" "✘ Caddy не запущен: «Сменить домен» и Enter"
  orders; same "self-steal: ... that helps" "$GOOD" "$(sentence "$(item 2 -)")"
done
server_with none; orders late=1
same "self-steal: first installation, the container runs a moment later: one look does not decide" "$GOOD" "$(sentence "$(item 1 site.example 2)")"
while read -r file domain; do # the first and the last of the three. With the first the domain is there again
  server_with none; echo 'mv() { if [[ ${*: -1} == */'"$file"' ]]; then echo "mv: no" >&2; return 1; fi; command mv "$@"; }' > "$BASE/more"
  same "self-steal: first installation, a file does not get its name ($file): the same" "$START" "$(sentence "$(item 1 site.example 2)")"
  : > "$BASE/more"; contains "self-steal: ... the next visit begins again" "$(item 1 "$domain" 2)" "$GOOD"
done <<< $'.env site.example\nCaddyfile -'
while IFS='|' read -r word cause; do
  server_with none; orders no-certificate= word="$word"
  text=$(item 1 site.example 2)
  same "self-steal: first installation, no certificate (${word:-no word}): the cause" "✘ $cause $LATER" "$(sentence "$text")"
  text+=$(item 0)
  contains "self-steal: ... the page names it too" "$text" "✘ ${cause%.}"
  if [[ $word == planted* ]]; then same "self-steal: ... and the unknown word, both only on the screen" "1 1" "$(grep -c "Она названа так: $word" <<< "$text") $(grep -c "другой причине: $word" <<< "$text")"; fi
  lacks "self-steal: ... and does not blame the node" "$text" "target в профиле"
done <<'END'
connection|Let's Encrypt не достучался до сервера. Чаще всего закрыт порт 80: проверь firewall у провайдера и UFW, если он включён.
dns|Let's Encrypt не смог проверить адрес домена. Чаще всего запись A новая или её нет.
unauthorized|Let's Encrypt получил чужой ответ. Чаще всего домен указывает на другой сервер или включено проксирование Cloudflare.
incorrectResponse|Let's Encrypt получил чужой ответ. Чаще всего домен указывает на другой сервер или включено проксирование Cloudflare.
rateLimited|Let's Encrypt пока не выдаёт сертификат: слишком много запросов.
plantedWord|Let's Encrypt отказал по другой причине.
|Let's Encrypt пока не ответил.
END
server_with none; orders wrong-page=
same "self-steal: first installation, another page: it says so" "✘ Сертификат есть, но открывается не та страница. Открой пункт 5 и выбери сайт ещё раз." "$(sentence "$(item 1 site.example 2)")"
contains "self-steal: ... the page too" "$(item 0)" "▲ открывается не та страница, выбери сайт ещё раз"

elif [ "$PART" = site ]; then

# ---------- a ready site that cannot be made ----------

fails() { # <name> <sentence> <what goes wrong, a command>: with a site that is there already
  local text before
  server_with ready; before=$(files)
  (eval "$3"; item 1 3) > "$BASE/said"; text=$(cat "$BASE/said")
  contains "site: $1: it says so" "$(sentence "$text")" "$2"
  same "site: ... the old one stays" "$before Страница alpha 200" "$(files) $(get site.example | sed -nE 's/.*(Страница [a-z]+).*/\1/p; $s/.* / /p' | tr -d '\n')"
  for name in alpha beta gamma delta; do echo "Страница $name" > "$HOST/sites/$name.tpl"; done; cp "$BASE/fill" "$HOST/sites/fill.sh"; table > "$BASE/table"
}
cp "$HOST/sites/fill.sh" "$BASE/fill"
fails "GitHub does not answer" "✘ GitHub не отдаёт файлы сайта, ничего не изменено." 'rm "$HOST/sites/beta.tpl"'
fails "another file than the one that was checked" "✘ Файл сайта не тот. Обнови этот скрипт (пункт 10)." 'echo x >> "$HOST/sites/beta.tpl"'
fails "another program than the one that was checked" "✘ Файл сайта не тот. Обнови этот скрипт (пункт 10)." 'echo "# x" >> "$HOST/sites/fill.sh"'
for order in code empty unfilled link; do
  if [ $order = code ]; then text="✘ Сайт не собрался, ничего не изменено. Подробности: "; else text="✘ Сайт собрался не полностью, ничего не изменено."; fi
  fails "$order" "$text" "echo $order >> \$HOST/sites/beta.tpl; table > \$BASE/table"
done
server_with ready; item 1 3 > /dev/null
contains "site: the journal has how long it took to make it" "$(cat "$JOURNAL")" "    fill: ок, "
lacks "site: ... and its random number is not in the log" "$(cat "$BASE/log")" 77777
server_with none; echo 'need_docker() { good "Docker работает."; }; mktemp() { echo "mktemp: no room" >&2; return 1; }' > "$BASE/more"
same "site: no room for the download: it says so, and this is the result in the journal, not the success of Docker before it" \
  "✘ Сайт не собрался, ничего не изменено. Подробности: $BASE/log = ✘ Self-steal: Сайт не собрался, ничего не изменено." "$(sentence "$(item 1 site.example 2)") $(tail -n 1 "$JOURNAL" | cut -c 19-)"
mkdir -p "$BASE/small"
server_with ready; mount -t tmpfs -o size=2m tmpfs /opt/caddy; cp -a "$BASE/made-ready/." /opt/caddy/; up
echo full >> "$HOST/sites/beta.tpl"; table > "$BASE/table"; before=$(files)
same "site: the disk is full: it says so, and the old one stays" "✘ Сайт не собрался, ничего не изменено. Подробности: $BASE/log $before" "$(sentence "$(item 1 3)") $(files)"
echo "Страница beta" > "$HOST/sites/beta.tpl"; table > "$BASE/table"
head -c 9000000 /dev/zero > /opt/caddy/zero 2> /dev/null
contains "Caddy: the disk is full: nothing changed" "$(sentence "$(item 2 new.example 1)") $(files)" "✘ Файлы Caddy не записываются, ничего не изменено. $before"
contains "Caddy: ... the site answers as before" "$(get site.example)" "Страница alpha"
kill -9 "$(cat "$FAKE/pid")"; umount -l /opt/caddy
for file in .env docker-compose.yml Caddyfile; do
  server_with ready; before=$(files); mkdir "/opt/caddy/$file.new"
  same "self-steal: a file does not fit ($file): nothing changed" "✘ Файлы Caddy не записываются, ничего не изменено. $before 1" "$(sentence "$(item 2 new.example 1)") $(files) $(cat "$FAKE/ups")"
done

# ---------- another site ----------

mkdir "$BASE/temporary"; server_with ready; before=$(files | head -n 3); text=$(TMPDIR=$BASE/temporary item 1 3)
same "another site: nothing is left of the download" "" "$(ls -A "$BASE/temporary")"
same "another site: the new one is there at once, Caddy was not touched" "$GOOD $before 1" "$(sentence "$text") $(files | head -n 3) $(cat "$FAKE/ups")"
contains "another site: ..." "$(get site.example)" "Страница beta"
seen=""; for _ in {1..6}; do old=$(readlink /opt/caddy/www/current); item 1 1 > /dev/null; new=$(readlink /opt/caddy/www/current); [ "${old%%-*}" != "${new%%-*}" ] || seen+="$new "; sleep 1; done
same "another site: 'by chance' never gives the same one again" "" "$seen"
server_with ready; item 1 4 2 > /dev/null
contains "another site: an English one is shown" "$(get site.example)" "Страница gamma"
contains "another site: ... then its own list comes first" "$(item 1 0)" $'LINE 2|Third||слова\nLINE 3|Fourth||слова\nLINE 4|Русские сайты||для серверов в России'
server_with ready; orders wrong-page=; up; text=$(item 1 3)
same "self-steal: another site, but another page answers: it says so" "✘ Сертификат есть, но открывается не та страница. Открой пункт 5 и выбери сайт ещё раз." "$(sentence "$text")"
contains "self-steal: ... the new link stays" "$(files)" "beta-20"
contains "self-steal: ... opened again, the row 'Сайт' says so" "$(item 0)" "▲ открывается не та страница, выбери сайт ещё раз"

fi

# ---------- another domain, the other way: what gets worse is taken back ----------

RETURNED="Вернул прежний сайт, он отвечает."
HALF="Вернул прежние настройки. Сертификат действует, но сам сайт не открывается как надо: что с ним, видно в пункте 5."
change() { # <domain or way>: the answers of the menu
  case $1 in domain) echo "2 new.example 1" ;; way) if [ "$KIND" = ready ]; then echo 3; else echo "1 2"; fi ;; esac
}
for KIND in ready own old; do for what in domain way; do
  [ "$PART" = $KIND ] || continue
  for fault in up-fails up-hangs restarts no-certificate name page; do
    server_with $KIND; before=$(files) page=$(get site.example)
    case $fault in
      no-certificate) orders no-certificate=1 word=connection; begins="✘ Let's Encrypt не достучался до сервера. Чаще всего закрыт порт 80: проверь firewall у провайдера и UFW, если он включён." ;;
      name) # the last of the three files does not get its name, once
        rm -f "$BASE/failed"; echo 'mv() { if [[ ${*: -1} == */Caddyfile ]] && [ ! -e "$BASE/failed" ]; then touch "$BASE/failed"; echo "mv: no" >&2; return 1; fi; command mv "$@"; }' > "$BASE/more"
        begins="✘ Новый Caddy не запустился." ;;
      page)
        if [[ "$KIND $what" =~ ^(ready domain|o.* way)$ ]]; then orders wrong-page=1; begins="✘ Открывалась не та страница."
        else # what comes is the own website: it stops in this moment, and is there again for the return
          echo 'start_caddy() { if [ ! -e "$BASE/once" ]; then touch "$BASE/once"; kill "$(cat "$BASE/own.pid")"; else (setsid python3 -m http.server 3090 --bind 127.0.0.1 --directory "$BASE/made-own" > /dev/null 2>&1 9>&- & echo $! > "$BASE/own.pid"); sleep 1; fi; cd "$CADDY"; docker compose up -d; }' > "$BASE/more"
          rm -f "$BASE/once"; begins="✘ Твой сайт в контейнере не отвечал."
        fi ;;
      *) orders $fault=1; begins="✘ Новый Caddy не запустился." ;;
    esac
    # shellcheck disable=SC2046 # every answer is a word of its own
    text=$(item $(change $what))
    now=$(files)
    if [ "$KIND" != ready ]; then before=$(head -n 3 <<< "$before") now=$(head -n 3 <<< "$now"); fi
    same "self-steal: the change fails: the old site is back ($KIND, $what, $fault)" "$begins $RETURNED" "$(sentence "$text")"
    same "self-steal: ... its files" "$before" "$now"
    [ "$fault" = page ] || same "self-steal: ... its page" "$page" "$(get site.example)"
    lacks "self-steal: ... and no promise that somebody tries again" "$text" "повторит сам"
  done
done; done

if [ "$PART" = rest ]; then

# ---------- the old state was not whole either ----------

for state in "own off" "own hangs" "old off" "ready wrong"; do
  KIND=${state% *}
  broken() { server_with "$KIND"; if [ "${state#* }" = wrong ]; then orders wrong-page=; up; else own_site "${state#* }"; fi; }
  for what in domain way; do
    if [ "$state $what" = "ready wrong way" ]; then continue; fi # the order of this stand-in counts for the next one too, see "another page" above
    broken; before=$(files | head -n 3)
    echo up-fails > /dev/null; echo 1 > "$FAKE/up-fails"
    # shellcheck disable=SC2046 # every answer is a word of its own
    text=$(item $(change $what))
    same "self-steal: the old site had a fault ($state), then the change fails ($what): its files are back, and it does not say that the site answers" "✘ Новый Caddy не запустился. $HALF" "$(sentence "$text")"
    same "self-steal: ... the files" "$before" "$(files | head -n 3)"
    check "self-steal: ... and the certificate, which the clients of the node need" test "$(curl -s -m 2 -o /dev/null -H "Host: localhost" -w '%{time_appconnect}' --resolve site.example:9443:127.0.0.1 https://site.example:9443/)" != 0.000000
  done
done
KIND=own; server_with own; own_site off; text=$(item 2 new.example 1)
same "self-steal: the own website has stopped, then another domain: that one stays" "✘ Сертификат есть, но твой сайт в контейнере не отвечает. Запусти его. new.example" "$(sentence "$text") $(site_domain)"
contains "self-steal: ... and it says what to change in the panel" "$text" "1. Профиль ноды: serverNames. Если есть Hysteria2, то и домен в обоих путях к файлам сертификата."
server_with ready; before=$(files); orders up-fails=; text=$(item 2 new.example 1)
contains "self-steal: the return fails too: it says so, with the folder of the old files" "$(sentence "$text")" "✘ Новый Caddy не запустился. Вернуть прежний сайт не вышло. Прежние файлы: $STATE/caddy-20"
same "self-steal: ... they are in it" "$(head -n 3 <<< "$before" | cut -d ' ' -f 1)" "$(cd "$(sentence "$text" | sed 's/.*файлы: //')" && sha256sum .env docker-compose.yml Caddyfile | cut -d ' ' -f 1)"
server_with ready; orders no-certificate=1 word=connection; rm -f "$BASE/once"
echo 'start_caddy() { cd "$CADDY"; docker compose up -d; if [ -e "$BASE/once" ]; then return 1; fi; touch "$BASE/once"; }' > "$BASE/more"
contains "self-steal: at the return Docker reports a fault, but the old site answers: that counts" "$(sentence "$(item 2 new.example 1)")" "$RETURNED"
server_with ready; orders wrong-page=1; rm -f "$BASE/once"
echo 'mv() { if [[ ${*: -1} == */Caddyfile ]]; then if [ -e "$BASE/once" ]; then return 1; fi; touch "$BASE/once"; fi; command mv "$@"; }' > "$BASE/more"
contains "self-steal: at the return a file does not get its name: it does not say that the certificate is valid" "$(sentence "$(item 2 new.example 1)")" "✘ Открывалась не та страница. Вернуть прежний сайт не вышло."
sed -i 's/timeout -k 1 4 docker/timeout -k 1 1 docker/' "$BASE/quick"
server_with ready; orders hangs=; began=$SECONDS; text=$(item 2 -)
sed -i 's/timeout -k 1 1 docker/timeout -k 1 4 docker/' "$BASE/quick"
check "self-steal: Docker answers no question: the item ends all the same ($((SECONDS - began)) s with the short limits)" test $((SECONDS - began)) -lt 40
contains "self-steal: ... with a sentence" "$(sentence "$text")" "✘ "

# ---------- a change that succeeds ----------

server_with ready; page=$(get site.example); text=$(item 2 new.example 1)
same "another domain: the same page under the new name" "$GOOD $page" "$(sentence "$text") $(get new.example)"
contains "another domain: the warning comes before" "$text" "После смены новые подключения через REALITY не пройдут, пока новый домен не вписан в панели и клиенты не обновили подписку."
contains "another domain: ... and afterwards the list for the panel" "$text" "Теперь замени старый домен на новый в панели:"
server_with ready; before=$(files); item 2 new.example 0 > /dev/null; same "another domain: 'back' after the warning: nothing changed" "$before 1" "$(files) $(cat "$FAKE/ups")"
server_with ready; before=$(files); text=$(item 2 -)
same "the same domain: Caddy starts anew, the files are the same" "$GOOD $before 2" "$(sentence "$text") $(files) $(cat "$FAKE/ups")"
lacks "the same domain: ... without the warning" "$text" REALITY
server_with ready; text=$(item 3)
same "the other way, to the own website" "$GOOD own website 200" "$(sentence "$text") $(get site.example)"
server_with ready; before=$(files); own_site off; same "self-steal: the own website does not answer: nothing changed, also at the change of the way" "✘ Сначала загрузи $before" "$(sentence "$(item 3)" | cut -d ' ' -f 1-3) $(files)"
for KIND in own old; do
  server_with $KIND; text=$(item 1 2)
  contains "the other way, to a ready site ($KIND)" "$(sentence "$text") $(get site.example)" "$GOOD <title>"
  contains "the other way: ... nobody sees the own website any more, it says so" "$text" "Твой сайт в контейнере теперь никто не видит. Сам контейнер остался как был."
  same "the other way: ... it has run on" "own website" "$(curl -s http://127.0.0.1:3090/)"
done
server_with own; orders no-certificate= word=connection; up; text=$(item 1 2)
contains "the other way, without a certificate before and after" "$(sentence "$text")" "✘ Let's Encrypt не достучался до сервера."
lacks "the other way: ... then it does not say who is seen" "$text" "никто не видит"

elif [ "$PART" = page ]; then

# ---------- what the page shows ----------

openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -days 5 -subj /CN=test2 -addext "subjectAltName=DNS:site.example" -keyout "$BASE/soon.key" -out "$BASE/soon.pem" 2> /dev/null # for later: in its first second it has five whole days left, then four
cat "$BASE/soon.pem" >> /etc/ssl/certs/ca-certificates.crt
server_with ready; text=$(item 0) since=$(readlink /opt/caddy/www/current | sed -E 's/.*-([0-9]{4})-([0-9]{2})-([0-9]{2})_.*/\3.\2.\1/') # not "today": midnight can come in between
for part in "Self-steal  ● отвечает, сертификат действует" "Домен       site.example" "Сайт        Первый, с $since" "Сертификат  ● до $ENDS, ещё 89 дн., продлевается сам" "Через ноду  ○ ноды ещё нет" \
  "В профиле ноды: target 127.0.0.1:9443, serverNames твой домен, xver 0." $'CURSOR 1\nLINE 1|Сменить сайт||сразу, без перезапуска\nLINE 2|Сменить домен||Enter оставит прежний и запустит Caddy заново\nLINE 3|Свой сайт в Docker||вместо готового\nLINE 0|Назад'; do
  contains "page, ready site: ${part%%$'\n'*}" "$text" "$part"
done
server_with own; text=$(item 0)
contains "page, own website" "$text" "Сайт        ● свой, в контейнере на 127.0.0.1:3090"
contains "page, own website: the cursor is on 'back'" "$text" $'CURSOR 0\nLINE 1|Готовый сайт||вместо своего, страницы даст скрипт\nLINE 2|Сменить домен||Enter оставит прежний и запустит Caddy заново\nLINE 0|Назад'
server_with old; before=$(cd /opt/caddy && find . -printf '%p %s %T@ %m\n' | sort; files); item 0 > /dev/null
same "self-steal: opened on a server with 1.0: not one byte has changed" "$before" "$(cd /opt/caddy && find . -printf '%p %s %T@ %m\n' | sort; files)"
same "self-steal: ... and the main page is satisfied" "● отвечает, сертификат действует" "$(site_now)"
node() { # <port of this server to which 443 leads>: stands for the node
  python3 -c '
import socket, sys, threading
def copy(a, b):
    try:
        while data := a.recv(65536): b.sendall(data)
    except OSError: pass
    for s in (a, b):
        try: s.shutdown(socket.SHUT_RDWR)
        except OSError: pass
server = socket.create_server(("0.0.0.0", 443))
while True:
    client = server.accept()[0]; target = socket.create_connection(("127.0.0.1", int(sys.argv[1])))
    for pair in ((client, target), (target, client)): threading.Thread(target=copy, args=pair, daemon=True).start()' "$1" & NODE=$!
  for _ in {1..50}; do [ -z "$(ss -Hltn 'sport = :443')" ] || break; sleep 0.1; done
}
WELL="● порт 443 ведёт к этому сайту"
sed 's/^WINDOW=20 /WINDOW=1 /' "$HERE/../live-check.sh" > "$BASE/live"
live() { bash "$BASE/live" 2>&1 | sed '/^== Итог/q' | grep -A 1 -E '^[A-Z]+ +(Self-steal|Сайт|Сайт через ноду):' | grep -vE '^(--|[A-Z]+ +Psiphon)' | sed -E 's/^ +/ /' | tr -d '\n' | sed -E 's/(OK|BAD|LOOK|NONE) +/\n\1 /g' | grep .; } # its lines about the site, each in one piece
server_with ready; live > "$BASE/live-alone" & wait $!
node 9443
contains "page: the node leads to the site" "$(item 0)" "Через ноду  $WELL"
live > "$BASE/live-ready"
own_site 200; server_with own; own_site off; text=$(item 0)
contains "self-steal: the own website stops later: the page says so" "$text" "▲ контейнер на 127.0.0.1:3090 не отвечает: посетители видят ошибку, клиенты ноды работают"
contains "self-steal: ... 'Через ноду' does not blame the node" "$text" "$WELL"
contains "self-steal: ... nor the certificate" "$text" "Сертификат  ● до"
live > "$BASE/live-stopped"
waited() { echo "$(wc -l < "$BASE/own.asked") $(if [ $((SECONDS - $1)) -lt 40 ]; then echo "given up"; else echo "after $((SECONDS - $1)) s"; fi)"; } # <since when>: how often the website was asked. It hangs for 60 seconds, and a slow machine alone never takes that long
own_site hangs; began=$SECONDS; text=$(item 0); waited=$(waited "$began")
contains "self-steal: ... the same when it hangs" "$text" "▲ контейнер на 127.0.0.1:3090 не отвечает"
contains "self-steal: ... 'Через ноду' too" "$text" "$WELL"
same "self-steal: ... it is waited for once, not at every row" "1 given up" "$waited"
own_site hangs; began=$SECONDS; text=$(live); waited=$(waited "$began")
contains "live-check: ... the same" "$text" "BAD Сайт: твой сайт в контейнере не отвечает"
same "live-check: ... here it is waited for once too" "1 given up" "$waited"
kill $NODE; server_with ready; node 3090; live > "$BASE/live-other"
contains "page: something else answers on port 443" "$(item 0)" "▲ на порту 443 отвечает не этот сайт: проверь target в профиле ноды"
kill $NODE
server_with ready; orders wrong-page=; up; live > "$BASE/live-page"
server_with ready; orders open=; up
contains "live-check: the other faults of a Caddyfile that is not ours" "$(live)" "BAD Сайт: порт 80 не ведёт на https, без имени в запросе соединение не выходит, порт 9443 открыт не только внутри сервера"
server_with ready; kill -9 "$(cat "$FAKE/pid")"; live > "$BASE/live-down"
same "main page: Caddy is down" "✘ Caddy не запущен: «Сменить домен» и Enter" "$(site_now)"
same "live-check: a ready site, no node yet" "OK Self-steal: отвечает, сертификат действует ещё 89 дн.
OK Сайт: готовый, страница та, что выбрана, выдуманный адрес даёт 404
NONE Сайт через ноду: порт 443 никто не слушает, ноды ещё нет" "$(cat "$BASE/live-alone")"
same "live-check: ... with a node" "OK Сайт через ноду: порт 443 ведёт к нему" "$(tail -n 1 "$BASE/live-ready")"
same "live-check: the own website has stopped: only that is a fault" "OK Self-steal: отвечает, сертификат действует ещё 89 дн.
BAD Сайт: твой сайт в контейнере не отвечает
OK Сайт через ноду: порт 443 ведёт к нему" "$(sed -E 's/: node-setup, пункт 5//' "$BASE/live-stopped")"
contains "live-check: something else on port 443" "$(cat "$BASE/live-other")" "LOOK Сайт через ноду: на порту 443 отвечает не он: проверь target в профиле ноды"
contains "live-check: another page" "$(cat "$BASE/live-page")" "BAD Сайт: открывается не та страница, выдуманный адрес не даёт 404"
contains "live-check: Caddy is down" "$(cat "$BASE/live-down")" "BAD Self-steal: не отвечает или нет сертификата"
lacks "live-check: ... and then nothing about the page" "$(cat "$BASE/live-down")" "Сайт"
server_with ready; cp "$FAKE/certificate.pem" "$BASE/long.pem"; cat "$BASE/soon.key" "$BASE/soon.pem" > "$FAKE/certificate.pem"; up
contains "page: a certificate that ends soon" "$(item 0)" "▲ кончится через 4 дн., а новый не пришёл"
contains "live-check: ... too" "$(live)" "LOOK Self-steal: отвечает, но сертификат кончится через "
cp "$BASE/long.pem" "$FAKE/certificate.pem"

# ---------- Ctrl+C and a closed window ----------

if command -v tmux > /dev/null; then
  TURN=0
  broken_off() { # <text that says when> <C-c or close> <order> ...: what is there afterwards
    server_with ready; orders "${@:3}"
    TURN=$((TURN + 1)); : > "$BASE/window"; BEFORE=$(wc -l < "$JOURNAL")
    tmux -S "$BASE/w$TURN" -f /dev/null new-session -d -s t -x 100 -y 40 "env PATH='$PATH' bash '$BASE/item' 2 new.example 1 2>&1 | tee -i '$BASE/window'"
    for _ in {1..80}; do ! eval "$1" || break; sleep 0.1; done
    eval "$1" || echo "this moment never came"
    sleep 0.3
    if [ "$2" = close ]; then tmux -S "$BASE/w$TURN" kill-server; else tmux -S "$BASE/w$TURN" send-keys C-c; fi 2> /dev/null
    flock -w 20 /run/node-setup.lock true || echo "the lock is still held"
    tmux -S "$BASE/w$TURN" kill-server 2> /dev/null
    for _ in {1..3}; do sleep 0.3; done
    echo "$(site_domain) $(site_fault) $(tail -n +"$((BEFORE + 1))" "$JOURNAL" | cut -c 19- | grep -c '^[✔✘] ')"
  }
  during_up='[ "$(cat "$FAKE/ups")" = 2 ]'
  waiting='[ -s "$FAKE/log" ]' # there is a word of Let's Encrypt in it
  for how in C-c close; do
    same "self-steal: $how during the start of Caddy: the change goes on to its end" "new.example  1" "$(broken_off "$during_up" $how up-slow=1)"
    same "self-steal: $how during the wait for the certificate: the old site is back" "site.example  1" "$(broken_off "$waiting" $how no-certificate=1 word=connection)"
  done
else echo "SKIP  tmux is not installed here"; fi

fi

# ---------- at the end ----------

own_site off; [ ! -s "$FAKE/pid" ] || kill -9 "$(cat "$FAKE/pid")" 2> /dev/null
same "no error between the lines of any screen, and the lock was always free" "" "$(grep -E 'Killed|THE LOCK|NO ANSWER|NO SUCH LINE|: line [0-9]+:|CODE [1-9]|^(mv|cp|cat|grep|date|sed|find|curl|mkdir|ln|readlink|sync): ' "$BASE/screens" | sort | uniq -c)"
same "the random number of a site is neither in the log nor in the journal" "" "$(grep -n 77777 "$BASE/log" "$JOURNAL")"
same "nothing private in the journal" "" "$(leaked "$JOURNAL"; grep -nE 'Invented|new\.|2001|another' "$JOURNAL")"
summary "self-steal $PART"
