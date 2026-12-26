#!/bin/bash
set -euo pipefail

name="$1"
url="$2"
checksum="$3"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl -fsSL --retry 3 -o "$work/archive.tar.gz" "$url"
echo "$checksum  $work/archive.tar.gz" | sha256sum --check --quiet
tar -xzf "$work/archive.tar.gz" -C "$work"

mkdir -p "$RUNNER_TEMP/bin"
find "$work" -type f -name "$name" -exec install -m 0755 {} "$RUNNER_TEMP/bin/$name" \;
test -x "$RUNNER_TEMP/bin/$name"
echo "$RUNNER_TEMP/bin" >> "$GITHUB_PATH"
echo "$name ready"
