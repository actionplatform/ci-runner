#!/bin/bash
set -euo pipefail

cd "$1"
default="${DEFAULT_BRANCH:-master}"
base="$(git rev-parse "${BASE:-origin/$default}")"
scope="$SCOPE"
full=true
release=false
selected=()

emit() {
  printf 'base=%s\nscope=%s\n' "$base" "$scope"
  printf 'selected=%s\n' "$(printf '%s\n' "${selected[@]}" | jq -Rnc '[inputs]')"
  printf 'matrix=%s\n' "$(printf '%s\n' "${selected[@]}" | jq -Rnc '[inputs | select(. != "api")]')"
}

tested() {
  local passed
  passed="$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/checks.yml/runs?status=success&per_page=100" --jq '.workflow_runs[].display_title')"

  grep -qxF "checks $base full" <<< "$passed"
}

touches() {
  [ "$full" = true ] || { [ "$release" = false ] && grep -qxE "$1" <<< "$changed"; }
}

steps() {
  printf '(ci|jenkins)/steps/(common|setup|%s)\\.sh' "$1"
}

if [ "$CHECKS" = tests ]; then
  selected=(web encoding api)
  emit
  exit
fi

if [ -n "${PULL:-}" ]; then
  branches="$(git for-each-ref --points-at "$COMMIT" --format='%(refname:lstrip=3)' refs/remotes/origin | grep -vxE "HEAD|$default" || true)"

  if [ -z "$branches" ]; then
    echo "superseded: no branch ends at this commit" >&2
    exit 1
  fi

  changed="$(git diff --name-only "$base...$COMMIT")"

  if ! grep -q '^release/' <<< "$branches"; then
    full=false
  elif tested; then
    full=false
    release=true
  fi

  selected+=(conventional-commit gitflow)
fi

selected+=(trivy)

if [ "$full" = true ]; then
  scope=full
else
  scope=affected
fi

if [ "$full" = true ] || grep -qxE 'apps/api/poetry\.lock|\.github/scripts/plugin_lock\.py' <<< "$changed"; then
  selected+=(plugin-lock)
fi

if [ "$release" = false ]; then
  selected+=(setup code-quality)
fi

if touches "action_platform/.*|tests/.*|pyproject\.toml|poetry\.lock|\.github/scripts/.*|(ci|jenkins)/.*\.py|$(steps 'lib|types|smoke')"; then
  selected+=(types smoke encoding)
fi

if touches "deploy/.*|apps/api/.*|$(steps deploy)"; then
  selected+=(deploy)
fi

if touches "apps/web/.*|$(steps web)"; then
  selected+=(web)
fi

if touches "apps/api/.*|action_platform/.*|pyproject\.toml|poetry\.lock|\.importlinter|(ci|jenkins)/select_tests\.py|$(steps 'api|api_types')"; then
  selected+=(api-types api)
fi

emit
