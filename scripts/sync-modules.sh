#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Sync submodule gitlinks to the latest commit of their tracked branch in
# .gitmodules. With --upstream, first merge each fork's upstream branch into
# its own origin branch (local manual use; needs push rights to the forks).
# With --commit, commit updated gitlinks locally (no push).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

UPSTREAM=0
COMMIT=0
for arg in "$@"; do
	case "$arg" in
	--upstream) UPSTREAM=1 ;;
	--commit) COMMIT=1 ;;
	-h|--help)
		echo "Usage: $0 [--upstream] [--commit]"
		echo "  --upstream  Merge each fork's upstream/main into its origin/main first"
		echo "  --commit    Commit updated submodule gitlinks (no push)"
		exit 0
		;;
	*)
		echo "Unknown option: $arg" >&2
		exit 2
		;;
	esac
done

if [ "$UPSTREAM" -eq 1 ]; then
	git submodule --quiet foreach '
		origin_url="$(git remote get-url origin)"
		upstream_url="$(git remote get-url upstream 2>/dev/null || true)"
		[ -n "$upstream_url" ] && [ "$origin_url" != "$upstream_url" ] || exit 0
		branch="$(git config --file "$toplevel/.gitmodules" --get "submodule.$name.branch" || echo main)"
		git fetch -q upstream "$branch"
		git checkout -q -B "$branch" "origin/$branch"
		git merge --ff-only "upstream/$branch" >/dev/null 2>&1 || \
			git merge --no-edit "upstream/$branch"
		git push -q origin "$branch"
	'
fi

git submodule update --init --remote
git submodule --quiet foreach 'git -C "$toplevel" add -- "$sm_path"'
git submodule --quiet foreach 'printf "synced %s -> %s (%s)\n" "$displaypath" "$(git symbolic-ref --short HEAD 2>/dev/null || echo detached)" "$(git rev-parse --short HEAD)"'

if [ "$COMMIT" -eq 1 ] && ! git diff --cached --quiet; then
	git commit -m "chore: sync submodules to latest branch HEAD"
fi
