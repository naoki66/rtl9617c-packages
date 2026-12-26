#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Sync all submodule gitlinks to the latest commit of their tracked branch in
# .gitmodules. With --commit, commit updated gitlinks locally (no push).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

COMMIT=0
for arg in "$@"; do
	case "$arg" in
	--commit) COMMIT=1 ;;
	-h|--help)
		echo "Usage: $0 [--commit]"
		echo "  --commit  Commit updated submodule gitlinks (no push)"
		exit 0
		;;
	*)
		echo "Unknown option: $arg" >&2
		exit 2
		;;
	esac
done

git submodule update --init --remote
git submodule --quiet foreach 'git -C "$toplevel" add -- "$sm_path"'
git submodule --quiet foreach 'printf "synced %s -> %s (%s)\n" "$displaypath" "$(git symbolic-ref --short HEAD 2>/dev/null || echo detached)" "$(git rev-parse --short HEAD)"'

if [ "$COMMIT" -eq 1 ] && ! git diff --cached --quiet; then
	git commit -m "chore: sync submodules to latest branch HEAD"
fi
