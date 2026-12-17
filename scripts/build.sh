#!/usr/bin/env bash
# Build the variant images locally (default) or push them to the registry.
#
#   scripts/build.sh                 # build every variant, load locally
#   scripts/build.sh base generic    # build selected variants
#   scripts/build.sh --push full     # build and push multi-arch
#   scripts/build.sh --flat rust     # build one variant from the root base image
#   scripts/build.sh --dry-run --platform linux/arm64 generic  # print the command
#   APT_MIRROR=security.ubuntu.com scripts/build.sh base
#
# Variants build in declaration order so each child can use its parent image.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

platform="${PLATFORM:-}"
push=0
no_cache=0
flat=0
dry_run=0
variants=()
version_override=""

usage() {
	sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
}

while [ "$#" -gt 0 ]; do
	case "$1" in
	--push) push=1 ;;
	--no-cache) no_cache=1 ;;
	--flat) flat=1 ;;
	--dry-run) dry_run=1 ;;
	--platform)
		platform="${2:?--platform needs a value}"; shift
		;;
	--version)
		version_override="${2:?--version needs a value}"; shift
		;;
	-h | --help)
		usage; exit 0
		;;
	-*) die "unknown option: $1" ;;
	*) variants+=("$1") ;;
	esac
	shift
done

require docker
if [ "${#variants[@]}" -eq 0 ]; then
	mapfile -t variants < <(variant_names)
fi

"$ROOT/scripts/render-dockerfiles.sh" "${variants[@]}"

revision="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo unknown)"
source_url="${SOURCE_URL:-https://github.com/kbudde/openshell-images}"

# Optional build args forwarded when set in the environment.
forward_args=(OPENCODE_VERSION SERENA_VERSION MISE_VERSION GO_VERSION RUST_VERSION UV_VERSION NODE_VERSION APT_MIRROR GOSUMDB)

for variant in "${variants[@]}"; do
	version="${version_override:-$("$ROOT/scripts/version.sh" "$variant")}"
	parent="$(variant_field "$variant" extends)"
	if [ -n "$parent" ] && [ "$flat" -eq 0 ]; then
		base_arg="openshell-agent:${parent}"
	else
		base_arg="$(matrix_field base_image)"
	fi
	ref="$(variant_image "$variant")"
	ref_versioned="${ref}-v${version}"

	cmd=(docker buildx build
		--file "$ROOT/build/$variant/Dockerfile"
		--tag "openshell-agent:${variant}"
		--build-arg "BASE_IMAGE=${base_arg}"
		--build-arg "VERSION=${version}"
		--build-arg "REVISION=${revision}"
		--build-arg "SOURCE_URL=${source_url}")
	for arg in "${forward_args[@]}"; do
		if [ -n "${!arg:-}" ]; then
			cmd+=(--build-arg "${arg}=${!arg}")
		fi
	done
	if [ -n "$platform" ]; then cmd+=(--platform "$platform"); fi
	if [ "$push" -eq 1 ]; then
		cmd+=(--tag "$ref" --tag "$ref_versioned" --push)
	else
		cmd+=(--load)
	fi
	if [ "$no_cache" -eq 1 ]; then cmd+=(--no-cache); fi
	cmd+=("$ROOT")

	echo "==> building ${variant} (${version}) from ${base_arg}"
	if [ "$dry_run" -eq 1 ]; then
		printf '%q ' "${cmd[@]}"
		printf '\n'
	else
		"${cmd[@]}"
	fi
done
