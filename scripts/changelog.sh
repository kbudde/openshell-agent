#!/usr/bin/env bash
# Regenerate the CHANGELOG of a variant from its release tags.
#
#   scripts/changelog.sh <variant>          # new commits under [Unreleased]
#   scripts/changelog.sh <variant> <tag>    # new commits rendered as <tag>
#
# git-cliff reads cliff.toml; the file is normalized to a single final newline
# so the generated changelog passes markdownlint.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

variant="${1:?usage: changelog.sh <variant> [tag]}"
tag="${2:-}"
file="${variant}/CHANGELOG.md"

tag_args=()
if [ -n "$tag" ]; then
	tag_args=(--tag "$tag")
fi

RUST_LOG=error git-cliff --tag-pattern "^${variant}-v" "${tag_args[@]}" --output "$file"

awk 'BEGIN { ORS = "" } { lines[NR] = $0 } END {
	last = NR
	while (last > 0 && lines[last] == "") last--
	for (i = 1; i <= last; i++) print lines[i] "\n"
}' "$file" >"${file}.tmp"
mv "${file}.tmp" "$file"
