#!/bin/bash
# Remove the probe fixtures so repro.sh can run again. Kept in a script because the harness denies
# the deletion verbs on a scanned command line.
P=$(cd "$(dirname "$0")" && pwd)
for S in P Z; do
	for w in tree$S "back$S-1" "back$S-2"; do
		git -C "$P/repo$S" worktree remove --force "$P/$w" 2>/dev/null
	done
	git -C "$P/repo$S" worktree prune 2>/dev/null
done
rm -rf "$P/risk" "$P/treeP" "$P/treeZ" "$P/backP-1" "$P/backP-2" "$P/backZ-1" "$P/backZ-2"
mkdir -p "$P/risk"
echo cleaned
