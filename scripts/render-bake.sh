#!/usr/bin/env bash
# Render the docker buildx bake definition for a CI run.
#
#   VARIANTS='["go","full"]' PUBLISH='["go"]' EVENT_NAME=push \
#     scripts/render-bake.sh > build/docker-bake.json
#
# Each target is a variant stage of build/Dockerfile, so bake builds shared
# stages once. Every target reads and writes the same GHA cache scope, so a
# variant can reuse layers cached by any other variant across runs.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

require jq

variants="${VARIANTS:?VARIANTS is required}"
publish="${PUBLISH:-[]}"
event="${EVENT_NAME:-push}"

platforms="linux/amd64,linux/arm64"
if [ "$event" = "pull_request" ]; then
	platforms="linux/amd64"
fi

ref="$(image_ref)"
shared_scope="${CACHE_SCOPE:-$(matrix_field image)}"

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
	--arg scope "$shared_scope" '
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
          + (if ($publish | index($v)) then {
              tags: ["\($ref):\($v)", "\($ref):\($v)-v\($versions[$v])"],
              output: ["type=registry"],
            } else {
              output: ["type=cacheonly"],
            } end))
        })
    ),
    group: { default: { targets: $variants } },
  }'
