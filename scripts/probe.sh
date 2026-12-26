#!/bin/bash
set -euo pipefail

repository="ghcr.io/actionplatform/synapse-web"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo probe > "$work/probe"
printf 'FROM scratch\nCOPY probe /probe\n' > "$work/Dockerfile"
"$(dirname "$0")/quiet.sh" "probe push" docker build --quiet --tag "$repository:probe" "$work"
"$(dirname "$0")/quiet.sh" "probe publish" docker push "$repository:probe"
