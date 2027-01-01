#!/usr/bin/env python3
"""Stands for Docker in self-steal.sh, with one container: "caddy". Started from /opt/caddy it reads the same files as the real one and answers on
127.0.0.1:9443, with a certificate that the test trusts. Its state is in the folder $FAKE. A file there is an order, with a number in it only for so many times:
  up-fails         the old container is gone, the new one does not start
  up-hangs         the same, and it does not end, not even when it is told to
  up-slow          it takes a second and a half. Like the real one it ends when somebody presses Ctrl+C
  restarts         Caddy starts again and again
  late             the container is there, but does not run yet: so many questions long
  wrong-page       Caddy shows another page
  open             9443 is open to everybody, without a name it does not connect, and port 80 leads nowhere
  no-certificate   there is none. Or with names of domains in it: none for these. The word of Let's Encrypt is in "word"
  hangs            every question to Docker takes forever"""
import http.server, os, signal, socket, ssl, subprocess, sys, threading, time, urllib.request

FAKE = os.environ["FAKE"]
CADDY = "/opt/caddy"


def order(name):
    path = f"{FAKE}/{name}"
    if not os.path.exists(path):
        return False
    times = open(path).read().strip()
    if times.isdigit():
        if times == "0":
            return False
        open(path, "w").write(str(int(times) - 1))
    return True


def read(name, default=""):
    try:
        return open(f"{FAKE}/{name}").read().strip()
    except FileNotFoundError:
        return default


def write(name, text):
    open(f"{FAKE}/{name}", "w").write(str(text))


def stop():
    try:
        os.kill(int(read("pid", "0") or 0) or 99999999, signal.SIGKILL)
    except ProcessLookupError:
        pass
    write("pid", "")


def up():
    signal.signal(signal.SIGINT, lambda *_: sys.exit(130))  # although the script ignores it: as the real one does
    write("ups", int(read("ups", "0")) + 1)
    settings = open(f"{CADDY}/.env").read() + open(f"{CADDY}/docker-compose.yml").read()
    domain = settings.split("SITE_DOMAIN=")[1].split("\n")[0]
    stop()
    if order("up-hangs"):
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        time.sleep(100)
    if order("up-fails"):
        sys.exit("Error response from daemon: no")
    if order("up-slow"):
        time.sleep(1.5)
    again = order("restarts")
    write("restarts-seen", 3 if again else 0)
    kind = "own" if "reverse_proxy" in open(f"{CADDY}/Caddyfile").read() else "ready"
    word = read("word")
    names = read("no-certificate")
    refused = domain in names.split() if "." in names else order("no-certificate")
    write("log", f'{{"level":"error","msg":"could not get certificate from issuer","identifier":"{domain}","error":"HTTP 400 urn:ietf:params:acme:error:{word} - 192.0.2.77, 2001:db8:77::1: secret.example"}}' if refused and word else "")
    fault = "another" if kind == "ready" and order("wrong-page") else "open" if order("open") else ""
    server = subprocess.Popen([sys.executable, __file__, "serve", domain, kind, fault, "refused" if refused else "", "ends" if again else ""], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    write("pid", server.pid)
    for _ in range(100):
        try:
            return socket.create_connection(("127.0.0.1", 9443), 1).close()
        except OSError:
            time.sleep(0.05)


def serve(domain, kind, fault, refused, ends):
    if ends:
        threading.Timer(1, os._exit, [1]).start()

    class Caddy(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, *_):
            pass

        def answer(self, code, text, **headers):
            self.send_response(code)
            for name, value in headers.items():
                self.send_header(name, value)
            self.send_header("Content-Length", str(len(text)))
            self.end_headers()
            self.wfile.write(text)

        def do_GET(self):
            if fault == "open" and not isinstance(self.connection, ssl.SSLSocket):
                self.answer(404, b"")
            elif self.headers["Host"].split(":")[0] != domain or not isinstance(self.connection, ssl.SSLSocket):
                self.answer(301, b"", Location=f"https://{domain}{self.path}")
            elif kind == "own":
                try:
                    self.answer(200, urllib.request.urlopen("http://127.0.0.1:3090/", timeout=60).read())
                except OSError:
                    self.answer(502, b"")
            elif fault == "another":
                self.answer(200, b"another")
            elif self.path == "/":
                self.answer(200, open(f"{CADDY}/www/current/index.html", "rb").read())
            else:
                self.answer(404, open(f"{CADDY}/www/current/404.html", "rb").read())

    def choose(connection, name, context):
        if name not in (None, domain) or refused or (fault == "open" and not name):
            return ssl.ALERT_DESCRIPTION_INTERNAL_ERROR

    class Server(http.server.ThreadingHTTPServer):
        def handle_error(self, *_):
            pass

    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(f"{FAKE}/certificate.pem")
    context.sni_callback = choose
    web = Server(("0.0.0.0" if fault == "open" else "127.0.0.1", 9443), Caddy)
    web.socket = context.wrap_socket(web.socket, server_side=True, do_handshake_on_connect=False)
    threading.Thread(target=Server(("0.0.0.0", 80), Caddy).serve_forever, daemon=True).start()
    web.serve_forever()


asked = " ".join(sys.argv[1:])
if sys.argv[1] == "serve":
    signal.signal(signal.SIGTERM, signal.SIG_DFL)
    serve(*sys.argv[2:])
if sys.argv[1] in ("inspect", "logs") and order("hangs"):
    signal.signal(signal.SIGTERM, signal.SIG_IGN)
    time.sleep(100)
if asked.startswith("compose up"):
    up()
elif sys.argv[1] == "logs":
    print(read("log"))
elif sys.argv[1] == "inspect" and asked.endswith(" caddy"):
    alive = read("pid") and os.path.exists(f"/proc/{read('pid')}")
    if "RestartCount" in asked:
        print(read("restarts-seen", "0"))
    elif "Pid" in asked:
        print(read("pid") if alive else 0)
    elif not read("pid") and not read("ups"):
        sys.exit("Error: No such object: caddy")
    elif order("late"):
        print("created")
    else:
        print("running" if alive else "restarting" if read("restarts-seen", "0") != "0" else "exited")
elif sys.argv[1] == "pull" and order("pull-fails"):
    sys.exit("Error response from daemon: dial tcp 192.0.2.77:443: connect: connection refused")
elif asked.startswith("image inspect") and os.path.exists(f"{FAKE}/no-image"):
    sys.exit(1)
