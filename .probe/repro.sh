#!/bin/bash
# Reproduce the two blocking measurements from the review of PR #398, at head 3355763.
# Shape P: pure conflict -- MERGE_HEAD present, nothing staged but the conflict.
# Shape Z: zero conflict -- MERGE_HEAD present, resolution staged, ls-files -u empty.
set -u
P=$(cd "$(dirname "$0")" && pwd)
export FACTORY_AT_RISK="$P/risk"
mkdir -p "$FACTORY_AT_RISK"
. /home/rodney/prj/wt/issue-328/factory/common.sh

echo "=== git $(git --version | sed 's/^git version //') ==="

run_shape() { # run_shape <P|Z>
	local S=$1 repo tree out rc d n
	repo=$P/repo$S
	git -C "$repo" worktree add -q --detach "$P/tree$S" main 2>/dev/null
	tree=$P/tree$S
	git -C "$tree" merge --no-commit --no-ff side >/dev/null 2>&1 || true
	if [ "$S" = Z ]; then
		printf 'resolved by hand\n' >"$tree/k.txt"
		git -C "$tree" add -- k.txt
	fi
	echo "--- shape $S: ls-files -u says [$(git -C "$tree" ls-files -u)] MERGE_HEAD=$(git -C "$tree" rev-parse -q --verify MERGE_HEAD && echo yes || echo no)"
	out=$(factory_tree_quarantine "unclaimed:398-$S" "$tree" 2>"$P/$S.err") && rc=0 || rc=$?
	echo "quarantine rc=$rc out=$out"
	[ -s "$P/$S.err" ] && { echo "stderr: $(tr '\n' ' ' <"$P/$S.err" | cut -c1-200)"; }
	d=${out##*mirror=}
	echo "mirror contents: $(cd "$d" 2>/dev/null && ls | tr '\n' ' ')"
	[ -f "$d/diff-cached.patch" ] && echo "diff-cached.patch: $(wc -c <"$d/diff-cached.patch") bytes: [$(tr '\n' '|' <"$d/diff-cached.patch")]"
	[ -e "$d/unmerged.paths" ] && echo "unmerged.paths: $(wc -c <"$d/unmerged.paths") bytes" || echo "unmerged.paths: ABSENT"
	[ -e "$d/absent.list" ] && echo "absent.list: present" || echo "absent.list: ABSENT"
	# extract both recipes the way factory/selftest.sh does, run them verbatim in a fresh tree
	git -C "$repo" worktree add -q --detach "$P/back$S-1" main 2>/dev/null
	git -C "$repo" worktree add -q --detach "$P/back$S-2" main 2>/dev/null
	sed -n '/^Want the bytes back/,/^$/p' "$d/MANIFEST" | grep -E '^ ' | sed 's/^  //' >"$P/r1-$S.sh"
	sed -n '/^Want the conflict back/,/^$/p' "$d/MANIFEST" | grep -E '^ ' | sed 's/^  //' >"$P/r2-$S.sh"
	echo "recipe 1 lines: $(grep -c . "$P/r1-$S.sh"), recipe 2 lines: $(grep -c . "$P/r2-$S.sh")"
	(cd "$P/back$S-1" && bash "$P/r1-$S.sh" >"$P/r1-$S.out" 2>&1); echo "shape $S recipe 1 overall rc=$?"
	sed 's/^/    r1| /' "$P/r1-$S.out"
	(cd "$P/back$S-2" && bash "$P/r2-$S.sh" >"$P/r2-$S.out" 2>&1); echo "shape $S recipe 2 overall rc=$?"
	sed 's/^/    r2| /' "$P/r2-$S.out"
	# isolate the guarded apply the review says answers rc 128
	if [ -f "$d/diff-cached.patch" ]; then
		(cd "$P/back$S-2" && git apply --cached "$d/diff-cached.patch" 2>"$P/apply-$S.err"); echo "shape $S bare git apply --cached rc=$? :: $(tr '\n' ' ' <"$P/apply-$S.err" | cut -c1-120)"
	fi
}

run_shape P
run_shape Z
