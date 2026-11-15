#!/usr/bin/env bash
# verify the H-0183 re-measure selector: matches exactly the mm legs, nothing else
set -euo pipefail
cd /home/rodney/prj/wt/issue-328
SEL='detector names a mid-merge|stash still refuses this tree|quarantine clears the merge|holds all three stages|mirror restores the tree exactly|recipe [12] runs'
# labels in the file the selector hits:
N_LBL=$(grep -o "mm_leg '[^']*'" factory/selftest.sh | grep -cE "$SEL" || true)
echo "labels matched: $N_LBL of $(grep -c "mm_leg '" factory/selftest.sh)"
# run the suite once, apply the selector, show every matched line
bash factory/selftest.sh > .probe/selftest-sel.log 2>&1 || true
echo "ok-lines matched: $(grep -cE "$SEL" .probe/selftest-sel.log || true)"
grep -E "$SEL" .probe/selftest-sel.log
tail -n 1 .probe/selftest-sel.log
