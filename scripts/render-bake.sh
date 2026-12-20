#!/usr/bin/env bash
# Render the docker buildx bake definition for a CI run.
#
#   VARIANTS='["go","full"]' PUBLISH='["go"]' EVENT_NAME=push \
#     scripts/render-bake.sh > build/docker-bake.json
#
# Each target is a variant stage of build/Dockerfile, so bake builds shared
# stages once. PLATFORM limits a run to one platform (the native per-platform
# CI jobs) and makes publish targets push by digest; a later merge job combines
# those manifests. Cache scopes are per platform because cached layers are
# platform-specific.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

require jq

variants="${VARIANTS:?VARIANTS is required}"
publish="${PUBLISH:-[]}"
event="${EVENT_NAME:-push}"
platform="${PLATFORM:-}"

platforms="linux/amd64,linux/arm64"
if [ -n "$platform" ]; then
	platforms="$platform"
elif [ "$event" = "pull_request" ]; then
	platforms="linux/amd64"
fi

ref="$(image_ref)"
scope="${CACHE_SCOPE:-$(matrix_field image)}"
if [ -n "$platform" ]; then
	scope+="-${platform##*/}"
fi

versions="{}"
for variant in $(jq -r '.[]' <<<"$variants"); do
	version="$("$ROOT/scripts/version.sh" "$variant")"
	versions="$(jq -c --arg v "$variant" --arg ver "$version" '. + {($v): $ver}' <<<"$versions")"
done

jq -n \
	--argjson variants "$variants" \
	--argjson publish "$publish" \
	--argjson versions "$versions" \
	--arg ref "$ref" \
	--arg platforms "$platforms" \
	--arg scope "$scope" \
	--arg platform "$platform" '
  {
    target: (
      reduce $variants[] as $v ({};
        . + {
          ($v): ({
            context: ".",
            dockerfile: "build/Dockerfile",
            target: $v,
            platforms: ($platforms | split(",")),
            "cache-from": ["type=gha,scope=\($scope)"],
            "cache-to": ["type=gha,mode=max,scope=\($scope)"],
          }
          + (if ($publish | index($v)) then
              if $platform != "" then {
                # Per-platform jobs push by digest; the merge job assembles
                # the multi-arch manifest from both digests.
                output: ["type=image,name=\($ref),push-by-digest=true,name-canonical=true,push=true"],
              } else {
                tags: ["\($ref):\($v)", "\($ref):\($v)-v\($versions[$v])"],
                output: ["type=registry"],
              } end
            else {
              output: ["type=cacheonly"],
            } end))
        })
    ),
    group: { default: { targets: $variants } },
  }'
