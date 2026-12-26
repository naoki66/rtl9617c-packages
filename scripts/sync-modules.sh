#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Sync every module in scripts/modules.list to the latest commit of its tracked
# branch. No gitlink commit is pinned in this repository.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LIST="$ROOT/scripts/modules.list"

while IFS='|' read -r path url branch; do
	[ -n "$path" ] || continue
	case "$path" in \#*) continue ;; esac
	target="$ROOT/$path"
	if [ -d "$target/.git" ]; then
		git -C "$target" fetch --depth 1 origin "$branch"
		git -C "$target" checkout -B "$branch" FETCH_HEAD
	else
		rm -rf "$target"
		git clone --depth 1 --branch "$branch" "$url" "$target"
	fi
	printf 'synced %s -> %s (%s)\n' "$path" "$branch" \
		"$(git -C "$target" rev-parse --short HEAD)"
done < "$LIST"
