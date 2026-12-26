#!/bin/bash
set -euo pipefail

target="$1"
keys="$(mktemp -d)"
trap 'rm -rf "$keys"' EXIT
umask 077

printf '%s\n' "$DEPLOY_KEY" > "$keys/key"
unset DEPLOY_KEY
echo 'github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl' > "$keys/known_hosts"
export GIT_SSH_COMMAND="ssh -i $keys/key -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$keys/known_hosts"

umask 022

if ! git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$REF" \
  git@github.com:actionplatform/action-platform.git "$target" > "$keys/clone.log" 2>&1; then
  echo "could not read the source at the requested ref" >&2
  exit 1
fi

echo "source ready"
