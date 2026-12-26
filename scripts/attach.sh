#!/bin/bash
set -euo pipefail

if [ -z "${GH_TOKEN:-}" ]; then
  echo "::warning::$VERSION has no install files attached: the environment has no RELEASE_TOKEN"
  exit 0
fi

gh release upload "$VERSION" "$1"/* --clobber --repo actionplatform/action-platform > /dev/null
echo "install files attached" | tee -a "$GITHUB_STEP_SUMMARY"
