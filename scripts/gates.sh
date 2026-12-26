#!/bin/bash
set -euo pipefail

gates="$1"
base="${DEFAULT_BRANCH:-master}"

AP_BASE="origin/$base" "$gates/conventional-commit.sh"

git for-each-ref --points-at "$COMMIT" --format='%(refname:lstrip=3)' refs/remotes/origin | while read -r branch; do
  case "$branch" in
    HEAD | "$base") continue ;;
  esac

  AP_HEAD="$branch" AP_BASE="$base" AP_DEFAULT_BRANCH="$base" AP_HAS_DEVELOP=false "$gates/gitflow-pr.sh"
done
