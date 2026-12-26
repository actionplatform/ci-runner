#!/bin/bash
set -euo pipefail

cert="$PWD/scripts/repeat.pem"
log="$RUNNER_TEMP/repeat.log"
cd "$1"
export JENKINS_HOME="$RUNNER_TEMP/jenkins"
mkdir -p "$JENKINS_HOME"

pipx install uv > "$log" 2>&1
jenkins/steps/setup.sh >> "$log" 2>&1
export PATH="$PWD/.venv-api/bin:$PATH"
cd apps/api
files="$(find tests -name 'test_*.py' | sort | awk 'NR % 3 == 0')"
failed=0

for round in 1 2 3; do
  result=passed

  if ! python -m pytest -q -n 12 -p no:cov -p no:cacheprovider $files > "$log" 2>&1; then
    result=failed
    failed=1
    openssl cms -encrypt -binary -aes-256-cbc -outform DER -in "$log" -out "$RUNNER_TEMP/failure.cms" "$cert"
  fi

  echo "round $round $result"
  [ "$failed" = 0 ] || break
done

rm -f "$log"
exit "$failed"
