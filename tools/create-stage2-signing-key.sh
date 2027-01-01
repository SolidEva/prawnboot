#!/usr/bin/env bash
# m1n1-create-key.sh — create the m1n1 stage2 signing key.
#
# generates an ed25519 openSSL key for m1n1-stage2-signing.nix, in a
# root-only directory. refuses to overwrite an existing key
#
# Usage: sudo ./m1n1-create-key.sh [dir]   (default /var/lib/m1n1secureboot)
set -euo pipefail

dir=${1:-/var/lib/m1n1secureboot}
key=$dir/stage2-signing.key

if [[ $EUID != 0 ]]; then
  echo "error: run as root (the key directory must be root-only)" >&2
  exit 1
fi
command -v openssl >/dev/null || { echo "error: openssl not found in PATH" >&2; exit 1; }
if [[ -e $key ]]; then
  echo "error: $key already exists, refusing to overwrite" >&2
  exit 1
fi

install -d -m 700 -o root -g root "$dir"
umask 077
openssl genpkey -algorithm ed25519 -out "$key"
openssl pkey -in "$key" -pubout -out "$dir/stage2-signing.pub"
chmod 600 "$key" "$dir/stage2-signing.pub"

echo "created $key and $dir/stage2-signing.pub"

