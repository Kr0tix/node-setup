#!/bin/sh
# Used by tests/vm.sh: a network card that says its buffers could be larger, and then refuses every change
case $1 in
  -g) printf 'Pre-set maximums:\nRX: 4096\nTX: 4096\nCurrent hardware settings:\nRX: 256\nTX: 256\n' ;;
  -k) ;;
  *) echo "not supported" >&2; exit 1 ;;
esac
