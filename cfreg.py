#!/usr/bin/env python3
"""One-time WARP device registration for a "masque" outbound.

Python 3.12, only its standard library, and the openssl command.

  runuser -u nobody -- python3 -I cfreg.py --out DIR [--edge 162.159.198.2] [--port 8443]
                                           [--expect-spki16 eb591b36ab26ba61]

What it does, in order:
  1. Refuses root. umask 077. DIR must be a real directory owned by the current user with mode 700,
     and DIR/outbound.json, DIR/test.json must not exist yet.
  2. Opens TLS 1.3 to the WARP edge (SNI consumer-masque.cloudflareclient.com, ALPN h2, no CA check:
     the edge certificate is self-signed, trust comes from the pin), extracts the leaf SPKI and compares
     the first 16 hex chars of its SHA-256 with --expect-spki16. Mismatch: exit 3, nothing registered.
  3. Generates an X25519 key (public part only is used) and a P-256 key with openssl, via pipes.
  4. Three API calls: POST /v0a4471/reg, PATCH .../reg/<id> {secp256r1, masque},
     PATCH .../reg/<id> {warp_enabled: true}. Step 1 tries the primary API host, then the fallback host,
     only on a network error, a timeout or a non-JSON reply. An API JSON error (e.g. 403) stops: exit 4.
  5. Writes DIR/outbound.json and DIR/test.json ({"outbounds":[...]}), mode 0600, strict JSON.

Never written to disk: the device id, the API token, the X25519 private key.
Never printed: the token, the device id, any private key, any full public key.
Exit codes: 0 ok, 2 precondition, 3 edge key/TLS check, 4 API refusal or API unreachable, 5 local error.
"""

import argparse
import base64
import datetime
import hashlib
import ipaddress
import json
import os
import re
import secrets
import socket
import ssl
import stat
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

API_HOSTS = ("api.devices.cloudflare.com", "api.cloudflareclient.com")  # primary, fallback
API_PREFIX = "/v0a4471"
API_HEADERS = {
    "Content-Type": "application/json; charset=UTF-8",
    "User-Agent": "WARP for Android",
    "CF-Client-Version": "a-6.35-4471",
    "Accept": "application/json",
}
API_TIMEOUT = 15
EDGE_SNI = "consumer-masque.cloudflareclient.com"
EDGE_TIMEOUT = 10
OUT_TAG = "warp-masque"
REMOTE_DNS = ["1.1.1.1", "1.0.0.1"]
FILES = ("outbound.json", "test.json")

# DER prefixes of SubjectPublicKeyInfo for X25519 and for id-ecPublicKey + prime256v1 (uncompressed point).
X25519_SPKI_PREFIX = bytes.fromhex("302a300506032b656e032100")
P256_SPKI_PREFIX = bytes.fromhex("3059301306072a8648ce3d020106082a8648ce3d030107034200")

EXIT_OK, EXIT_PRE, EXIT_EDGE, EXIT_API, EXIT_LOCAL = 0, 2, 3, 4, 5


class Stop(Exception):
    """Controlled stop with an exit code and a message that holds no secret."""

    def __init__(self, code, message):
        super().__init__(message)
        self.code = code
        self.message = message


def say(msg):
    print(msg, flush=True)


def b64(data):
    return base64.b64encode(data).decode("ascii")


def spki16(der):
    return hashlib.sha256(der).hexdigest()[:16]


def scrub(text, limit=200):
    """Make an API message safe to print: one line, short, long key-like runs masked."""
    text = re.sub(r"[A-Za-z0-9+/=_.-]{24,}", "[masked]", str(text))
    text = " ".join(text.split())
    return text[:limit]


def openssl(args, data=None):
    """Run openssl with data on stdin; return stdout bytes. No temp files, nothing secret in argv."""
    try:
        res = subprocess.run(["openssl", *args], input=data, capture_output=True, timeout=30, check=False)
    except (OSError, subprocess.SubprocessError) as exc:
        raise Stop(EXIT_LOCAL, f"openssl {args[0]} could not run: {type(exc).__name__}") from None
    if res.returncode != 0 or not res.stdout:
        raise Stop(EXIT_LOCAL, f"openssl {args[0]} failed (rc={res.returncode})")
    return res.stdout


# ---------------------------------------------------------------- step 1: preconditions

