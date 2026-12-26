#!/bin/bash
set -euo pipefail

dockerfile="$1/deploy/Dockerfile.api"
target="$2"
pin="$1/deploy/images-base.version"
remote='"ap-build @ git+https://github.com/actionplatform/images-base@'

if [ -f "$pin" ]; then
  ref="$(cat "$pin")"
else
  ref="$(sed -nE 's#.*images-base@(v[0-9.]+)".*#\1#p' "$dockerfile")"
  sed -i -E \
    -e "s#${remote}v[0-9.]+\"#/images-base#" \
    -e 's#^RUN pip install --no-cache-dir "poetry>=1.8" poetry-plugin-export "uv>=0.8"#RUN --mount=type=bind,from=images-base,target=/images-base,rw pip install --no-cache-dir "poetry>=1.8" poetry-plugin-export "uv>=0.8"#' \
    "$dockerfile"
fi

if ! [[ "$ref" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || ! grep -q 'from=images-base' "$dockerfile"; then
  echo "could not tell which images-base the build needs" >&2
  exit 1
fi

REPOSITORY=images-base REF="$ref" "$(dirname "$0")/source.sh" "$target"
rm -rf "$target/.git"
echo "images-base $ref"
