#!/usr/bin/env bash
# Prepare releases for variants that changed since their last tag.
#
#   scripts/release.sh                    # every changed variant
#   scripts/release.sh go full            # only these variants
#   scripts/release.sh --dry-run          # show what would be released
#   scripts/release.sh --push             # push commits and tags afterwards
#   scripts/release.sh --no-fetch         # keep the local tags as they are
#
# A variant changed when discover-images.sh reports it for the range since its
# last <variant>-v<semver> tag. The next version is computed by git-cliff,
# <variant>/CHANGELOG.md is regenerated, committed and tagged. Tags are
# annotated, so "git push --follow-tags" publishes them.
set -euo pipefail
# shellcheck disable=SC1091
source "$(dirname "$0")/lib.sh"

dry_run=0
push=0
fetch=1
variants=()
while [ "$#" -gt 0 ]; do
	case "$1" in
	--dry-run) dry_run=1 ;;
	--push) push=1 ;;
	--no-fetch) fetch=0 ;;
	-h | --help)
		sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
		exit 0
		;;
	-*) die "unknown option: $1" ;;
	*) variants+=("$1") ;;
	esac
	shift
done

require git git-cliff

cd "$ROOT"

all=()
mapfile -t all < <(variant_names)
if [ "${#variants[@]}" -eq 0 ] && [ -n "${VARIANT:-}" ]; then
	variants=("$VARIANT")
fi
if [ "${#variants[@]}" -eq 0 ]; then
	variants=("${all[@]}")
fi
for variant in "${variants[@]}"; do
	if ! grep -qxF "$variant" <<<"$(printf '%s\n' "${all[@]}")"; then
		die "unknown variant: $variant"
	fi
done

branch="$(git symbolic-ref --short HEAD 2>/dev/null || true)"
if [ -z "$branch" ] && [ "$push" -eq 1 ]; then
	die "--push needs a branch, but HEAD is detached"
fi

if [ "$dry_run" -eq 0 ] && [ -n "$(git status --porcelain)" ]; then
	die "working tree is not clean; commit or stash your changes first"
fi

if [ "$fetch" -eq 1 ] && git remote get-url origin >/dev/null 2>&1; then
	git fetch --tags --quiet origin
fi

released=()
planned=()
for variant in "${variants[@]}"; do
	last_tag="$(git tag --list "${variant}-v*" --sort=-v:refname | head -n1)"
	changed=""
	if [ -n "$last_tag" ]; then
		changed="$(scripts/discover-images.sh --changed "$last_tag")"
	fi
	if [ -n "$last_tag" ] && ! grep -qxF "$variant" <<<"$changed"; then
		echo "==> ${variant}: no changes since ${last_tag}"
		continue
	fi
	if [ -n "$last_tag" ]; then
		next_tag="$(RUST_LOG=error git-cliff --tag-pattern "^${variant}-v" --bumped-version | tail -n1)"
	else
		next_tag="${variant}-v0.1.0"
	fi
	case "$next_tag" in
	"${variant}"-v[0-9]*) ;;
	*) die "unexpected next version for ${variant}: ${next_tag:-<empty>}" ;;
	esac
	if [ "$next_tag" = "$last_tag" ]; then
		echo "==> ${variant}: no version bump since ${last_tag}"
		continue
	fi

	echo "==> ${variant}: ${last_tag:-<unreleased>} -> ${next_tag}"
	planned+=("$next_tag")
	if [ "$dry_run" -eq 1 ]; then
		continue
	fi

	RUST_LOG=error git-cliff --tag-pattern "^${variant}-v" --tag "$next_tag" --output "${variant}/CHANGELOG.md"
	git add "${variant}/CHANGELOG.md"
	if ! git diff --cached --quiet; then
		git commit -m "chore(${variant}): release ${next_tag}"
	fi
	git tag -a "$next_tag" -m "Release ${next_tag}"
	released+=("$next_tag")
done

if [ "$dry_run" -eq 1 ]; then
	if [ "${#planned[@]}" -eq 0 ]; then
		echo "Nothing to release."
	else
		echo "Dry run: no changes were made."
	fi
	exit 0
fi

if [ "${#released[@]}" -eq 0 ]; then
	echo "Nothing to release."
	exit 0
fi

upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
if [ "$push" -eq 1 ]; then
	if [ -n "$upstream" ]; then
		git push --follow-tags
	else
		git push -u origin "$branch" --follow-tags
	fi
else
	echo
	echo "Created tags:"
	printf '  %s\n' "${released[@]}"
	echo
	echo "Publish them with:"
	if [ -n "$upstream" ]; then
		echo "  git push --follow-tags"
	else
		echo "  git push -u origin ${branch:-HEAD} --follow-tags"
	fi
fi