def check_preconditions(out_dir):
    if os.geteuid() == 0:
        raise Stop(EXIT_PRE, "refusing to run as root; run as an unprivileged user (runuser -u nobody --)")
    try:
        st = os.lstat(out_dir)
    except OSError:
        raise Stop(EXIT_PRE, f"--out {out_dir}: does not exist") from None
    if not stat.S_ISDIR(st.st_mode):
        raise Stop(EXIT_PRE, f"--out {out_dir}: not a directory (symlinks are refused)")
    if st.st_uid != os.geteuid():
        raise Stop(EXIT_PRE, f"--out {out_dir}: owned by uid {st.st_uid}, not by the current uid {os.geteuid()}")
    if stat.S_IMODE(st.st_mode) != 0o700:
        raise Stop(EXIT_PRE, f"--out {out_dir}: mode {stat.S_IMODE(st.st_mode):03o}, must be 700")
    for name in FILES:
        if os.path.lexists(os.path.join(out_dir, name)):
            raise Stop(EXIT_PRE, f"{os.path.join(out_dir, name)} already exists; delete it first")


# ---------------------------------------------------------------- step 2: edge key check

def fetch_edge_cert(edge, port):
    """TLS 1.3 + ALPN h2 to the edge; return (leaf cert DER, TLS version, ALPN)."""
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
    ctx.check_hostname = False
    ctx.verify_mode = ssl.CERT_NONE  # self-signed edge cert; trust comes from the SPKI pin below
    ctx.minimum_version = ssl.TLSVersion.TLSv1_3
    ctx.set_alpn_protocols(["h2"])
    with socket.create_connection((edge, port), timeout=EDGE_TIMEOUT) as raw:
        with ctx.wrap_socket(raw, server_hostname=EDGE_SNI) as tls:
            return tls.getpeercert(binary_form=True), tls.version(), tls.selected_alpn_protocol()


def edge_spki(cert_der):
    pem = openssl(["x509", "-inform", "DER", "-noout", "-pubkey"], cert_der)
    return openssl(["pkey", "-pubin", "-outform", "DER"], pem)


def check_edge(edge, port, expect):
    try:
        cert_der, version, alpn = fetch_edge_cert(edge, port)
    except (OSError, ssl.SSLError) as exc:
        raise Stop(EXIT_EDGE, f"edge {edge}:{port} TLS failed: {type(exc).__name__}") from None
    if not cert_der:
        raise Stop(EXIT_EDGE, f"edge {edge}:{port} sent no certificate")
    spki = edge_spki(cert_der)
    got = spki16(spki)
    if version != "TLSv1.3" or alpn != "h2":
        raise Stop(EXIT_EDGE, f"edge {edge}:{port} tls={version} alpn={alpn}: need TLSv1.3 + h2")
    if got != expect:
        raise Stop(EXIT_EDGE, f"edge {edge}:{port} spki16={got} expected={expect} MISMATCH; nothing registered")
    say(f"edge {edge}:{port} tls={version} alpn={alpn} spki16={got} OK")
    return spki


# ---------------------------------------------------------------- step 3: keys

def gen_keys():
    """Return (X25519 raw public key, P-256 PKCS#8 private DER, P-256 SPKI DER)."""
    x_priv = openssl(["genpkey", "-algorithm", "X25519", "-outform", "DER"])
    x_spki = openssl(["pkey", "-inform", "DER", "-pubout", "-outform", "DER"], x_priv)
    del x_priv  # the X25519 private key is never used again and never written
    if len(x_spki) != 44 or not x_spki.startswith(X25519_SPKI_PREFIX):
        raise Stop(EXIT_LOCAL, "unexpected X25519 public key format from openssl")
    p_priv = openssl(["genpkey", "-algorithm", "EC", "-pkeyopt", "ec_paramgen_curve:P-256", "-outform", "DER"])
    p_spki = openssl(["pkey", "-inform", "DER", "-pubout", "-outform", "DER"], p_priv)
    if len(p_spki) != 91 or not p_spki.startswith(P256_SPKI_PREFIX):
        raise Stop(EXIT_LOCAL, "unexpected P-256 public key format from openssl")
    return x_spki[len(X25519_SPKI_PREFIX):], p_priv, p_spki


# ---------------------------------------------------------------- step 4: API

_OPENER = urllib.request.build_opener(
    urllib.request.ProxyHandler({}),  # ignore the settings of the environment
    urllib.request.HTTPSHandler(context=ssl.create_default_context()),  # normal CA check for the API
)


