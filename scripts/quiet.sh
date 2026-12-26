#!/bin/bash
set -euo pipefail

name="$1"
shift
log="$(mktemp)"
result=passed

if ! "$@" > "$log" 2>&1; then
  result=failed
fi

rm -f "$log"
echo "$name $result in $SECONDS s" | tee -a "$GITHUB_STEP_SUMMARY"
test "$result" = passed
