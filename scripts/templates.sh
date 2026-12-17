#!/usr/bin/env bash
# Create one OpenShell sandbox template per variant from variants.yaml.
#
#   scripts/templates.sh                    # print the commands
#   scripts/templates.sh --apply            # create/update the templates
#   scripts/templates.sh --delete           # delete the templates
#
# Requires a reachable gateway for --apply/--delete.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

apply=0
delete=0
image_prefix="$(image_ref)"

while [ "$#" -gt 0 ]; do
	case "$1" in
	--apply) apply=1 ;;
	--delete) delete=1 ;;
	--image-prefix)
		image_prefix="${2:?--image-prefix needs a value}"; shift
		;;
	-h | --help)
		sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0
		;;
	*) die "unknown option: $1" ;;
	esac
	shift
done

if [ "$apply" -eq 1 ] || [ "$delete" -eq 1 ]; then
	require openshell
fi

for variant in $(variant_names); do
	image="${image_prefix}:${variant}"
	version="$("$ROOT/scripts/version.sh" "$variant")"
	if [ "$delete" -eq 1 ]; then
		printf 'openshell sandbox template delete %s\n' "$variant"
		openshell sandbox template delete "$variant"
		continue
	fi
	cmd=(openshell sandbox template create "$variant"
		--image "$image"
		--label "io.openshell.variant=${variant}"
		--label "org.opencontainers.image.version=${version}"
		--label "org.opencontainers.image.source=kbudde-openshell-images")
	printf '%q ' "${cmd[@]}"
	printf '\n'
	if [ "$apply" -eq 1 ]; then
		"${cmd[@]}"
	fi
done
