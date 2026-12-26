#!/bin/bash
set -euo pipefail

cd "$1"
log="$RUNNER_TEMP/check.log"
export CI_HOME="$RUNNER_TEMP/ci" BASE_REF="${BASE:-origin/master}"
export JENKINS_HOME="$CI_HOME"
mkdir -p "$CI_HOME"
steps=ci/steps

if [ ! -d "$steps" ]; then
  steps=jenkins/steps
fi

python_checks() {
  pipx install uv && "$steps"/setup.sh
}

branch_names() {
  local target="${DEFAULT_BRANCH:-master}" result=0

  for branch in $(git for-each-ref --points-at "$COMMIT" --format='%(refname:lstrip=3)' refs/remotes/origin); do
    case "$branch" in
      HEAD | "$target") continue ;;
    esac

    HEAD_REF="$branch" BASE="$target" "$steps"/rules.sh gitflow || result=1
  done

  return "$result"
}

run() {
  case "$CHECK" in
    conventional-commit) "$steps"/rules.sh conventional-commit ;;
    gitflow) branch_names ;;
    trivy) "$steps"/trivy.sh ;;
    plugin-lock) python3 .github/scripts/plugin_lock.py ;;
    setup) python_checks ;;
    code-quality) python_checks && "$steps"/lint.sh ;;
    types) python_checks && "$steps"/types.sh ;;
    smoke) pipx install uv && "$steps"/smoke.sh ;;
    deploy) python_checks && "$steps"/deploy.sh ;;
    api-types) python_checks && "$steps"/api_types.sh ;;
    web) "$steps"/web.sh "$SCOPE" ;;
    encoding) python_checks && "$steps"/lib.sh "$SCOPE" ;;
    api) python_checks && "$steps"/api.sh "$SCOPE" ;;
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
