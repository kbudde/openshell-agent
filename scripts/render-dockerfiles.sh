#!/usr/bin/env bash
# Render the multi-stage Dockerfile of all variants from variants.yaml.
#
# Every variant is a stage named after it, based on its parent stage, so
# buildx builds each shared layer once per invocation. Select a variant with
# --target <variant>.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

OUT="${OUT:-$ROOT/build}"
SOURCE_URL="${SOURCE_URL:-https://github.com/kbudde/openshell-images}"

render_metadata() {
	local variant="$1"
	cat <<EOF

# ---- metadata: $variant ----
ARG VERSION=dev
ARG REVISION=unknown
ARG SOURCE_URL=${SOURCE_URL}
LABEL org.opencontainers.image.title="openshell-agent" \\
      org.opencontainers.image.description="OpenCode agent runtime for OpenShell sandboxes" \\
      org.opencontainers.image.source="\${SOURCE_URL}" \\
      org.opencontainers.image.revision="\${REVISION}" \\
      org.opencontainers.image.version="\${VERSION}" \\
      org.opencontainers.image.licenses="Apache-2.0" \\
      io.openshell.variant="$variant"
EOF
}

main() {
	require yq
	mkdir -p "$OUT"
	local variant parent layer
	{
		echo "# Generated from variants.yaml by scripts/render-dockerfiles.sh - do not edit."
		echo "ARG BASE_IMAGE=$(matrix_field base_image)"
		for variant in $(variant_names); do
			parent="$(variant_field "$variant" extends)"
			if [ -n "$parent" ]; then
				echo
				echo "FROM ${parent} AS ${variant}"
			else
				echo
				echo "FROM \${BASE_IMAGE} AS ${variant}"
			fi
			for layer in $(yq -r ".variants.${variant}.layers // [] | .[]" "$VARIANTS_FILE"); do
				[ -f "$ROOT/layers/$layer/Dockerfile" ] || die "layer '$layer' has no Dockerfile"
				echo
				echo "# ---- layer: $layer ----"
				cat "$ROOT/layers/$layer/Dockerfile"
			done
			render_metadata "$variant"
		done
	} >"${OUT}/Dockerfile"
	echo "rendered ${OUT}/Dockerfile"
}

main "$@"
