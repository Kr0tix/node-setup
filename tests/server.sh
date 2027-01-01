# shellcheck shell=bash disable=SC1090,SC1091,SC2016,SC2034 # sourced files; texts for other shells; variables for the functions of the script
# Used by files.sh, optimization.sh, docker.sh, menu.sh, pages.sh and update.sh. They run in a mount namespace of their own, with a copy of
# /etc and empty folders over the others that the script writes to, so nothing outside changes. Needs root.
# systemctl and update-grub are stand-ins here. The real ones are in vm.sh.
set -uo pipefail
# A network of its own too: while one test lets nft check the rules, the table is visible for a moment to every other one.
# And processes of its own: no signal of a test can reach anything else, and nothing is left over at the end
if [ "${INSIDE:-}" != yes ]; then INSIDE=yes exec unshare -n -m -p --fork --kill-child --mount-proc --propagation private bash "$0" "$@"; fi
trap 'exit 130' INT TERM # the first process of such a room ignores them otherwise
ip link set lo up
source "$HERE/lib.sh"
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# ---------- a server made of files ----------

BASE=$(mktemp -d)
mount -t tmpfs tmpfs "$BASE"
mkdir -p "$BASE"/{etc,bin}
# Without /etc/skel: on the computers of GitHub it holds whole compilers, and every part would keep a copy of them in memory
find /etc -mindepth 1 -maxdepth 1 ! -name skel -exec cp -a -t "$BASE/etc" {} + 2> /dev/null
for folder in /boot /run /var/backups /var/lib /var/log /usr/local/sbin /root /opt; do mount -t tmpfs tmpfs "$folder"; done
mount --bind "$BASE/etc" /etc
for folder in /etc /boot /run /var/backups /var/lib /var/log /usr/local/sbin /root /opt; do # from here on files are deleted: only in the copies
  [ "$(stat -f -c %T "$folder")" = tmpfs ] || { echo "FAIL  $folder is not a copy, stopped before anything was touched"; exit 1; }
done
export CALLS=$BASE/calls
cat > "$BASE/bin/systemctl" <<'STUB'
#!/usr/bin/env bash
echo "systemctl $*" >> "$CALLS"
wants=/etc/systemd/system
case "$*" in
  "enable --now node-setup-undo.timer") [ ! -e "$CALLS.no-timer" ] || exit 1; mkdir -p $wants/timers.target.wants; ln -sf ../node-setup-undo.timer $wants/timers.target.wants/ ;;
  "disable --now node-setup-undo.timer" | "disable node-setup-undo.timer") rm -f $wants/timers.target.wants/node-setup-undo.timer ;;
  "stop node-setup-undo.timer") if [ -e "$CALLS.slow" ]; then touch "$CALLS.stopping"; sleep 1; fi ;;
  "enable nftables") mkdir -p $wants/sysinit.target.wants; ln -sf /usr/lib/systemd/system/nftables.service $wants/sysinit.target.wants/ ;;
  "enable node-setup-tune.service") mkdir -p $wants/multi-user.target.wants; ln -sf ../node-setup-tune.service $wants/multi-user.target.wants/ ;;
  *"is-active -q node-setup-tune.service") [ -L $wants/multi-user.target.wants/node-setup-tune.service ] ;;
  is-system-running) if [ -e "$CALLS.starting" ]; then echo starting; exit 1; else echo running; fi ;;
  list-jobs*) printf '%s\n' "7 multi-user.target start waiting" "9 node-setup-tune.service start running" ;;
  show*DefaultLimit*) echo 1048576 ;;
  "is-active node-setup-undo.timer") [ -L $wants/timers.target.wants/node-setup-undo.timer ] && echo active ;;
  "is-active node-setup-undo.service") if [ -e "$CALLS.undoing" ]; then echo activating; else echo inactive; fi; exit 3 ;;
  "is-active -q node-setup-update.service") [ -e "$CALLS.update-runs" ] ;;
  "is-enabled ssh.service ssh.socket") cat "$CALLS.ssh-starts" 2> /dev/null || printf '%s\n' disabled enabled ;;
  "is-active -q systemd-logind") [ -e "$CALLS.logind" ] || exit 3 ;;
  is-active* | is-enabled*) exit 3 ;;
  "start --no-block node-setup-undo.service") [ ! -e "$CALLS.no-undo" ] || exit 1 ;;
  reboot) if [ -e "$CALLS.no-reboot" ]; then echo "Call to Reboot failed: Operation denied due to active block inhibitor" >&2; exit 1; fi ;; # systemd 257 and newer, while apt installs
