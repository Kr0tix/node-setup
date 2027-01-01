#!/usr/bin/env bash
# Not a real installer: a stand-in for the tests. It takes the same options, writes the same settings file, and starts socks.py. Version 2.8 is broken on purpose
set -euo pipefail
VERSION=2.7
case "$*" in "--socks --no-http" | --update) ;; *) echo "unknown options: $*"; exit 1 ;; esac
BIND=$(ip -4 -o addr show docker0 | awk '{ sub(/\/.*/, "", $4); print $4 }')
printf '%s\n' "VERSION=$VERSION" MODE=socks "BIND=$BIND" SOCKS_PORT=1080 PUBLISH_HTTP=0 > /etc/default/vps-psiphon
systemctl stop stand-in-socks 2> /dev/null || true
[ "$VERSION" = 2.8 ] || systemd-run -q --collect --unit=stand-in-socks python3 /root/stand-in/socks.py "$BIND" 1080
