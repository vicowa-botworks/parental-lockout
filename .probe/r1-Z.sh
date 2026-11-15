M=/home/rodney/prj/wt/issue-328/.probe/risk/treeZ-merge-quarantine-20261115T051139Z-unclaimed-398-Z
git apply "$M/diff-HEAD.patch"
if grep -q "^diff --git" "$M/diff-cached.patch" 2>/dev/null; then git apply --cached "$M/diff-cached.patch"; fi
      # the second line puts the `git add`ed-and-never-committed paths back in the index.
      # The guard asks for a patch HEADER, not for bytes: a tree with nothing staged but
      # the conflict renders this file as ONE 22-BYTE `* Unmerged path` notice (measured),
      # an -s test calls that non-empty, and git apply --cached then refuses the whole
      # input -- `error: No valid patches in input (allow with "--allow-empty")`, rc 128,
      # measured on exactly that file. An empty file fails the grep too, so the question
      # of --allow-empty never comes up either.
if [ -f "$M/untracked.list" ]; then cp -a "$M/untracked/." .; fi
      # guarded: `cp -a $M/untracked/. .` exits 1 when the mirror has no untracked/ at
      # all, and a recipe whose LAST line is non-zero reads as a failed restore.
if [ -f "$M/absent.list" ]; then
  while IFS= read -r -d "" p; do rm -f -- "$p"; done <"$M/absent.list"
fi
      # the paths recorded as GONE stay gone. diff-HEAD.patch carries the deletion as a
      # `deleted file mode` hunk (measured), and this says it independently of that.
