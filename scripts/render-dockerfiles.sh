#!/usr/bin/env bash
# Render the Dockerfile of every variant from variants.yaml and the layer
# fragments under layers/. Generated files land in build/ (gitignored).
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

OUT="${OUT:-$ROOT/build}"
SOURCE_URL="${SOURCE_URL:-https://github.com/kbudde/openshell-images}"

render_variant() {
	local variant="$1"
	local parent base_arg layer
	parent="$(variant_field "$variant" extends)"
	if [ -n "$parent" ]; then
		base_arg="openshell-agent:${parent}"
	else
		base_arg="$(matrix_field base_image)"
	fi
	mkdir -p "${OUT:?}/${variant}"
	{
		echo "# Generated from variants.yaml by scripts/render-dockerfiles.sh - do not edit."
		echo "ARG BASE_IMAGE=${base_arg}"
		# shellcheck disable=SC2016
		echo 'FROM ${BASE_IMAGE}'
		for layer in $(variant_layers "$variant"); do
			[ -f "$ROOT/layers/$layer/Dockerfile" ] || die "layer '$layer' has no Dockerfile"
			echo
			echo "# ---- layer: $layer ----"
			cat "$ROOT/layers/$layer/Dockerfile"
		done
		cat <<EOF

# ---- metadata ----
ARG VERSION=dev
ARG REVISION=unknown
ARG SOURCE_URL=${SOURCE_URL}
LABEL org.opencontainers.image.title="openshell-agent" \\
      org.opencontainers.image.description="OpenCode agent runtime for OpenShell sandboxes" \\
      org.opencontainers.image.source="\${SOURCE_URL}" \\
      org.opencontainers.image.revision="\${REVISION}" \\
      org.opencontainers.image.version="\${VERSION}" \\
      org.opencontainers.image.licenses="Apache-2.0" \\
      io.openshell.variant="${variant}"
EOF
	} >"${OUT}/${variant}/Dockerfile"
	echo "rendered ${OUT}/${variant}/Dockerfile"
}

main() {
	require yq
	local variants=("$@")
	if [ "${#variants[@]}" -eq 0 ]; then
		mapfile -t variants < <(variant_names)
	fi
	local variant
	for variant in "${variants[@]}"; do
		render_variant "$variant"
	done
}

main "$@"
