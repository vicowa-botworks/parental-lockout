#!/bin/bash
# What does the tick do to work hidden behind a mode-000 directory, once the verdict has called the tree
# clean? The tick's writes in that tree are `git clean -qfd`, `git checkout -B`, `git merge --no-edit`.
cd /home/rodney/prj/wt/issue-232 || exit 1
D=$(mktemp -d /tmp/opencode/cln.XXXXXX)
git -C "$D" init -q -b main .
git -C "$D" config user.email p@e.invalid
git -C "$D" config user.name p
mkdir -p "$D/sub"
printf 'k\n' >"$D/keepme.txt"; printf 'committed\n' >"$D/sub/nested.txt"
git -C "$D" add -A && git -C "$D" commit -qm base
git -C "$D" checkout -q -b issue-x
printf 'somebody wrote this\n' >"$D/drafts/patch.txt" 2>/dev/null || { mkdir -p "$D/drafts"; printf 'somebody wrote this\n' >"$D/drafts/patch.txt"; }
# main moves the tracked file the child has edited behind the unreadable directory
git -C "$D" checkout -q main
printf 'upstream moved this\n' >"$D/sub/nested.txt"
git -C "$D" commit -qam upstream-moved
git -C "$D" checkout -q issue-x
printf 'the child edit nobody can see\n' >"$D/sub/nested.txt"
chmod 000 "$D/drafts" "$D/sub"
echo "1 clean -qfd rc: $(git -C "$D" clean -qfd; echo $?)"
echo "2 status --porcelain: <$(git -C "$D" status --porcelain 2>&1 | tr '\n' '|')> rc=$?"
echo "3 diff --quiet rc: $(git -C "$D" diff --quiet 2>/dev/null; echo $?)"
echo "4 merge --no-edit main: $(git -C "$D" merge --no-edit main 2>&1 | tr '\n' '|' | head -c 200) rc=$?"
chmod 755 "$D/sub" "$D/drafts"
echo "5 child edit now visible: <$(cat "$D/sub/nested.txt" 2>&1 | tr '\n' '|')>"
echo "6 hidden untracked file: <$(cat "$D/drafts/patch.txt" 2>&1)>"
echo "7 index stages: $(git -C "$D" ls-files --unmerged | wc -l)  branch: $(git -C "$D" rev-parse --abbrev-ref HEAD)"
echo "(leave $D for inspection)"
