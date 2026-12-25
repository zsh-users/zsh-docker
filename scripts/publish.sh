#!/bin/bash
# Tag multi-architecture images from the digests pushed by the build jobs:
#   VERSIONS=<versions.json content> publish.sh <digests dir> <image>...
# Versions missing an architecture are skipped, and make the script fail.
set -euo pipefail

digests=$1
shift
status=0

while read -r version tags; do
  if [[ ! -s $digests/$version-amd64 || ! -s $digests/$version-arm64 ]]; then
    echo "::error::$version not published: build failed"
    status=1
    continue
  fi
  for image in "$@"; do
    args=()
    for tag in $tags; do args+=(--tag "$image:$tag"); done
    for arch in amd64 arm64; do args+=("$image@$(<"$digests/$version-$arch")"); done
    docker buildx imagetools create "${args[@]}" || status=1
  done
done < <(jq -r '.[] | "\(.version) \(.tags)"' <<< "$VERSIONS")

exit $status
