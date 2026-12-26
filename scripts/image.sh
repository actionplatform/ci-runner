#!/bin/bash
set -euo pipefail

source="$1"
component="${VERSION%%/*}"
version="${VERSION#*/v}"
repository="docker.io/actionplatformio/action-platform-$IMAGE"
tag="$version$SUFFIX"
log="$RUNNER_TEMP/build.log"

if [ "$DRY_RUN" != true ] && docker buildx imagetools inspect "$repository:$tag" > /dev/null 2>&1; then
  echo "$repository:$tag is already published" | tee -a "$GITHUB_STEP_SUMMARY"
  exit 0
fi

args=(
  --file "$source/deploy/Dockerfile.$component"
  --platform linux/amd64
  --progress plain
  --provenance=false
  --label "org.opencontainers.image.title=action-platform-$IMAGE"
  --label "org.opencontainers.image.description=Action Platform $IMAGE"
  --label "org.opencontainers.image.vendor=Action Platform"
  --label "org.opencontainers.image.version=$version"
)

if [ -n "$TARGET" ]; then
  args+=(--target "$TARGET")
fi

if [ "$TARGET" = worker ]; then
  args+=(--build-context "images-base=$RUNNER_TEMP/images-base")
fi

if [ "$PLUGINS" = none ]; then
  args+=(--build-arg "PLUGINS=none")
fi

if [ "$DRY_RUN" = true ]; then
  args+=(--output type=cacheonly)
else
  args+=(--push --tag "$repository:$tag")

  if [[ "$tag" != *-* ]]; then
    args+=(--tag "$repository:latest")
  fi
fi

docker buildx create --name ci --use > /dev/null 2>&1
started=$SECONDS
result=passed

if ! docker buildx build "${args[@]}" "$source" > "$log" 2>&1; then
  result=failed
fi

echo "$IMAGE:$tag dry_run=$DRY_RUN $result in $((SECONDS - started)) s" | tee -a "$GITHUB_STEP_SUMMARY"
rm -f "$log"

if [ "$result" = failed ]; then
  exit 1
fi
