#!/usr/bin/env bash
# List the variants, or the variants affected by a git change range.
#
#   scripts/discover-images.sh                    # every variant
#   scripts/discover-images.sh --changed origin/main
#
# A change inside a variant directory only rebuilds that variant. Changes to a
# layer rebuild every variant that includes it. Changes to shared files
# (scripts, variants.yaml, mise.toml, .github/) rebuild everything.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

changed_ref=""
while [ "$#" -gt 0 ]; do
	case "$1" in
	--changed)
		changed_ref="${2:?--changed needs a git ref}"; shift
		;;
	-h | --help)
		sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0
		;;
	*) die "unknown option: $1" ;;
	esac
	shift
done

all=()
mapfile -t all < <(variant_names)

if [ -z "$changed_ref" ]; then
	printf '%s\n' "${all[@]}"
	exit 0
fi

require git
changed="$(git -C "$ROOT" diff --name-only "$changed_ref"...HEAD)"
if [ -z "$changed" ]; then
	exit 0
fi

selected=()
for variant in "${all[@]}"; do
	hit=0
	for layer in $(variant_layers "$variant"); do
		if grep -qE "^layers/${layer}/" <<<"$changed"; then
			hit=1; break
		fi
	done
	if [ "$hit" -eq 0 ] && grep -qE "^${variant}/" <<<"$changed"; then hit=1; fi
	if [ "$hit" -eq 0 ] && grep -qE '^(scripts/|variants.yaml|mise\.toml|mise\.lock|\.github/|profiles/|policies/)' <<<"$changed"; then hit=1; fi
	if [ "$hit" -eq 1 ]; then selected+=("$variant"); fi
done
printf '%s\n' "${selected[@]}"
