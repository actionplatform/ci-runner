#!/bin/bash
set -euo pipefail

source="$1"
repository="ghcr.io/actionplatform/synapse-web"
tag="${VERSION#v}"

args=(--platform linux/amd64 --progress plain --provenance=false)

if [ "$DRY_RUN" = true ]; then
  args+=(--output type=cacheonly)
else
  if ! [[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]]; then
    echo "a published image needs a release tag" >&2
    exit 1
  fi

  args+=(--push --tag "$repository:$tag")

  if [[ "$tag" != *-* ]]; then
    args+=(--tag "$repository:latest")
  fi
fi

docker buildx create --name ci --use > /dev/null 2>&1
"$(dirname "$0")/quiet.sh" "synapse-web image" docker buildx build "${args[@]}" "$source"
