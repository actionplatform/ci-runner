#!/bin/bash
set -euo pipefail

cd "$1"
target="$2"
version="${VERSION#*/v}"
pinned="$RUNNER_TEMP/pinned"

newest() {
  git tag --list "$1/v*" | sed -nE "s#^$1/v([0-9]+\.[0-9]+\.[0-9]+)\$#\1#p" | sort -V | tail -n 1
}

if [ "${VERSION%%/*}" = api ]; then
  api="$version"
  web="$(newest web)"
else
  api="$(newest api)"
  web="$version"
fi

test -n "$api" && test -n "$web"
AP_IMAGE_PREFIX=actionplatformio/action-platform sh deploy/release-assets.sh "$api" "$web" "$target"

git worktree add --detach "$pinned" "api/v$api"
python3 -m venv "$pinned/.venv"
"$pinned/.venv/bin/pip" install "$pinned" "$pinned/apps/api[plugins]"

for key in AP_IMAGE_API AP_IMAGE_WORKER; do
  PATH="$pinned/.venv/bin:$PATH" python3 deploy/compose_commands.py "$key" --local "$target/docker-compose.yml" "$target/docker-compose.dokploy.yml"
done