def _send(req, timeout):
    """The only network call of the API part (tests replace it)."""
    return _OPENER.open(req, timeout=timeout)


class ApiReply:
    def __init__(self, host, status, data, neterr):
        self.host = host
        self.status = status  # HTTP status or None
        self.data = data  # parsed JSON object or None
        self.neterr = neterr  # short error class name or None

    @property
    def ok(self):
        return self.data is not None and self.status is not None and 200 <= self.status < 300

    @property
    def retryable(self):
        """Network error, timeout or non-JSON reply: the next API host may be tried (step 1 only)."""
        return self.neterr is not None or self.data is None


def api_call(host, method, path, body, token=None):
    headers = dict(API_HEADERS)
    if token is not None:
        headers["Authorization"] = f"Bearer {token}"
    payload = json.dumps(body, separators=(",", ":")).encode("utf-8")
    req = urllib.request.Request(f"https://{host}{path}", data=payload, headers=headers, method=method)
    try:
        resp = _send(req, API_TIMEOUT)
        with resp:
            status, raw = resp.status, resp.read()
    except urllib.error.HTTPError as exc:
        status = exc.code
        try:
            raw = exc.read()
        except OSError:
            raw = b""
    except (urllib.error.URLError, OSError, ssl.SSLError, ValueError) as exc:
        reason = getattr(exc, "reason", exc)
        return ApiReply(host, None, None, type(reason).__name__)
    try:
        data = json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError):
        data = None
    if not isinstance(data, dict):
        data = None
    return ApiReply(host, status, data, None)


def api_errors(data):
    errs = data.get("errors") if isinstance(data, dict) else None
    msgs = [scrub(e.get("message", "")) for e in errs if isinstance(e, dict)] if isinstance(errs, list) else []
    return "; ".join(m for m in msgs if m) or "-"


def report(step, rep):
    if rep.neterr:
        say(f"api {rep.host} {step} network-error={rep.neterr}")
    elif rep.data is None:
        say(f"api {rep.host} {step} {rep.status} non-json-reply")
    elif rep.ok:
        say(f"api {rep.host} {step} {rep.status}")
    else:
        say(f"api {rep.host} {step} {rep.status} errors={api_errors(rep.data)}")


def fail_api(step, rep):
    if rep.neterr or rep.data is None:
        raise Stop(EXIT_API, f"api step {step} failed on {rep.host}; nothing more is sent")
    hint = " (Cloudflare refuses this network)" if rep.status == 403 else ""
    raise Stop(EXIT_API, f"api step {step} refused by {rep.host} HTTP {rep.status}{hint}; nothing more is sent")


def get_path(data, *keys):
    for k in keys:
        if not isinstance(data, dict):
            return None
        data = data.get(k)
    return data


def register(x_pub_raw, p_spki):
    """Run the 3 API steps; return (account_type, warp_enabled text, IPv4 string)."""
    body1 = {
        "key": b64(x_pub_raw),
        "install_id": "",
        "fcm_token": "",
        "tos": datetime.datetime.now().astimezone().isoformat(timespec="milliseconds"),
        "model": "PC",
        "serial_number": secrets.token_hex(8),
        "os_version": "",
        "key_type": "curve25519",
        "tunnel_type": "wireguard",
        "locale": "en_US",
    }
    rep = None
    for host in API_HOSTS:
        rep = api_call(host, "POST", f"{API_PREFIX}/reg", body1)
        report("reg", rep)
        if not rep.retryable:
            break
    if not rep.ok:
        fail_api("reg", rep)
    host, reg = rep.host, rep.data
    dev_id, token = reg.get("id"), reg.get("token")
    if not isinstance(dev_id, str) or not dev_id or not isinstance(token, str) or not token:
        raise Stop(EXIT_API, "api step reg: reply has no device id or token")
    dev_path = f"{API_PREFIX}/reg/{urllib.parse.quote(dev_id, safe='')}"

    rep2 = api_call(host, "PATCH", dev_path, {"key": b64(p_spki), "key_type": "secp256r1", "tunnel_type": "masque"},
                    token)
    report("masque-key", rep2)
    if not rep2.ok:
        fail_api("masque-key", rep2)

    rep3 = api_call(host, "PATCH", dev_path, {"warp_enabled": True}, token)
    report("warp-enabled", rep3)
    if not rep3.ok:
        fail_api("warp-enabled", rep3)
    del token, dev_id

    warp_enabled = rep3.data.get("warp_enabled")
    if warp_enabled is False:
        raise Stop(EXIT_API, "api step warp-enabled: reply says warp_enabled=false")
    we = "true" if warp_enabled is True else "patched(not-in-reply)"

    v4 = get_path(rep2.data, "config", "interface", "addresses", "v4") or get_path(
        reg, "config", "interface", "addresses", "v4")
    try:
        v4 = str(ipaddress.IPv4Address(v4))
    except (ipaddress.AddressValueError, ValueError, TypeError):
        raise Stop(EXIT_API, "api: no valid IPv4 address assigned in the replies") from None
    account_type = get_path(rep2.data, "account", "account_type") or get_path(reg, "account", "account_type") or "-"
    return scrub(account_type, 40), we, v4