esac
STUB
printf '#!/bin/sh\necho /swapfile file 1G\n' > "$BASE/bin/swapon" # there is one, so none is created on the real disk
printf '#!/bin/sh\n[ ! -e "$CALLS.no-reboot" ] || echo "APT 0 root 99 apt-get shutdown APT is installing or removing packages block"\n' > "$BASE/bin/systemd-inhibit"
printf '#!/bin/sh\nexit 1\n' > "$BASE/bin/systemd-detect-virt" # not a container, although the computer of a developer can be one
for tool in ethtool irqbalance; do printf '#!/bin/sh\n' > "$BASE/bin/$tool"; done
cat > "$BASE/bin/update-grub" <<'STUB'
#!/usr/bin/env bash
# like GRUB 2.12: the kernel of the order file comes first, otherwise the one with the highest number. A start file is only named if it is there
echo update-grub >> "$CALLS"
[ ! -e "$CALLS.no-grub" ] || exit 1
for file in /etc/default/grub.d/*.cfg; do [ ! -r "$file" ] || source "$file"; done
[ ! -e "$CALLS.old-grub" ] || GRUB_TOP_LEVEL="" # GRUB 2.06 does not know this word
if [ "${GRUB_DEFAULT:=0}" = saved ]; then GRUB_DEFAULT='${saved_entry}'; fi
id=gnulinux-simple-1111
{ sed '/^menuentry/,$d' /boot/grub/grub.cfg | D=$GRUB_DEFAULT awk '/set default=/ && !/next_entry/ { sub(/".*"/, "\"" ENVIRON["D"] "\"") } { print }'
  for kernel in ${GRUB_TOP_LEVEL:-} $(ls /boot/vmlinuz-* | sort -Vr); do
    printf "menuentry 'x' \$menuentry_id_option '%s' {\n\tlinux\t%s root=x\n" "$id" "$kernel"; id=gnulinux-${kernel#*vmlinuz-}-advanced-1111
    [ ! -e "/boot/initrd.img-${kernel#*vmlinuz-}" ] || printf '\tinitrd\t/boot/microcode.cpio /boot/initrd.img-%s\n' "${kernel#*vmlinuz-}"
    echo '}'
  done; } > /boot/grub/grub.cfg.new
mv /boot/grub/grub.cfg.new /boot/grub/grub.cfg
STUB
command -v sshd > /dev/null || cat > "$BASE/bin/sshd" <<'STUB'
#!/usr/bin/env bash
# like sshd -T: ports add up, of everything else the first value counts, and a port that is no number is an error
main=/etc/ssh/sshd_config
{ ! grep -qi "^Include" $main || cat /etc/ssh/sshd_config.d/*.conf 2> /dev/null; cat $main; echo; echo PasswordAuthentication yes; } | awk '
  /^[ \t]*#/ || NF < 2 { next }
  { key = tolower($1) }
  key == "port" { if ($2 !~ /^[0-9]+$/) exit wrong = 1; ports = ports "port " $2 "\n"; next }
  !seen[key]++ { print key, tolower($2) }
  END { if (wrong) exit 255; printf "%s", ports ? ports : "port 22\n" }'
STUB
chmod +x "$BASE"/bin/*
export PATH=$BASE/bin:$PATH
install -m 755 "$HERE/../node-setup.sh" /usr/local/sbin/node-setup
source /usr/local/sbin/node-setup
set +e
try() { (set -e; "$@"); RC=$?; } # the one of the script ends with "set -e", which would end the tests at the first error
FACE="" R="" G="" Y="" C="" D="" B="" SEL="" N="" LOG=$BASE/log JOURNAL=$BASE/journal SWAP=$BASE/swapfile
touch "$LOG" "$JOURNAL"

server() { # <plain, static or ifupdown>: the files of a new server, as three providers deliver them
  find /etc/netplan /etc/network /etc/ssh/sshd_config.d /etc/nftables.d /etc/cloud /etc/node-setup /boot /var/backups/node-setup /var/lib/node-setup /etc/systemd/system/nftables.service.d /etc/systemd/system/timers.target.wants -mindepth 1 -delete 2> /dev/null
  rm -f /etc/systemd/system/sysinit.target.wants/nftables.service /etc/systemd/system/node-setup-* /etc/systemd/system/multi-user.target.wants/node-setup-* /etc/default/grub.d/{9[78]-*,*-provider.cfg}
  rm -f /etc/sysctl.d/99-zz-* /etc/modules-load.d/99-zz-* /etc/security/limits.d/99-zz-* /etc/systemd/{journald,system,user}.conf.d/50-local.conf /etc/udev/rules.d/{70-local-names,95-local}.rules
  mkdir -p /etc/netplan /etc/network/interfaces.d /etc/ssh/sshd_config.d /boot/grub /etc/node-setup
  cp "$HERE/grub.cfg" /boot/grub/grub.cfg
  touch /boot/{vmlinuz,initrd.img}-6.8.0-90-generic
  printf 'session required pam_unix.so' > /etc/pam.d/common-session # no line end
  printf 'session required pam_unix.so\nsession required pam_limits.so\n' > /etc/pam.d/common-session-noninteractive
  printf 'LABEL=root / ext4 defaults 0 1' > /etc/fstab # no line end, as some images have it
  printf '#!/usr/sbin/nft -f\nflush ruleset\n' > /etc/nftables.conf
  printf '# who may do what\n198.51.100.7 home\n192.0.2.10 server-1\n' > /etc/node-setup/addresses
  if [ "$1" != static ]; then
    rmdir /etc/cloud/* /etc/cloud 2> /dev/null
    printf 'Include /etc/ssh/sshd_config.d/*.conf\nKbdInteractiveAuthentication no\nUsePAM yes\nX11Forwarding yes\n' > /etc/ssh/sshd_config
    if [ "$1" = plain ]; then cp "$HERE/netplan/dhcp.yaml" /etc/netplan/50-cloud-init.yaml; else
      cp "$HERE/ifupdown/static" /etc/network/interfaces
      cp "$HERE/ifupdown/cloud-init" /etc/network/interfaces.d/50-cloud-init
    fi
  else # no Include, passwords allowed in two files, a second port, cloud-init, nftables already on
    printf 'Port 22\nPort 2022\nPasswordAuthentication yes\nPermitRootLogin yes\n' > /etc/ssh/sshd_config
    printf 'PasswordAuthentication yes\n' > /etc/ssh/sshd_config.d/50-cloud-init.conf
    cp "$HERE/netplan/static.yaml" /etc/netplan/50-cloud-init.yaml
    mkdir -p /etc/cloud/cloud.cfg.d /etc/systemd/system/sysinit.target.wants
    ln -s /usr/lib/systemd/system/nftables.service /etc/systemd/system/sysinit.target.wants/
  fi
  find /etc/netplan -name '*.yaml' -exec chmod 600 {} +
}

tree() { # every file and link with its rights and contents. Not what a run leaves behind: empty folders, its two units, the names of the cards
  find /etc /boot \( -type f -o -type l \) ! -name 'node-setup-undo.*' ! -name 70-local-names.rules ! -path '/etc/node-setup/*' -printf '%p %m %u %l\n' 2> /dev/null | sort
  find /etc /boot -type f ! -name 'node-setup-undo.*' ! -name 70-local-names.rules ! -path '/etc/node-setup/*' -exec sha256sum {} + 2> /dev/null | sort -k 2
}

run_once() { # <items>: saves, arms and writes, as the item "Restart now" does it
  ITEMS=$1 RUN=$STATE/$(date +%s%N)
  try arm >> "$LOG" 2>&1
  [ "$RC" = 0 ] || return 1
  try write_all >> "$LOG" 2>&1
  return "$RC"
}
