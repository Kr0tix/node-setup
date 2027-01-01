#!/usr/bin/env bash
# For the workflow: installs packages on GitHub's computer. Its package server was once so slow that this took half an hour,
# so a download that does not end in time goes on from the general server of Ubuntu.
#   sudo tests/packages.sh <package> ...
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
for _ in 1 2 3; do
  timeout 240 apt-get -q -o Acquire::Retries=3 update && timeout 240 apt-get -q -y --no-install-recommends --download-only install "$@" && break
  sed -i 's|//azure\.archive|//archive|' /etc/apt/apt-mirrors.txt /etc/apt/sources.list.d/*.sources /etc/apt/sources.list
done
apt-get -q -y --no-install-recommends install "$@"
