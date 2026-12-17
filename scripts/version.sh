#!/usr/bin/env bash
# Print the highest released version of a variant, from tags
# <variant>-v<semver>. Falls back to 0.1.0-dev.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

variant="${1:?usage: version.sh <variant>}"
if ! command -v git >/dev/null 2>&1 || ! git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
	echo "0.1.0-dev"
	exit 0
fi
tag="$(git -C "$ROOT" tag --list "${variant}-v*" --sort=-v:refname | head -n1)"
if [ -n "$tag" ]; then
	echo "${tag#"${variant}"-v}"
else
	echo "0.1.0-dev"
fi
