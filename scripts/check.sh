#!/bin/bash
set -euo pipefail

cd "$1"
log="$RUNNER_TEMP/check.log"
export JENKINS_HOME="$RUNNER_TEMP/jenkins" BASE_REF="${BASE:-origin/master}" WORKERS=4
mkdir -p "$JENKINS_HOME"

python_checks() {
  pipx install uv && jenkins/steps/setup.sh
}

run() {
  case "$CHECK" in
    web) jenkins/steps/web.sh "$SCOPE" ;;
    encoding) python_checks && jenkins/steps/lib.sh "$SCOPE" ;;
    api) python_checks && jenkins/steps/api.sh "$SCOPE" ;;
    *) return 1 ;;
  esac
}

result=passed

if ! run > "$log" 2>&1; then
  result=failed
fi

grep -oE '[0-9]+ (passed|failed|errors?)\b' "$log" || true
echo "$CHECK $result in $SECONDS s" | tee -a "$GITHUB_STEP_SUMMARY"
rm -f "$log"

if [ "$result" = failed ]; then
  exit 1
fi
