#!/usr/bin/env bash
# For the virtual machines, see "update" in vm.sh, and for "update.sh real": small packages that make trouble during an update, from a source of their own on the disk.
#   planted.sh <package> ...    installs version 1 of each and offers version 2 as a security update
#     settings   has a settings file that the user has changed, and asks a question
#     services   restarts SSH and the network
#     slow       works for a minute. /run/planted-slow says that it has begun
#     port       changes the port of SSH to $PORT, after "slow"
#     needs      needs "base" in version 2, and "extra", which is not installed before. Unpacked alone it is what a reset leaves behind
#     later      has no version 2 yet
#   planted.sh offer [package] [version]    offers this one too
#   planted.sh kernel <file>    offers this older kernel, and apt prefers it as long as /etc/apt/preferences.d/planted is there
# shellcheck disable=SC2016 # texts for other shells
set -euo pipefail
PLACE=${PLACE:-/srv/planted}

build() { # <name> <version> <Depends or "">: what stands in $PLACE/work becomes a package
  mkdir -p "$PLACE/work/DEBIAN" "$PLACE/repository"
  printf '%s\n' "Package: $1" "Version: $2" "Architecture: amd64" "Maintainer: Nobody <nobody@example.com>" ${3:+"Depends: $3"} "Description: only for the test" > "$PLACE/work/DEBIAN/control"
  dpkg-deb --root-owner-group -b "$PLACE/work" "$PLACE/repository/$1_$2.deb" > /dev/null
  rm -rf -- "${PLACE:?}/work"
}

action() { # <file> <line> ...: a program that dpkg runs
  mkdir -p "$PLACE/work/DEBIAN"
  printf '%s\n' '#!/bin/sh' 'set -e' "${@:2}" > "$PLACE/work/DEBIAN/$1"
  chmod 755 "$PLACE/work/DEBIAN/$1"
}

package() { # <name> <version>
  local after=""
  mkdir -p "$PLACE/work/DEBIAN"
  if [ "$1" = settings ]; then
    mkdir -p "$PLACE/work/etc"
    echo "from version $2" > "$PLACE/work/etc/planted.conf"
    echo /etc/planted.conf > "$PLACE/work/DEBIAN/conffiles"
  fi
  if [ "$2" != 1 ]; then
    case $1 in
      settings)
        printf '%s\n' 'Template: planted/question' 'Type: boolean' 'Default: true' 'Description: Does somebody see this question?' > "$PLACE/work/DEBIAN/templates"
        action config '. /usr/share/debconf/confmodule' 'db_input critical planted/question || true' 'db_go || true'
        action postinst '. /usr/share/debconf/confmodule' 'db_get planted/question' "echo \"\$RET\" > $PLACE/answer" ;;
      services) action postinst 'for unit in ssh.service systemd-networkd.service networking.service; do if systemctl is-active -q $unit; then systemctl restart $unit; fi; done' ;;
      needs) after="planted-base (= 2), planted-extra" ;;
      extra) action preinst "if [ -e $PLACE/fail ]; then mv $PLACE/fail $PLACE/failed; sh $PLACE/failed; exit 1; fi" ;; # fails once, and then what stands there happens
      slow) action postinst 'touch /run/planted-slow' 'sleep 60' ;;
      port)
        after="planted-slow (= 2)"
        action postinst 'echo "Port '"$PORT"'" > /etc/ssh/sshd_config.d/00-planted.conf' 'systemctl daemon-reload' 'systemctl stop ssh.service' \
          'if systemctl is-enabled -q ssh.socket 2> /dev/null; then systemctl restart ssh.socket; else systemctl start ssh.service; fi' ;;
    esac
  fi
  build "planted-$1" "$2" "$after"
}

publish() {
  local file
  cd "$PLACE/repository"
  for file in *.deb; do
    dpkg-deb -f "$file"
    printf '%s\n' "Filename: ./$file" "Size: $(stat -c %s "$file")" "SHA256: $(sha256sum < "$file" | cut -d' ' -f1)" ""
  done > Packages
  printf '%s\n' 'Origin: Planted' 'Label: Planted' 'Suite: planted-security' 'Codename: planted' "Date: $(date -Ru)" 'SHA256:' " $(sha256sum < Packages | cut -d' ' -f1) $(stat -c %s Packages) Packages" > Release
  chmod -R a+rX "$PLACE"
  echo "deb [trusted=yes] file:$PLACE/repository ./" > "${SOURCE:-/etc/apt/sources.list.d/planted.list}"
}

if [ "$1" = kernel ]; then
  mkdir -p "$PLACE/repository"
  mv "$2" "$PLACE/repository/kernel.deb"
  name=$(dpkg-deb -f "$PLACE/repository/kernel.deb" Package)
  build linux-xanmod-lts-x64v3 1 "$name"
  printf '%s\n' 'Package: linux-xanmod-lts-x64v3' 'Pin: version 1' 'Pin-Priority: 1001' > /etc/apt/preferences.d/planted
elif [ "$1" = offer ]; then
  [ -z "${2:-}" ] || package "$2" "$3"
else
  for name; do [ "$name" = extra ] || package "$name" 1; done
  [ -n "${SOURCE:-}" ] || dpkg -i "$PLACE"/repository/*.deb
  rm -f -- "${PLACE:?}"/repository/*.deb
  for name; do [ "$name" = later ] || package "$name" 2; done
fi
publish