# ---------------------------------------------------------------- step 5: files

def build_outbound(edge, port, p_priv, edge_spki_der, v4):
    return {
        "tag": OUT_TAG,
        "protocol": "masque",
        "settings": {"address": edge, "port": port, "remoteDNS": list(REMOTE_DNS)},
        "streamSettings": {
            "network": "masque",
            "security": "tls",
            "tlsSettings": {"serverName": EDGE_SNI, "alpn": ["h2"]},
            "masqueSettings": {
                "warp": {
                    "privateKey": b64(p_priv),
                    "publicKey": b64(edge_spki_der),
                    "address": [f"{v4}/32"],
                }
            },
        },
    }


def write_private(path, obj):
    text = json.dumps(obj, indent=2, ensure_ascii=True, allow_nan=False) + "\n"
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0)
    fd = os.open(path, flags, 0o600)
    with os.fdopen(fd, "w", encoding="ascii") as fh:
        fh.write(text)
    os.chmod(path, 0o600)
    return stat.S_IMODE(os.stat(path).st_mode)


# ---------------------------------------------------------------- main

def parse_args(argv):
    ap = argparse.ArgumentParser(description="One-time WARP MASQUE device registration.")
    ap.add_argument("--out", required=True, help="existing directory, owned by you, mode 700")
    ap.add_argument("--edge", default="162.159.198.2", help="WARP MASQUE edge IPv4 address")
    ap.add_argument("--port", type=int, default=8443, help="edge TCP port (8443 or 443)")
    ap.add_argument("--expect-spki16", default="eb591b36ab26ba61", help="pinned edge key fingerprint")
    args = ap.parse_args(argv)
    try:
        args.edge = str(ipaddress.IPv4Address(args.edge))
    except ipaddress.AddressValueError:
        raise Stop(EXIT_PRE, "--edge must be an IPv4 address") from None
    if not 1 <= args.port <= 65535:
        raise Stop(EXIT_PRE, "--port out of range")
    if not re.fullmatch(r"[0-9a-f]{16}", args.expect_spki16):
        raise Stop(EXIT_PRE, "--expect-spki16 must be 16 lowercase hex characters")
    args.out = os.path.abspath(args.out)
    return args


def main(argv=None):
    os.umask(0o077)
    try:
        args = parse_args(argv)
        check_preconditions(args.out)
        edge_spki_der = check_edge(args.edge, args.port, args.expect_spki16)
        x_pub, p_priv, p_spki = gen_keys()
        account_type, warp_enabled, v4 = register(x_pub, p_spki)
        say(f"account_type={account_type} warp_enabled={warp_enabled} v4={v4}")
        say(f"device key spki16={spki16(p_spki)}")
        outbound = build_outbound(args.edge, args.port, p_priv, edge_spki_der, v4)
        del p_priv
        paths = [os.path.join(args.out, n) for n in FILES]
        m1 = write_private(paths[0], outbound)
        m2 = write_private(paths[1], {"outbounds": [outbound]})
        say(f"wrote {paths[0]} ({m1:04o}), {paths[1]} ({m2:04o})")
        return EXIT_OK
    except Stop as stop:
        print(f"STOP: {stop.message}", file=sys.stderr, flush=True)
        return stop.code
    except Exception as exc:  # no stack dump: exception text could hold key material
        print(f"STOP: unexpected local error {type(exc).__name__}", file=sys.stderr, flush=True)
        return EXIT_LOCAL


if __name__ == "__main__":
    sys.exit(main())
