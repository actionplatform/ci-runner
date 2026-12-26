#!/bin/bash
set -euo pipefail

target="$1"
origin="git@github.com:actionplatform/${REPOSITORY:-action-platform}.git"
branch="origin/${DEFAULT_BRANCH:-master}"
keys="$(mktemp -d)"
trap 'rm -rf "$keys"' EXIT

(umask 077 && printf '%s\n' "$DEPLOY_KEY" > "$keys/key")
unset DEPLOY_KEY
echo 'github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl' > "$keys/known_hosts"
export GIT_SSH_COMMAND="ssh -i $keys/key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$keys/known_hosts"

release() {
  local depth=(--depth 1)

  if [ "${HISTORY:-}" = full ]; then
    depth=()
  fi

  git clone --quiet "${depth[@]}" --branch "$REF" "$origin" "$target"
}

commit() {
  local base="${BASE:-$branch}"

  [[ "$COMMIT" =~ ^[0-9a-f]{40}$ ]] || return 1
  [[ "$base" = "$branch" || "$base" =~ ^[0-9a-f]{40}$ ]] || return 1

  git clone --quiet --no-checkout "$origin" "$target" || return 1
  [ -n "$(git -C "$target" branch --remotes --contains "$COMMIT")" ] || return 1
  git -C "$target" merge-base --is-ancestor "$base" "$branch" || return 1

  if [ "${SCOPE:-full}" = affected ] && git -C "$target" merge-base --is-ancestor "$COMMIT" "$base"; then
    echo "a commit its base already holds needs the full scope" >&3
    return 1
  fi

  git -C "$target" checkout --quiet --detach "$COMMIT" || return 1
  git -C "$target" -c user.name=ci -c user.email=ci@actionplatform.io merge --quiet --no-edit "$base"
}

if [ -n "${COMMIT:-}" ]; then
  read_source=commit
else
  read_source=release
fi

if ! "$read_source" 3>&2 > "$keys/git.log" 2>&1; then
  echo "could not read the source" >&2
  exit 1
fi

echo "source ready"
