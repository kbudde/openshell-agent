#!/usr/bin/env bash
# Shared helpers for the repository scripts. Source, do not execute.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT
VARIANTS_FILE="${VARIANTS_FILE:-$ROOT/variants.yaml}"

die() {
	echo "error: $*" >&2
	exit 1
}

require() {
	for cmd in "$@"; do
		command -v "$cmd" >/dev/null 2>&1 || die "missing required command: $cmd"
	done
}

# variant_names prints the variants in declaration order (parents first).
variant_names() {
	require yq
	yq -r '.variants | keys | .[]' "$VARIANTS_FILE"
}

variant_field() {
	local variant="$1" field="$2"
	yq -r ".variants.${variant}.${field} // \"\"" "$VARIANTS_FILE"
}

matrix_field() {
	local field="$1"
	yq -r ".${field} // \"\"" "$VARIANTS_FILE"
}

# variant_layers prints the resolved layer chain (parent layers first).
variant_layers() {
	local variant="$1"
	local parent
	parent="$(variant_field "$variant" extends)"
	if [ -n "$parent" ]; then
		variant_layers "$parent"
	fi
	yq -r ".variants.${variant}.layers // [] | .[]" "$VARIANTS_FILE"
}

# image_ref prints the full image reference without a tag.
image_ref() {
	local registry namespace image
	registry="$(matrix_field registry)"
	namespace="$(matrix_field namespace)"
	image="$(matrix_field image)"
	printf '%s/%s/%s' "$registry" "$namespace" "$image"
}

# variant_image prints <image>:<variant> for the configured registry.
variant_image() {
	printf '%s:%s' "$(image_ref)" "$1"
}
