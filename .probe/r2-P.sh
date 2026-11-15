M=/home/rodney/prj/wt/issue-328/.probe/risk/treeP-merge-quarantine-20261115T051139Z-unclaimed-398-P
git merge d8a9a7c639ba984f54fb621181d0fb3b7a1b6443
args=(); if [ -s "$M/unmerged.paths" ]; then while IFS= read -r -d "" p; do args+=(--exclude="$p"); done <"$M/unmerged.paths"; fi
git apply ${args[@]+"${args[@]}"} "$M/diff-HEAD.patch"
      # every tracked edit EXCEPT the conflicted paths: their hunks refuse against the
      # marker bytes they are about to be overwritten with -- measured, `patch does not
      # apply`. This line is also what puts a new `git add`ed path back in the WORKTREE.
if [ -s "$M/unmerged.paths" ]; then
  while IFS= read -r -d "" p; do
    [ -f "$M/worktree/$p" ] && cp "$M/worktree/$p" "$p"
  done <"$M/unmerged.paths"
fi
      # the -s guards answer for a hand-edited or older directory: this MANIFEST writes
      # both lists itself, so on a mirror printed beside this text the unmerged list is
      # non-empty by construction and the absent list exists; the guards keep the
      # recipe whole for every file it did NOT write.
if [ -f "$M/absent.list" ]; then
  while IFS= read -r -d "" p; do rm -f -- "$p"; done <"$M/absent.list"
fi
      # a path the person deleted is NOT put back by this recipe: the re-merge writes a
      # version over the absence, and absent.list is the only record that it was an
      # answer rather than an accident.
if grep -q "^diff --git" "$M/diff-cached.patch" 2>/dev/null; then git apply --cached "$M/diff-cached.patch"; fi
if [ -f "$M/untracked.list" ]; then cp -a "$M/untracked/." .; fi
