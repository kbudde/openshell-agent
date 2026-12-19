#!/usr/bin/env bash
# Resolve the variants to build and publish for a workflow event.
#
#   EVENT_NAME=push BEFORE=<sha> REF_TYPE=branch scripts/plan-builds.sh
#
# Writes variants=<json> and publish=<json> to GITHUB_OUTPUT when set,
# otherwise prints them. A variant is published when its release tag
# <variant>-v<version> is part of the pushed range (or it was pushed as a tag).
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

require jq

all=()
mapfile -t all < <(variant_names)

before_usable=0
if [ -n "${BEFORE:-}" ] && ! grep -qE '^0+$' <<<"$BEFORE" && git cat-file -e "${BEFORE}^{commit}" 2>/dev/null; then
	before_usable=1
fi

if [ "${REF_TYPE:-}" = "tag" ]; then
	affected="${REF_NAME%%-v*}"
elif [ "${EVENT_NAME:-}" = "pull_request" ]; then
	affected="$(scripts/discover-images.sh --changed "origin/${BASE_REF:?BASE_REF is required for pull requests}")"
elif [ "${EVENT_NAME:-}" = "push" ] && [ "$before_usable" -eq 1 ]; then
	affected="$(scripts/discover-images.sh --changed "$BEFORE")"
else
	affected="$(printf '%s\n' "${all[@]}")"
fi

selected=()
for variant in "${all[@]}"; do
	if grep -qxF "$variant" <<<"$affected"; then
		selected+=("$variant")
	fi
done

publish=()
if [ "${REF_TYPE:-}" = "tag" ]; then
	publish=("${selected[@]}")
elif [ "${EVENT_NAME:-}" = "push" ] && [ "$before_usable" -eq 1 ]; then
	for variant in "${selected[@]}"; do
		version="$("$ROOT/scripts/version.sh" "$variant")"
		tag="${variant}-v${version}"
		if git rev-parse -q --verify "refs/tags/${tag}" >/dev/null; then
			commit="$(git rev-list -n1 "$tag")"
			if git merge-base --is-ancestor "$commit" HEAD && ! git merge-base --is-ancestor "$commit" "$BEFORE"; then
				publish+=("$variant")
			fi
		fi
	done
fi

to_json() {
	if [ "$#" -eq 0 ]; then
		echo "[]"
	else
		printf '%s\n' "$@" | jq -Rsc 'split("\n") | map(select(. != ""))'
	fi
}

variants_json="$(to_json "${selected[@]}")"
publish_json="$(to_json "${publish[@]}")"
if [ -n "${GITHUB_OUTPUT:-}" ]; then
	{
		echo "variants=${variants_json}"
		echo "publish=${publish_json}"
	} >>"$GITHUB_OUTPUT"
fi
echo "Variants: ${variants_json}"
echo "Publish: ${publish_json}"
