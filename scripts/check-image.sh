#!/usr/bin/env bash
# Smoke-check a built variant image: metadata constraints plus a runtime probe.
#
#   scripts/check-image.sh base
#   scripts/check-image.sh --image openshell-agent:generic generic
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

image_prefix="openshell-agent"
variant=""
while [ "$#" -gt 0 ]; do
	case "$1" in
	--image)
		image_prefix="${2:?--image needs a value}"; shift
		;;
	-h | --help)
		sed -n '2,5p' "$0" | sed 's/^# \{0,1\}//'; exit 0
		;;
	-*) die "unknown option: $1" ;;
	*) variant="$1" ;;
	esac
	shift
done
[ -n "$variant" ] || die "usage: check-image.sh <variant>"
require docker

image="${image_prefix}:${variant}"
echo "==> checking $image"
docker image inspect "$image" >/dev/null || die "image $image not found"

user="$(docker image inspect --format '{{.Config.User}}' "$image")"
volumes="$(docker image inspect --format '{{json .Config.Volumes}}' "$image")"
workdir="$(docker image inspect --format '{{.Config.WorkingDir}}' "$image")"
printf '%-12s %s\n' USER "$user" VOLUMES "$volumes" WORKDIR "$workdir"
case "$user" in
1000:1000 | 1000) ;;
*) die "USER must be a non-root numeric uid (got '$user')" ;;
esac
[ "$volumes" = "null" ] || die "the image must not declare VOLUME (got $volumes)"
case "$workdir" in
"" | /sandbox) ;;
*) die "WORKDIR must be unset or /sandbox (got '$workdir')" ;;
esac

labels="$(docker image inspect --format '{{json .Config.Labels}}' "$image")"
for label in org.opencontainers.image.source org.opencontainers.image.version io.openshell.variant; do
	jq -e --arg l "$label" '.[$l] != null' <<<"$labels" >/dev/null || die "missing label $label"
done

# shellcheck disable=SC2016
probe='set -e
opencode --version
test -f "$HOME/.config/opencode/opencode.json"
jq -e . "$HOME/.config/opencode/opencode.json" >/dev/null
bash -lc "true"'
case "$variant" in
generic | go | rust | full)
	probe+=$'\ncommand -v mise\ncommand -v serena || command -v uv'
	probe+=$'\ntest -d "$HOME/.agents/skills"'
	;;
esac
case "$variant" in
go | full) probe+=$'\ncommand -v go\ncommand -v gopls' ;;
esac
case "$variant" in
rust | full) probe+=$'\ncommand -v rustc\ncommand -v cargo' ;;
esac

echo "==> runtime probe"
docker run --rm --entrypoint bash "$image" -lc "$probe"
echo "==> ok: $image"
