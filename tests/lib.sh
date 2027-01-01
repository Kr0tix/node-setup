# shellcheck shell=bash
# One line per test: PASS or FAIL, the name, and what was wrong. At the end one line SUMMARY.
PASSED=0 FAILED=0
ok() { PASSED=$((PASSED + 1)); echo "PASS  $1"; }
bad() { FAILED=$((FAILED + 1)); echo "FAIL  $1${2:+  --  ${2//$'\n'/ | }}"; }
check() { local name=$1; shift; if "$@"; then ok "$name"; else bad "$name" "$*"; fi; }                # <name> <command> ...
same() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected: $2, got: $3"; fi; }               # <name> <expected> <got>
contains() { if [[ $2 == *"$3"* ]]; then ok "$1"; else bad "$1" "missing: $3, got: $2"; fi; }         # <name> <text> <part>
lacks() { if [[ $2 != *"$3"* ]]; then ok "$1"; else bad "$1" "must not be there: $3"; fi; }           # <name> <text> <part>
summary() { echo "SUMMARY  $1: $PASSED passed, $FAILED failed"; [ "$FAILED" = 0 ]; }
leak() { # what programs and files of a server can say, and what the journal and the report must never have. All of it is invented
  cat <<'LEAK'
curl: (28) Failed to connect to 192.0.2.77 port 443: https://user:short@secret.example/x?token=planted
Error response from daemon: container /secret-box, Host(`secret.example`), mail admin@secret.example
gateway 198.51.100.77, fe80::1234:5678:9abc:def0, 2001:db8:77::1, 10.77.0.5, 52:54:00:77:77:77
vless://0b6a3f58-7777-4777-8777-0123456789ab@secret.example:443 bot 77777:planted-token key=cGxhbnRlZA== password hunter7
elements = { 198.51.100.77, 203.0.113.77 }
LEAK
}
leaked() { # <file>: its lines with something private in them. Only the versions of packages may look like an address
  grep -vE '  Пакет [a-z0-9][a-z0-9+.-]*:' "$1" | grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}|([0-9a-fA-F]{1,4}:){3}|::|://|@|77777|[0-9a-f]{8}-[0-9a-f]{4}|cGxhbn|hunter|short|secret|example|planted|friend|server-1|(^|[^/[:alnum:]])home'
}
