#!/usr/bin/env bash
# Builds the release assets into ./dist, inside the container image named in
# .github/workflows/release.yml (Ubuntu 22.04, glibc 2.35). It installs packages,
# so it refuses to run outside a container.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f /.dockerenv ] || [ -f /run/.containerenv ] || { echo "error: run this in the release container" >&2; exit 1; }

# packages as they were on this date, so that a later rebuild gets the same ones
SNAPSHOT=20261229T000000Z
MACHIN_VERSION=0.146.0
MACHIN_SHA256=c8d769866ded7289471dce5dfd3eda72efb0d9360c0f4460d8c8e4989eace899

export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q --no-install-recommends ca-certificates
for suite in jammy jammy-updates jammy-security; do
  echo "deb https://snapshot.ubuntu.com/ubuntu/$SNAPSHOT $suite main universe"
done > /etc/apt/sources.list
apt-get update -q
apt-get install -y -q --no-install-recommends curl gcc libc6-dev libsqlite3-dev libssl-dev libgtk-3-dev pkg-config

tools="$(mktemp -d)"
curl -fsSL --retry 3 -o "$tools/machin" "https://github.com/javimosch/machin/releases/download/v$MACHIN_VERSION/machin-v$MACHIN_VERSION-linux-amd64"
echo "$MACHIN_SHA256  $tools/machin" | sha256sum -c -
chmod +x "$tools/machin"

MACHIN="$tools/machin" ./build.sh
test -x sealed-dialog
rm -rf dist && mkdir dist
for f in sealed sealed-dialog; do
  # the build id is computed over symbols that name random temporary files
  strip -R .note.gnu.build-id -o "dist/$f" "$f"
  need="$(objdump -T "dist/$f" | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1)"
  echo "$f needs $need"
  [ "$(printf '%s\nGLIBC_2.35\n' "$need" | sort -V | tail -1)" = GLIBC_2.35 ] || { echo "error: $f needs more than glibc 2.35" >&2; exit 1; }
done
(cd dist && sha256sum sealed sealed-dialog > SHA256SUMS && cat SHA256SUMS)
