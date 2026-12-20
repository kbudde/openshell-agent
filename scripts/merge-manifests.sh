#!/usr/bin/env bash
# Merge the per-platform image digests into the release manifests.
#
#   PUBLISH='["go","full"]' scripts/merge-manifests.sh \
#     build/metadata-amd64.json build/metadata-arm64.json
#
# The metadata files come from "docker buildx bake --metadata-file" in the
# per-platform build jobs. DRY_RUN=1 prints the commands instead of pushing.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

require jq

[ "$#" -ge 2 ] || die "usage: merge-manifests.sh <metadata-amd64> <metadata-arm64>"
amd64="$1"
arm64="$2"
publish="${PUBLISH:?PUBLISH is required}"
ref="$(image_ref)"
dry_run="${DRY_RUN:-0}"

for variant in $(jq -r '.[]' <<<"$publish"); do
	digest_amd64="$(jq -r --arg v "$variant" '.[$v]["containerimage.digest"] // empty' "$amd64")"
	digest_arm64="$(jq -r --arg v "$variant" '.[$v]["containerimage.digest"] // empty' "$arm64")"
	[ -n "$digest_amd64" ] || die "no amd64 digest for ${variant} in ${amd64}"
	[ -n "$digest_arm64" ] || die "no arm64 digest for ${variant} in ${arm64}"
	version="$("$ROOT/scripts/version.sh" "$variant")"
	cmd=(docker buildx imagetools create
		--tag "${ref}:${variant}"
		--tag "${ref}:${variant}-v${version}"
		"${ref}@${digest_amd64}"
		"${ref}@${digest_arm64}")
	echo "==> ${variant}: ${digest_amd64} + ${digest_arm64} -> ${variant}, ${variant}-v${version}"
	if [ "$dry_run" -eq 1 ]; then
		printf '%q ' "${cmd[@]}"
		printf '\n'
	else
		"${cmd[@]}"
	fi
done
