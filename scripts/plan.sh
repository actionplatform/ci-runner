#!/bin/bash
set -euo pipefail

if ! [[ "$VERSION" =~ ^(api|web)/v[0-9]+\.[0-9]+\.[0-9]+(-rc\.[0-9]+)?$ ]]; then
  echo "version must be api/vX.Y.Z or web/vX.Y.Z" >&2
  exit 1
fi

case "${VERSION%%/*}" in
  api)
    matrix='[
      {"image":"api","target":"api","plugins":"all","suffix":""},
      {"image":"worker","target":"worker","plugins":"all","suffix":""},
      {"image":"api","target":"api","plugins":"none","suffix":"-core"},
      {"image":"worker","target":"worker","plugins":"none","suffix":"-core"}
    ]'
    ;;
  web)
    matrix='[{"image":"web","target":"","plugins":"","suffix":""}]'
    ;;
esac

printf 'matrix=%s\n' "$(jq -c . <<< "$matrix")"
