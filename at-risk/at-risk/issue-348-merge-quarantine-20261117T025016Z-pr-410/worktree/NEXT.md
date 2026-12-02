<<<<<<< HEAD
# NEXT — issue-348 unit (PR #410, dispatched `conflict:410`)

State at push: branch `issue-348`, **fifth** base sync for PR #410, recorded as
`Decision: H-0231` (checkpoint `1e93365`, cut before the merge started; the id is the allocator's
post-fetch `REFRESH` answer on this tree, journalled twice). The fourth sync is `Decision: H-0228`
(checkpoint `fa96ba4`), the third `H-0225` (`674cb95`), the prose round that answered the review
`H-0227` (`ac0879b`). This merge takes `origin/main` `1c385b7` — PR #411, the `issue-355` merge,
whose second parent is `d9ee654` — carrying `D-0084`, `D-0085` and `H-0201`..`H-0229`, on merge
base `5aaa9a7`. It is the sync this branch's own item 20 named as owed the
moment the fourth landed.
Everything below is this unit's hand-off, plus every still-true line from the file this unit
overwrote **and** from `main`'s hand-off (`origin/main:NEXT.md`, the `issue-355` unit's,
`Decision: H-0229`) — that file carries **31** owed items against this file's 28. **20** were
already here under this file's own numbering; **6** are new below as items 29–34; **3** are folded
in as labelled re-measured lines inside this file's items 6, 12 and 24; one of theirs *is* this
file's non-blocking section (all three rows of their item 27); one is a "did not deliver" bullet;
and this unit added its own item 35. Of their six hard rules, five are already here in this file's
words and one clause — stage the logs before any script touches them — is added to the restore
rule. Every mapping is in the wording ledger below. Deleting another unit's owed item because your
branch did not write it is the failure this file exists to end. `make verify`'s and
`factory/selftest.sh`'s verdicts are quoted in the pull-request body from the run that ships these
bytes, never from here (#1180). Coordinates marked **re-measured** were opened on this merged tree;
the rest are carried in their authors' words and were not re-run.

## What this unit shipped

- The fifth base sync for PR #410, `H-0231`: **two** conflicted files — `NEXT.md` and
  `factory/DECISIONS.md` — resolved as a union that keeps both parents, on `origin/main` `1c385b7`
  with merge base `5aaa9a7`. The two shell files that conflicted at the fourth sync
  (`factory/selftest.sh`, `factory/factory.sh`) auto-merged this time; the log conflict is the same
  family shape — both sides appended whole entries at the tail — and the resolution is one
  ascending-id union, reassembled by script from the two parent blobs rather than by hand-cutting
  markers.
- Proof the union lost nothing, measured not asserted: the additive census over **all 16 paths either
  parent touched** since base, counted non-blank with digits folded against `git merge-base HEAD MERGE_HEAD` — for `factory/DECISIONS.md`,
  base 11459 non-blank lines, **ours added 123 and 0 are absent, theirs added 49 and 0 are absent,
  and 0 lines belong to neither parent**, digits folded so a re-pointed coordinate still counts as
  present; and the same three zeros on the other 14 auto-merged paths (`cmd/plock/*`,
  `factory/common.sh`, `factory/selftest.sh`, `Makefile`, `scripts/check-fixture-window.sh`, …),
  862 ours-added and 461 theirs-added lines with **no path losing a line**. The census ran on the
  splice; on the shipped log it holds unchanged, because with digits stripped that file is
  byte-identical to the splice (`diff <(sed 's/[0-9]\+/ /g' …)` prints nothing). The one path the
  census reports against is `NEXT.md` itself — by design: 67 of this branch's 415 added rows and 162
  of main's 184 are absent, 182 rows are new, and every one of those is accounted in the wording
  ledger rather than silently dropped. 224
  `## H-` rows, unique and ascending (`H-0001`..`H-0229`; gaps `H-0031`, `H-0032`, `H-0057`,
  `H-0122`, `H-0203`), from main's 218 and this branch's 222. `DECISIONS.md` carries 71 `## D-`
  rows, unique, and the splice touched nothing there.
- Sixteen drifted anchored citations repaired by row identity against the parent blobs, each
  digits-only and re-opened afterwards; `python3 scripts/check-decisions.py` reads **rc 0** on these
  bytes — 295 entries, 787 citations, `POINTER_DEBT` 546 unchanged, 0 pointing somewhere a reader
  cannot open. The drift is not one offset: `H-0213`'s heading is row **11385** on this branch's blob
  and **11328** on main's, and both resolve to **11429** here (folded-identical, offsets +44 and +101),
  while the number `11385` itself names a third row on each of the three trees — so a repair resolves
  per row, never per side. All 16 resolved to **one** candidate row inside their own entry (worst
  case 1), which is a property of these rows and not of the method: the console refusal caps its list
  at `MAX_LISTED = 12` and prints `... and N more` (`scripts/check-decisions.py:1000` "problems.extend(\"    \" + g for g in group[:MAX_LISTED])"), so a
  refusal read off stdout is a floor and `--citations` is the census.
- The class the anchor rule cannot open, counted rather than assumed. Of the **51** citations in the
  two logs aimed at `factory/DECISIONS.md`: 31 anchored (16 moved, all repaired), **11 bare and
  non-inheriting — 0 moved**, because every one sits above the splice and each was opened at its
  number on base, ours, theirs and the merged tree; 9 inherit their file from earlier on the line or
  are ranges, left alone as the known mis-aim class. Over *every* bare citation with base provenance
  in both logs — 382 — 369 still land on the same row digits folded and **4 moved**, all four into
  `factory/common.sh`, which main grew: 2 repaired by unique row identity (`common.sh:1649`→`:1820`,
  `common.sh:2614`→`:2785`) and 2 unplaceable because base's row there folds to a bare `#` and the
  merged file holds 189 copies of it. Item 35.
- `NEXT.md` — rewritten by this unit (overwriting, per the contract). This time the overwrite had to
  **add**: `main`'s hand-off held 6 owed items and one hard-rule clause this branch's copy never
  carried, so they are in below as items 29–34 and an extended restore rule, mapped in the wording
  ledger rather than deleted with the file.
- The feature #348 asked for, unchanged by the sync: `factory_worktree_lines` in
  `factory/common.sh:1490` "factory_worktree_lines() {" — **re-measured** — a census that **reports**
  dead worktrees (`WORKTREE-ORPHAN <path> head=<sha> reason=merged-and-clean|outside-trees`), prunes
  git's admin rows in the same pass (`WORKTREE-PRUNABLE`/`WORKTREE-PRUNED`, `DRY-RUN` under
  `DRY_RUN=1`), and says `WORKTREE-CENSUS-FAILED` rather than being silent; plus its legs in
  `factory/selftest.sh`, including the control that dirties the planted tree and requires the line to
  be absent.
- Nothing was removed. `git worktree remove` is refused to this session (the permission-refusal class
  #1180 names) and forced removal of a directory someone may be standing in is the reserved act #348
  itself declines.

## What this unit did not deliver

- **Nothing on the merged tree was re-run for behaviour.** The additive census holds for both
  conflicted files, `bash -n` parses `factory/selftest.sh`, and
  `python3 scripts/check-decisions.py` reads rc 0 — those are presence and parse checks, not
  behaviour. main's `D-0084`/`D-0085`/`H-0201`..`H-0229` legs and this branch's own census legs were
  not executed by this unit; `make verify` and `make check-mutations` on these bytes are the first
  runs and their verdicts ship in the pull-request body.
- **`main`'s fresh entries are carried as their author's numbers.** `D-0084`, `D-0085` and
  `H-0201`..`H-0229` — including `H-0229`'s own census claims and `D-0085`'s single-clock doctor
  join — were not re-derived here, and #355's `D-0085`/`H-0202` fixture work now sits beside this
  branch's census code for the first time in this tree (item 32). Re-measure before acting on one.
- **The two carried limitations stand unchanged.** `factory_main_tree_check` still reads one tree
  (#342 ask 5 made it narrower than the pass's own reach), and the census is still report-only in fact:
  `H-0197`'s *What lost* (three race arms, no planted leg) and `H-0225`'s (the prune arm has never run
  live) are both still true, and item 17 below is the live instance.
=======
# NEXT — fix/journal-test-isolation unit (#414, PR #414)

State at push: branch `fix/journal-test-isolation`, head `67c05e3` (a merge commit: parents `fec929f`
and `origin/main` `db79d41`), PR #414 against issue #355, decision `H-0232` (checkpoint `2af486e`).
The branch delivers journal-test isolation: the claims fixture owns its unit identity, so a suite run
under a live tick stops writing into the operator's supervisor journal. This commit is that unit's
hand-off **plus every owed line from `main`'s hand-off** (the `issue-355` unit's, itself carrying the
`issue-346` unit's `H-0226` lineage) that this unit read and judged still true — **none dropped**,
condensed; the replaced file is `db79d41:NEXT.md` at 202 lines if a row needs its full prose
(`git diff --quiet HEAD -- NEXT.md` was clean and `git diff --name-only db79d41..HEAD -- NEXT.md` was
empty before this overwrite, so nothing this branch wrote is lost). Coordinates are quoted as their
authors published them unless marked **re-measured**, which means opened on this merged tree. Gate
verdicts are quoted in the pull-request body from the runs that ship these bytes, never here (#1180).

## What this unit shipped

- The isolation fix, `H-0232`: `claim_unit` defined once in the claims setup and exported in
  `ask_dispatch`'s env list, plus one control leg `the claims dispatch asks only its own unit journal`
  whose pass condition is that *every* ask names the fixture unit and the planted operator name appears
  in none. Four hunks in `factory/selftest.sh`, all net-zero lines except the appended leg.
- The review response on #414, as two commits: `fec929f` renumbers the entry from `H-0204` to `H-0232`
  (the reviewer's blocking finding was a collision with `main`'s published `H-0204`; the number the
  review proposed, `H-0208`, is itself published on `main`, so the allocator was re-run after a fresh
  fetch and answered `H-0232` — the union ceiling across every ref was `H-0231`) and corrects the two
  sentences that described an edit never made: `claim_unit` rides `ask_dispatch`'s env list **only**,
  there is no second env list.
- `67c05e3`, the base sync: two conflicted files, `factory/DECISIONS.md` and `factory/selftest.sh`, one
  hunk each, both pure tail double-appends, resolved as an ascending union. Measured, not asserted:
  `git diff --stat origin/main` = 92 insertions / **0 deletions** on the log and +71/−4 on the script,
  with all four removed lines the counterpart of an added line in the same hunk; zero conflict markers;
  `python3 scripts/check-decisions.py` = 294 entries, 780 citations, **0** unopenable, `POINTER_DEBT`
  539 and not risen.
- The entry's five bare coordinates re-stamped on the merged tree with the mapping recorded in the
  entry: 3146→3529, 5266→7139, 7304→9177, 16304-16365→21110-21171, highest pointer into the script
  15569→20786 — so the leg is still appended below every pointer that names a script line.
- One self-inflicted defect caught and repaired in the merge: both parents ended
  `factory/DECISIONS.md` with `0a`, my first splice dropped it, so it was restored — the exact hazard
  carried owed item 4 warns about, and the reason that item is now re-measured rather than carried.
- The measurement the carried owed item 26 asked for in terms and nobody had made: the suite run with
  the dispatch environment **intact**. Numbers below, in owed item 1.

## What this unit did not deliver

- It does **not** fix the fixture-inheritance defect the open queue item #425 describes. That is a
  different unit's file surface; this unit reproduced it, named the two legs, and ran the control at
  `main` so the diagnosis exists somewhere.
- No behaviour was re-derived for the merged tree beyond the suite: `factory/selftest.sh` is the only
  verdict this merge runs, and it is a presence-and-contract claim, not a claim about the daemon.
- None of `main`'s fresh entries (`H-0204`..`H-0231`) was re-measured; their published coordinates were
  carried untouched.
- The operator's supervisor journal is not cleaned, and this unit's own control run added three lines
  to it — owed item 7.
- `make verify` was not run at `67c05e3` with the six dispatch names unset; the three-run evidence is
  `bash factory/selftest.sh`, which is the clause those names bear on. Owed item 6.
>>>>>>> origin/main

## Queue state this tick read (16 Nov, ~23:55Z)

<<<<<<< HEAD
- `gh pr list --state open --limit 500 --json number,headRefName,reviewDecision,mergeable,mergeStateStatus,isDraft`
  → **3** open PRs, **0** drafts: #410 `APPROVED`/`CONFLICTING`/`DIRTY`, #413 no review decision and
  `MERGEABLE`/`BLOCKED`, #414 `CHANGES_REQUESTED`/`CONFLICTING`/`DIRTY`. `gh issue list --state open
  --limit 500 --json number` → **54** open issues. Both counts came from raw JSON counted in python,
  not a `-q` template: a bare generator inside an interpolated string drops rows at rc 0 (#1180,
  measured 14 Nov). The previous hand-off counted 4 open with all four conflicting; #411 merged
  since — that is what this sync takes — and #413 is the one survivor that now reads mergeable.
- `main`'s tip is `1c385b7` (PR #411, `issue-355`: `D-0084`, `D-0085`, `H-0202`, `H-0229`, and
  `H-0230` is held by `refs/heads/issue-361`/`refs/remotes/origin/issue-361` at `350e688`, re-read
  over all 72 non-main refs — which is why this entry is `H-0231`).
- This branch's own state before the write: #410 `OPEN`/`APPROVED`/`CONFLICTING`/`DIRTY` at head
  `1bc9a0e` (this sync's checkpoint), 9 commits, merge base `5aaa9a7`, `reviewRequests` **empty** —
  so the reviewer ask is the supervisor's poke and this unit posts no blocker. **Re-measured:** its
  `statusCheckRollup` now returns **5** rows, all `COMPLETED`/`SUCCESS` (`verify`, `shellcheck`,
  `mutation sets`, `packages (amd64)`, `packages (arm64)`); the previous tick saw **zero** rows, so a
  rollup does recompute once a head exists to recompute on — read it again before concluding it is
  GitHub not having recomputed. The push spends that approval (item 9).

## The census's first live run — measured, read-only, at this tick

`DRY_RUN=1 FACTORY_TREES=/home/rodney/prj/wt bash -c '. ./factory/common.sh; factory_worktree_lines
/home/rodney/prj/parental-lockout'`, output at `/tmp/opencode/census-live.txt`: **16 `WORKTREE-ORPHAN`
rows, 0 `WORKTREE-PRUNABLE`, 0 `WORKTREE-CENSUS-FAILED`** — 5 `reason=merged-and-clean` inside
`$FACTORY_TREES` and 11 `reason=outside-trees` under `/tmp/opencode`. Four pairs share a head
(`404-ctrl-main`/`main-ctrl`, `base-332`/`wt-main-392`, `h401-a`/`h401-b`, and the three
`t328/adv/n[123]/wt` on one head), which is `AGENTS.md`'s "two of them on the same commit" at six-weeks'
remove. Two facts a later unit should not have to rediscover:

- **`#348`'s named orphans are gone from this box.** `/home/rodney/prj/.wt-armcheck` and
  `/tmp/opencode/p302/pre` both answer `No such file or directory` at this tick, so the issue's live
  example is closed by removal someone else performed, not by this branch. The mechanism it describes
  stands and is now quantified by the 16 rows above.
- Zero `WORKTREE-PRUNABLE` rows means the first **live** pass (no `DRY_RUN`) has nothing to prune on
  this box: it is report-only in fact today, not only by design. Re-run the dry preview before believing
  that about any later day.

## What is still owed (all of it, carried forward; none of it silent)

1. **`H-0188` still owes a human answer, and it is the only thing that bounds `factory/log`.** Issue
   #334 is still `OPEN`, and the measured trajectory the `issue-346` hand-off carries (not re-measured
   here) is in PR #401's body: 20 MB / 100 files on 12 Nov, 36 MB / 172 at those bytes. Rotation and
   truncation are both deletions of the operator's records, a reserved class, so no unit may pick one; read the escalation comment on #334 before touching `factory/common.sh`'s
   footprint function again.
2. **Nothing here reads whether a hand-off is TRUE.** `scripts/check-next-md.sh` reads the tree and
   never the API, so a well-formed hand-off about work `main` finished last week still passes. A leg
   that asks GitHub needs a token CI does not have; `scripts/check-denies.py` is the precedent for
   skipping loudly. Item 26 below is this gap's sibling, carried from the `issue-346` hand-off: the gate
   cannot see a sentence whose target is a **section** rather than a file.
3. **The phantom-path leg reads three files, not every file** (`docs/factory.md`,
   `factory/selftest.sh`, `factory/next-decision-id.sh`, plus `testing/capture/cdp.py`'s generated
   manifest). Carried, not re-measured — **but this tick did measure a phantom of the adjacent kind, in
   the hand-off itself**: the `issue-334` item 5 cited *`docs/factory.md`, "What a conflict-resolution
   commit is allowed to contain"*. No such heading exists on the merged tree
   (`grep -n '^#\{2,4\} ' docs/factory.md | grep -i conflict` → nothing; the only "conflict-resolution"
   hit is prose at `docs/factory.md:658` inside `### The approval a push voids`). The rule it meant is
   the `H-0143`/`H-0144` lineage in `factory/DECISIONS.md` — a published coordinate is re-pointed, never
   rewritten. #337 is the open issue for a contract naming a gate that does not exist; this row is one
   more instance of it, in prose rather than a dispatch. Widening the leg means naming why each of those
   four is not a phantom -- the `issue-346` unit counted the same four and declined all four on exactly
   that ground, which is the work the leg needs before it can be widened.
4. **A dropped owed line is still uncaught** — no check has memory of the last hand-off. The measured
   instance is #296 (`git log --all -S '#296' -- NEXT.md`: in at `89c2298`, out at `af848f4`) -- a unit
   overwriting the file, not a merge resolution, which is why the rule binds a unit and not a tick. This
   tick's evidence for the rule working is item 10 below: a carried coordinate that had moved 1500 lines.
5. **546 decision-log pointers still carry no anchor, and a merge moves them invisibly.** The
   `issue-334` hand-off said 539; the merged tree measures 546 (`python3 scripts/check-decisions.py`'s
   closing line, against `POINTER_DEBT` at `scripts/check-decisions.py:595`), and the ratchet only
   guards anchored citations, so a bare `path:line` whose line still opens somewhere is invisible at
   rc 0. `H-0217`'s instrument still has no gate leg; PR #422 is the open branch that reads the merged
   tree instead of the working one, and #381 owns the re-conflict price this sync is one instance of.
   The constraint on that sweep, measured by the `issue-346` unit over the `issue-334` merge (24 bare
   tokens on 19 rows across ten entries, left untouched deliberately): three of those rows stamp the tree
   their digits were taken on and must **not** be re-pointed, so a bare token needs a provenance verdict
   before it moves, not just a delta.
6. **A tick's pre-flight fetch is unbudgeted.** #419 stands: one hung `git fetch --prune origin` ate a
   whole 5400 s pass with zero journal lines, and the allocator's own `REFRESH` advice tells a unit to
   fetch without bounding it. This tick's fetch returned inside the 120 s default, so no new overrun; the
   `issue-346` unit measured the other arm of the same class, its own post-merge fetch at 0.572 s at rc 0,
   so one fast fetch is evidence of intermittence and never of a repair.

   Their instance, carried because it is a second sighting of the same ceiling: in the `issue-355`
   tree `git fetch --prune origin` hit the tool's own 120 s ceiling once and returned rc 0 in well
   under a second on the retry, moving no ref — a fast fetch is not evidence the ceiling was wrong.
7. **The dispatch that invented the NEXT.md gate was not the only one** — nothing in the tree enumerates
   the commands a dispatch may name, so a future sentence can invent a different tool. The three-file leg
   is the cheapest available net, not a proof that none exist.
8. **Carried from the `issue-325` unit** (not re-measured here; re-run before acting on any row): the
   deleted-call hole in `scripts/attack-capture-self-test.py` (removing
   `_rule_probes_are_live(registry, ran, bad) from self_test()` is still green, D-0076's class, and
   D-0081 says the tally-of-what-ran closure did NOT ship); the switched-off PROBE-prefix derivation
   (a recorded trade, D-0081 — do not relitigate without a new measurement); and #325 itself stays open
   until its own test is met on the merged tree, with #1256's closing-keyword adjacency rule respected
   either way.
9. **This push spends the approval, and only a read-back says so.** Measured on #269 and restated at
   `docs/factory.md:652` "### The approval a push voids": a base-sync push turns `APPROVED` into a
   `DISMISSED` row without touching any exit status. Ask
   `gh pr view 410 --json reviewDecision,mergeable,mergeStateStatus` after the push; the re-ask is the
   supervisor's poke (`factory_request_review`), not a unit's.
10. **Re-measure every live coordinate you carry — this tick's worst moved by 1500 lines.** The
    `issue-334` hand-off cited `factory/selftest.sh:17070` for `reap_leg_live`'s refusal; on this merged
    tree the sentence is at `factory/selftest.sh:18570` "the live journal produced a deadline hold of 0s".
    Same pass, others: the `dpn_alloc_run` bare arm `14933 → 15674`, `mm_repo_new` `3585 → 3950`,
    `mm_merge` `3615 → 3980`, the mid-merge detector leg `3676 → 4041`, the quarantine round trip
    `3767 → 4132`. Unchanged and re-checked: `factory/next-decision-id.sh:546`
    `if [ -n "${FACTORY_TICK_UNIT:-}" ] && [ -n`, `factory/common.sh:214`
    `FACTORY_REVIEW_POKES=${FACTORY_REVIEW_POKES:-1800}`, `Makefile:111` (the `verify:` recipe line).
    The cause is arithmetic: main took +4285 `selftest.sh` lines between the two hand-offs.
11. **A tool read can return a file that is not on disk — verify before you overwrite it.** Measured on
    the `issue-334` tick: a `read` of `NEXT.md` returned a coherent 439-line hand-off in a format this
    repository has never committed, corroborated by a `wc -l` in the same turn, while the real file was
    120 lines and byte-identical to `HEAD:NEXT.md`. Its invented rows ("#419, #424 and #427 have merged")
    went to the branch at `569ec56:NEXT.md:17` before a type test caught them; `9aa0ed4` corrects it.
    Instruments before any overwrite: `git show HEAD:NEXT.md`, then `git diff --quiet HEAD -- NEXT.md`,
    `wc -c`, `sha256sum`, and `grep -c '<marker from the read>'`. Same class as #1180, arriving on the
    read side. The type test #2027 asks for is `gh pr list --head <branch> --state all --json
    number,state`, and this tick ran both reads: it answers `410 OPEN` at `f2ca7e1`, and
    `gh pr view 410 --json ...,headRefOid` answered `f2ca7e1`/`APPROVED`/`CONFLICTING`/`DIRTY` — the read
    the checkpoint commit message quotes.
12. **`make verify` reads RED for any shell that exports its own dispatch env, and it is `main`'s defect
    (#425, still open).** This tick's shell exports six `FACTORY_*` vars including
    `FACTORY_TICK_UNIT=conflict:410`, so the head's verdict was read as CI runs it:
    `env -u FACTORY_LOG -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH make verify`, and that sanitization
    is disclosed wherever the verdict is quoted, not hidden. The two legs that trip are `a bare run
    journals nothing` and `control: one note can suppress the other`; the leak is the journalling guard at
    `factory/next-decision-id.sh:546` inheriting the caller's unit into a fixture's "bare run". Do not
    repair it by weakening either leg. Still unrepaired on this merged tree, **re-measured**:
    `grep -c 'env -u FACTORY_TICK_UNIT' factory/selftest.sh` answers 0, and the two legs' fixture arms are
    the coordinates the `issue-346` unit pinned at `factory/selftest.sh:15674` and
    `factory/selftest.sh:18570` (+461 on the tree it measured, both re-opened here).

   Their instance, carried: the `issue-355` unit found **both** proposed causes unsupported on its
   own tree — the carried `FACTORY_*`-inheritance cause was not reproduced there, and neither was
   the review's substitute — so the question stays open even though this branch measured a real
   RED on its own shell. Do not close #425 on this branch's measurement alone.
13. **State a census number with the stage it belongs to.** Two hand-offs now carry this lesson: the
    third sync's checkpoint message said "eight fresh entries" where six measured (`ed1954e`, an empty
    commit that cannot be re-worded), and the fourth's merge message stated the pre-entry blob's totals as
    the shipped blob's. This unit's numbers are labelled the same way they are in `H-0225`: `DECISIONS.md`
    9397+101+2576=12074 is the **union of the two parents**, and the shipped blob is 12083 lines with 217
    headings because `H-0225`'s own 9 lines ride the same commit.
14. **A claim about coverage comes from the legs and their asserted substrings, never from a comment
    about redundancy; a claim about *why* something was logged needs the clock of what it is compared
    against.** Both halves are the `issue-334` unit's withdrawn accusation about `factory_tree_dirt` (the
    detector does probe a conflicted tree — `factory/selftest.sh:725` and `:726`, `mm_repo_new`,
    `mm_leg 'the detector names a mid-merge tree'` — and `ORIG_HEAD`'s mtime is free). Full narrative in
    `git log -p NEXT.md` at `569ec56`/`9aa0ed4`; the rule is what travels.
15. **A control tree must contain the legs it controls.** Ancestry is not content: `d3d8782` carries
    `569ec56` in its history and zero `dpn_leg` legs. Grep the control tree for the fixture by name before
    any differential run against it.
16. **`reap_leg_live` refuses a hold that is legitimately zero** (carried from `issue-340` through
    `conflict:405`; coordinate re-measured in item 10). A `oneshot` killed at its deadline writes its
    terminal lines in the same instant, so the hold it measures IS zero and the leg pins `deadline`-with-0
    and `clean`-with-0 as one refusal. Repair: allow `deadline` with hold 0 when the work line and the
    terminal line belong to the same activation; keep the refusal on `clean`.
17. **New, and this branch's own:** the census has never run with the prune arm live, and its legs only
    ever plant fixture repositories. The 16-row live preview above is the only read against real state,
    and it was taken with `DRY_RUN=1`. A unit that wants the prune exercised for real should watch the
    next supervisor pass's journal for `WORKTREE-PRUNED`/`WORKTREE-PRUNE-FAILED` rather than aiming the
    function at someone else's tree.
18. **New:** #348's report names trees that are *another unit's live scratch* (the three
    `t328/adv/n*/wt`, `s406/wt-merge`). That is the intended behaviour — reported, never removed — but it
    means the line count in a supervisor pass is a count of other people's work, not a to-do list. Anyone
    tempted to act on a `WORKTREE-ORPHAN` row reads that tree's owner first.
19. **`make verify` never *applies* the mutant sets — the apply-and-compile half lives only in
    `make check-mutations`, which CI runs as `mutation sets` — and a base sync is exactly what
    stalenesses them.** `Makefile:48` "kept OUT of verify for the opposite reason" states the split as a
    cost decision: the checker compiles the tree once per mutant and pays minutes. Read the split
    narrowly, because the set files are not absent from `verify`: its `==> script and set-file encoding
    guards` step (`Makefile:116`) runs `scripts/check-scripts.py`, whose own docstring calls that file
    "the toolchain-free half of check-mutations.py" and whose pass opens every file under
    `scripts/mutations/` for its bytes. Measured in a `git archive` copy of `13afad2`: one appended
    `0xff` byte in `scripts/mutations/version.json` stops `make verify` at that step with
    `1 set-file encoding problem(s)` (rc 2), while `check-mutations.py --self-test` stays green at 99
    rules over the same bytes. So what a green local run cannot see is a stale **anchor**, not a bad
    byte — and a sync whose whole content is moved code lines is exactly what moves a mutant patch off
    its anchor, so a sync unit runs `make check-mutations` before pushing rather than letting CI find
    it. Measured at head `e8ab8b9`: the local run answers `all 847 mutants apply and compile`, with its
    own caveat printed beside it — `this does not run the suite, so a mutant that survives every test is
    invisible here (make mutate)` — and CI's `mutation sets` job on that head ran 20:57:16Z→21:13:35Z,
    16m19s, success; the same job at `13afad2` ran 21:15:24Z→21:27:51Z, 12m27s, success. Two mechanics
    worth knowing before you start it: it applies each mutant to the **working tree** and restores
    between runs, so `git status` reads one to three dirty files while it runs and nothing may be
    committed during it (the same hazard #2215 names for the negative-control helper). What it prints is
    two different things, and item 14 of this file is the reason to keep them apart: a **per-set tally**,
    one line per set file (`scripts/check-mutations.py:1855`) — 13 files at this head, from
    `version.json`'s 2 to `web.json`'s 292 — and one closing **summary**, `summary_line()`
    (`scripts/check-mutations.py:553`), whose `all 847` is that tally's sum. Neither is the number any
    `make verify` line reports, because verify's set-file line counts *files*, not mutants (`0 problems
    in 10 tools and 13 set files`); quoting one as the other is how a set count gets inflated in prose.
20. **A base sync is owed again the moment this one lands, and the whole open queue is in that state.**
    This tick's merge took `main` `5aaa9a7`; the queue read above shows all four open pull requests
    `CONFLICTING`/`DIRTY` against that tip, so the queue is four conflict ticks, not one. Do not carry
    any of these numbers: re-measure `git merge-tree --write-tree HEAD origin/main` after a fresh fetch
    and quote its exit code. Whoever takes the next sync of *this* branch owes `make check-mutations`
    before the push for the reason item 19 states, and owes the added-line census on
    `factory/selftest.sh` in particular, because the anchor at base line 20590 is now the place two
    families of fixture sections both append at (item 22).
21. **A stale count in a Makefile comment, found while verifying item 19 and deliberately not repaired
    here.** `Makefile:74` "all 773 rows checked" prices a claim that is still true at this head — parsing
    all 13 set files, 0 of the 847 mutants name `scripts/` in their `file`, `old` or `new` field — but 773
    is how many rows the sets held when that sentence was written, not how many they hold now. That is the
    family the open issue about prose figures stated "at this head" with no gate able to read them
    describes, and it is left for the unit that owns the file, because a Makefile line moves decision-log
    citations this round does not own.

22. **The citation gate reads rc 0 for the whole-side order that deletes a parent's delivery, and no
    leg runs the census that sees it.** Measured this tick in two shared clones: taking `origin/main`
    for the four conflicted files refuses at rc 1 with 20 named drifted citations, while taking this
    branch's side reads rc 0 — 288 entries, 750 citations, every anchor open — because a self-consistent
    log has nothing to complain about, and that same order deletes 599 digit-normalized lines of main's
    work -- 84 `factory/DECISIONS.md`, 244 `factory/selftest.sh`, 3 `factory/factory.sh`, 268 `NEXT.md` --
    plus three of its decision entries. The only instrument that sees it is the added-line census
    run by hand against both parents. `H-0217`'s parent-relative instrument (#381) is the home for it: a
    gate leg that compares a merge result against BOTH parent blobs, not only the log's own anchors.
    Item 1 above is the same instrument's other half and #381 owns both. The `issue-346` unit measured the
    complementary arm, and the two together are the specification a leg needs: the gate **does** refuse a
    resolved-but-unrepaired log -- re-run in a scratch tree from the conflicted backup it refused at rc 1
    naming exactly 20 drifted citations -- and reads rc 0 on the shipped bytes; and 7 of those 20 refusals
    print two, three or four candidate lines, three of them the shared phrase `our two entries at`, which
    sits on four rows of the log. So a gate leg needs the parent-relative row-identity step to repair, and
    the added-line census to notice the order that never raised a hand.
23. **Seven `## H-` headings in `factory/DECISIONS.md` have no blank line above them, so they are prose
    to a renderer — carried from the `issue-346` hand-off and re-measured on this merged tree.** Rows
    2315, 3737, 4907, 6936, 8670, 8998 and 9015, the same seven main measured; 8 in base and 8 in each
    parent, the eighth being the `H-0201` junction that main fixed and this merge re-took under
    `H-0200`. `scripts/check-decisions.py` reads raw lines and cannot see the defect. A fix edits seven
    other units' rows and would cascade pointers of its own, which is why this unit left it.
24. **A sibling branch in flight burns a decision id that `origin/main` cannot see — re-measured
    twice now.** `H-0225` and `H-0227` sat on `refs/heads/issue-348` while `main` had neither,
    which is why the `issue-346` sync took `H-0226`; this tick read the allocator three times and
    it answered `H-0228` on all three -- `REFRESH` 30 s before the merge, `REFRESH-BLIND` at 424 s
    mid-merge, `REFRESH` 0 s after `git fetch --prune origin` -- and **each read journalled its own
    `DECISION-ID H-0228` line, the blind one included**, so a stale read is not inert: it stamps
    the journal as though it were a verdict. Its own advisory is the rule to follow -- "so H-0228
    is free only as far as this clone can see. Refresh, then re-read before the entry is committed"
    -- so the read an entry rests on is the post-fetch one. A unit that guesses the next number, or
    that trusts a blind read, collides with a sibling.

   Their id-gap census, carried and **re-measured on this merged tree**: 224 `## H-` rows,
   `H-0001`..`H-0229`, missing `H-0031`, `H-0032`, `H-0057`, `H-0122`, `H-0203`. `H-0225` is no
   longer a gap — this branch carried it, so the merge resolved half of their finding — and `H-0203`
   is the only recent one: it has a `## H-0203` heading on both `refs/heads/issue-361` and
   `refs/remotes/origin/issue-361`, whose tip is now `350e688`, not the `63bcf84` they measured, so
   the branch has moved since their read. The other four are older rows named in prose (`H-0057`
   fourteen times) that never had a heading. Both facts still show the allocator's blind half in
   concrete form: a ref-held id is invisible to a clone that has not refreshed.
25. **#416 aims at the main-checkout restore arm and this unit did not re-run its measurement** (carried
    from the `issue-346` hand-off). The restore arm restores a tracked-and-missing file every
    activation, so if the tool that deletes `.cortexkit/.gitignore` runs again each time, the pass
    rewrites it each time — churn, not repair. Read #416 before treating `MAIN-CHECKOUT-RESTORED` as a
    clean verdict.
26. **A hand-off can cite a section that no ref ever held, and no leg sees it — re-measured on this
    merged tree** (carried from the `issue-346` hand-off). Its item 12 points at `docs/factory.md`,
    *What a conflict-resolution commit is allowed to contain*: `grep -rn 'conflict-resolution commit'
    docs/` answers **rc 1, no hits** and `git log --all -S 'allowed to contain' -- docs/factory.md`
    answers **0 lines**, so the section never existed anywhere — not a rename. Mechanism:
    `scripts/check-next-md.sh:182` `for rel in NEXT.md .opencode/skills/factory/SKILL.md AGENTS.md; do`
    (**re-measured**) tests whether a **path** is missing; a path that exists with a phantom heading
    inside it passes. The carried rule's substance is real; its in-tree support is the AGENTS.md citation
    discipline, not that title. Either write the section or re-point the sentence — do not carry the
    coordinate on.
27. **A control test can be vacuous in this family and say nothing** (carried from the `issue-346`
    hand-off). A mutant built from a tree that lacks the fixture being controlled reads green for the
    wrong reason — the general form of item 15. This tick's guard was ordering: run the union first,
    then the mutants, then check that the mutant actually contains the leg it claims to control.
28. **`make verify` reads RED on a resolved-but-unstaged merge, and the reason it prints is false.**
    Measured this tick: with the four conflicted files resolved in the working tree and not yet staged,
    `factory/selftest.sh`'s `the timer's scripts are executable` leg refused with
    `not 100755 in the index: factory.sh(100755 100755 100755) selftest.sh(...)`, while
    `git ls-files -s` shows every stage entry of both files at 100755. Mechanism:
    `factory/selftest.sh:17917` `index_exec_problems() { # <repo> <name>... -> the names git does not
    hold at 100755` collects one mode per **index entry**, and an unmerged path has three (stages 1/2/3),
    so `factory/selftest.sh:17921` `[ "$mode" = "100755" ] || bad="$bad $f(${mode:-untracked})"` compares
    a three-line string and refuses a mode that is correct. Every conflict tick meets this before it can
    stage, and the refusal names no stage, so it reads like a real permissions defect. Repair shape:
    dedupe the collected modes and refuse only a distinct value that is not 100755, or skip paths git
    reports unmerged and say which were skipped. This unit changed no leg -- the workaround is to stage
    the resolutions and re-run, which is what the verdict quoted in the pull-request body was taken on.

29. **A repair helper that re-reads its own path inside `open(path, "w")` truncates the log.**
   Measured here: the first version did exactly that and both decision logs were written down to one
   line. Nothing was lost only because the union had been staged first, so the index blob was a whole
   restore point (`git checkout-index -f -- <log>` returned both byte-identically). No leg covers it.
   Rule to carry: stage the resolution, then edit; and read once, write once.

   This unit kept both restore points the rule asks for: the spliced log was `git add`ed
   before any later pass edited it, and a `cp` backup was taken before the pointer repair ran,
   so the census in item 35 had a whole pre-repair log to compare against. The repair pass
   itself reads once and writes once, from an in-memory list.

30. **Gate-blind pointers are empty at this head, not by design.** All 34 citations of
   `factory/DECISIONS.md` happened to be anchored. The next bare `path:line` under the splice moves
   invisibly, and 539 bare pointers across the two logs are already outside the checker's reach. #428
   and #381 own that class.

   **Re-measured on this merged tree, and the premise no longer holds:** 51 citations now aim
   at `factory/DECISIONS.md` — 31 anchored, 11 bare and non-inheriting, 9 inheriting their file
   or ranged. That is 20 gate-blind pointers into the very file this family splices, not an
   empty set, and item 35 is the count of what that blindness cost at this head.

31. **`origin/main`'s `DECISIONS.md` at `5aaa9a7` ends without a final newline** (**re-measured**: last
   byte `.`), so the next EOF append on any branch lands against that line; this merge happened to
   restore the newline because ours' blob ended with one. Nothing in the tree requires a log to end
   with a newline, so nothing stops the next drop.

   **Re-measured here:** both logs end with a newline on this merged tree (`tail -c1` reads
   `\n` at the end of `factory/DECISIONS.md` and of `DECISIONS.md`), because this branch's blobs
   ended with one. That is luck, not a rule — nothing in the tree requires it yet, so the
   next EOF append still lands against whatever the last unit's editor happened to do.

32. #355's own claims are untested against main's `serve`-stop rewrite: `D-0085`'s single-clock join
    and `H-0202`'s shape-guard were measured on this branch's own head. The gate is green over the
    merged tree, which is the only new evidence.

33. Two open branches still re-conflict on these same two logs at every merge (#428, #381): this
    sync's whole conflict surface is the two decision-log tails and nothing else. Do not quote a
    count of "syncs this hour" for it — a review challenged the phrase and no timestamped census of
    merge units exists in this tree to back any such number.

34. **Two reviews on this pull request, at 14:33:30Z and 14:47:41Z, name artifacts this repository has never contained, and every one of their load-bearing claims was checked before anything was changed here.** Absent across all refs (`git log --all` finds 0 commits adding them): the two python test files the 14:33 review names, test_all_day_boundary and
       test_doctor_schedule_window, both said to live under the testing tree, plus the symbols `allDayNotStarted` and `stillLocked`, the report strings `all day, not started` / `still ends at` / `still locked until`, and any `test_*.py` under `testing/` (the tree holds `README.md`, `capture/`, `e2e/`), so `python3 -m unittest discover -s testing` collects 0 tests, not 34. The line they cite, `cmd/plock/doctor_checks.go:458`, is `if !a.InWindow {` here and `\t\t\tcontinue` at `4fbb051`; `doctor.go:141` is the `--try`/`--json` refusal, and the only other clock reads in that file are the report stamp at 155 and the TLS check at 186, neither of which evaluates a schedule. Two sentences quoted as this body's have never been in this body. Commits `d0c94d4` and `4118646` do not exist here. What the reviews asked for already ships on this branch: the fixture says `allDay` with both stamps at `00:00:00Z` and `scripts/check-fixture-window.sh` refuses the `00:00`/`23:59` pair (`4fbb051`), and the guard runs at `Makefile:152`, BEFORE vet/build/race. If a future unit is told to fix the all-day union, ask for the ref first — the second review's own instrument confirmed this sync independently (clean merge, ids unique and ascending, both gates rc 0, its full run 3365 passed 0 failed), so the reviewer can read this tree; it is the findings, not the tree, that are elsewhere.
=======
Forty rows. Rows 3–8 and 38–40 are this unit's own. Rows 10–37 are the carried list, in the `issue-355`
file's order, condensed but not dropped — all 31 of its rows are accounted for: 28 of them land in
rows 10–37, its row 25 (a push spends the approval) is re-instantiated for this pull request as row 9,
and its rows 7 and 26 (the dispatch-environment question, which it called unreproduced) are answered
by rows 1 and 2 with the run it asked for rather than carried as an open question.

1. **#425's fixture defect is reproduced, and unfixed.** With the tick's own six `FACTORY_*` names
   inherited, `bash factory/selftest.sh` reads 2 legs red — `control: one note can suppress the other`
   and `a bare run journals nothing` — at `origin/main` `db79d41` **and** at this head, and green
   (774 passed, 0 failed, zero `FAIL` lines) with the six names unset. Mechanism visible in the output:
   `dpn_alloc_run`'s bare arm (`-`) forwards `FACTORY_LOG` and nothing else, so the inherited
   `FACTORY_TICK_UNIT` survives and the plant-free run journals `unit=address_review:414`. The fix
   belongs to #425: clear the attribution names in the bare arms and census every other bare arm.
2. **The carried claim "`make verify` reads RED for a tick that exports its dispatch env" is false as
   stated, and so is the review's substitute cause.** Measured here: `make verify` with all six names
   intact read green (`683 passed, 0 failed`, `verify: OK`) at `fec929f`; the two reds above are the
   real shape, and they are pre-existing. The review's cause names `FACTORY_STATE_DIR` and
   `factory_supervisor_state_file`, neither of which is in this tree (**re-measured**: `grep -rln
   FACTORY_STATE_DIR` returns 0 files) — do not extend any sanitization list from either theory.
3. **One leg flaked once and was never named.** The first `make verify` at `fec929f` reported
   `682 passed, 1 failed` while the new leg printed `ok`; the same tree under output capture and two
   later full runs reported 0 failures. The FAIL line was never captured, so the leg is unidentified.
   Anyone who sees a single-leg red inside `make verify` that standalone does not reproduce should
   capture to a file (`make verify > log 2>&1`) before re-running.
4. **A leg reads the index, so running the suite mid-merge reddens it for the wrong reason.**
   `the timer's scripts are executable` reads `git ls-files -s`, and a conflicted path carries three
   stage rows, so the leg printed `not 100755 in the index: selftest.sh(100755 100755 100755)`. Rule:
   `git add` the resolutions before any gate run. A leg whose verdict depends on merge stage state
   would be better served by reading the working tree's modes plus a deliberate "a conflicted index is
   reported" control; nothing enforces that today.
5. **The suite's tally does not count every line it prints.** **Re-measured on three runs:** 822
   printed verdict lines against 774 counted at this head clean, 822 against 775 with the env intact,
   821 against 774 at `main`. The delta is control lines that print `ok` without incrementing. No leg
   is missing — the label sets are identical across runs — but a reader who compares tallies across
   environments will think a leg appeared or vanished. Pin the tally, or count printed labels.
6. **`make verify` at `67c05e3` with the env unset is not yet run.** Run it before calling the head
   verified; quote what it printed, not what it should have said.
7. **The journal is still polluted, and this unit added to it while proving so.** The 604 `LOG-MOVED`
   lines the entry counts are still there, and the control run at `main` appended three more
   (9458→9461, timestamped 01:57:01Z/01:57:03Z, naming that run's own deleted `/tmp` fixture root),
   because unpatched trees still do the write. Tidying the file is the operator's call — it is the
   operator's record, and truncation is a deletion.
8. **The reviewer re-ask is owed and is not a unit's verb.** `reviewRequests` is empty on #414 at this
   head, so the ask has not gone out since the push; the poke is the supervisor's (`factory_request_review`
   in `factory/factory.sh`, addressed to `FACTORY_REVIEWER_TEAM`), and `gh pr edit --add-reviewer` exits
   1 on this account's retired `projectCards` field. This unit wrote nothing to GitHub beyond its own
   branch and pull-request text.
9. **A push spends the approval, and only a read-back says so.** #414 read `CHANGES_REQUESTED` with
   `reviewRequests: []` before this push; after it, read
   `gh pr view 414 --json reviewDecision,reviewRequests,mergeable,mergeStateStatus,headRefObject` and
   quote the answer.
10. **A repair helper that re-reads its own path inside `open(path, "w")` truncates the log.** A
    previous unit did that to both decision logs and survived only because the union was staged first.
    Rule to carry: stage the resolution, then edit; read once, write once; restore with `cp` or
    `git checkout-index -f`, never `git checkout -- <file>` with your own edits uncommitted (#2215).
11. **The instrument that repairs merge-moved pointers still has no gate leg** (#381 owns the price).
    `scripts/check-decisions.py` refuses drifted *anchored* citations but only locates them, so a repair
    must resolve by parent-blob row identity. This unit's five re-stamps were done by hand, opened one
    by one on the merged tree.
12. **Gate-blind pointers are empty at this head by luck, not design**: 539 bare pointers across the
    two logs are outside the checker, and the next bare `path:line` under a splice moves invisibly
    (#428, #381).
13. **A log can lose its final newline and nothing stops it.** Both parents of `67c05e3` ended
    `factory/DECISIONS.md` with `0a`; my splice dropped it and the merge restored it (**re-measured**:
    last byte `0a` here; `DECISIONS.md` also ends `0a`). No leg checks a log's last byte.
14. **Seven `## H-` headings in `factory/DECISIONS.md` have no blank line above them** — rows 2315,
    3737, 4907, 6936, 8670, 8998, 9015, so they render as prose. **Re-measured on this merged tree:
    exactly 7, the same rows, none from this splice.** A fix edits seven other units' rows and cascades
    pointers, which is why it stays.
15. **A tick's pre-flight fetch is unbudgeted** (#419): a fetch once hit the tool's 120 s ceiling and
    returned rc 0 on retry having moved no ref. A fast fetch is not evidence the ceiling was wrong.
16. `H-0188` is owed a human answer and is the only thing that bounds the log footprint (rotation and
    truncation are both deletions of the operator's records — a reserved class). Read the escalation
    comment on #334 before touching the footprint function again.
17. **Nothing reads whether a hand-off is TRUE**: `scripts/check-next-md.sh` reads the tree and never
    the API, so a well-formed hand-off about finished work passes.
18. **The phantom-path leg reads three files, not every file** (`NEXT.md`, the skill, `AGENTS.md`), and
    four named paths are deliberately declined as true sentences about refused or generated paths.
19. **A dropped owed line is still uncaught** — no check remembers the last hand-off; the measured
    instance is `#296`, in and out across two unit overwrites, not a merge.
20. **Bare pointers are the debt**: repair them with a quoted anchor from the named line (`H-0148`'s
    shape), and take `H-0169`'s three rows first because its own text makes the drift a defect.
21. A checkpoint commit message once said "eight fresh entries" where the merge measured six;
    `ed1954e` is empty and cannot be re-worded without a rewrite, which is denied here.
22. **A tool read can return a file that is not on disk.** Instruments before any overwrite:
    `git diff --quiet HEAD -- <file>`, `wc -c`, `sha256sum`. Same class as #1180, on the read side.
    This unit's own read before overwriting `NEXT.md` is recorded in the header above.
23. **Census numbers belong to a stage, not a commit** — say which side of the entry they were taken on.
24. **Five claims one unit made about its own work did not survive re-derivation**; the `TREE-CLEAN
    … cause=never-dirty` accusation was withdrawn and its substitute was also false. A coverage claim
    comes from legs and their asserted substrings, never from a redundancy comment.
25. **A control tree must contain the legs it controls** — grep the control tree for the fixture by
    name before trusting a green control run. (This unit's control at `db79d41` was checked the other
    way: the *absent* leg was expected absent, and its 2 FAILs were matched by name, not by count.)
26. `reap_leg_live` refuses a hold that is legitimately zero: a `oneshot` killed at its deadline writes
    its terminal lines in one instant (carried coordinate in `factory/selftest.sh`, **not re-measured**
    here; the function is at 18536 **re-measured**).
27. **A sibling in flight burns an id `origin/main` does not show**: `H-0225` (`refs/heads/issue-348`)
    and `H-0203`. Re-run `factory/next-decision-id.sh` after a fresh fetch and read its `REFRESH` /
    `REFRESH-BLIND` note, never a guessed number. This unit's `H-0232` is the concrete case: the review
    proposed `H-0208`, which `main` had already published.
28. **This unit did not re-derive any of `main`'s fresh entries' measurements**, including the 126-line
    reseating cascade and the ambiguity count that came with it.
29. #416 aims at `H-0197`'s shipped function and was not re-run: the main-checkout restore arm rewrites
    `.cortexkit/.gitignore` every activation if the tool that owns it deletes it again.
30. **A hand-off can cite a phantom *heading* inside a real file and the phantom-*path* leg cannot see
    it.** Substance carried: an unanchored-pointer sweep belongs on a branch that is not also resolving
    a conflict.
31. **A control test can be vacuous and say nothing** — run both refused splice orders, not just the
    union.
32. Carried from the `issue-325` unit, none re-measured here: the deleted-call hole (removing
    `_rule_probes_are_live(...) from self_test()` is still green — `D-0076`'s class, and `D-0081` said
    the closure did NOT ship); the switched-off derivation (deleting the PROBE-prefix trip count loses
    the verdict's tail on battery-only trips — a recorded trade); and #325 stays open until its own test
    is met on the merged tree.
33. **Three non-blocking review items on the hand-off gate** remain true of the shipped checker: a bare
    `-` bullet slips the empty-marker leg; the scanned-file list is unpinned, so a future PR could
    narrow it with the suite green; and the shape leg early-returns after its first refusal, so a
    hand-off with two defects reports one per run (this unit met that behaviour, it did not just read
    about it).
34. **#355's own claims are untested against `main`'s `serve`-stop rewrite**: the single-clock doctor
    join and the shape guard were measured on their own branch. The suite green over the merged tree is
    the only new evidence.
35. **Two open branches still re-conflict on these same two logs at every merge** (#428, #381): the
    conflict surface here was again exactly the two decision-log tails. Do not quote a count of "syncs
    this hour" — a review challenged the phrase and no timestamped census exists.
36. The merged id sequence still shows `H-0203` and `H-0225` as gaps and both are explained by refs, not
    lost entries; a clone that has not fetched `issue-348`/`issue-361` sees two unexplained gaps. That
    is the allocator's `REFRESH-BLIND` risk in concrete form.
37. **Two reviews on #411 named artifacts this repository has never contained** (phantom python test
    files under the testing tree, symbols and report strings no ref holds, commits unknown to this
    clone) and every load-bearing claim was checked before anything was changed there. Check the
    artifact exists before acting on a review that names one.
38. **`git log --grep='Decision: H-0204'` no longer finds this fixture's work.** `0924bff` keeps
    `Decision: H-0204` in its message and `2af486e` keeps `pre-H-0204` in its subject — rewriting a
    pushed branch is the denied force-push — and `main`'s own `H-0204` is a different decision (a base
    sync erratum). The mapping is in `H-0232`'s `Id:` line and the merge commit alone.
39. **Isolation is asserted over writes, not over every read.** The leg guards the dispatch path; the
    other ask sites are not census-enforced, and the direct `journalctl --user -n 1` probe in
    `reap_leg_live` names no unit at all (**re-measured**: it is the only direct `journalctl` call in
    `factory/selftest.sh` that asks without `-u` — every named-unit ask comes from the shipped code the
    fixtures invoke, not from the script).
40. **The entry's measured counts are stamped, not live**: "6 dispatch asks", "604 lines out of 7006",
    "26 pointers into `factory/common.sh`", "683 passed" belong to the tree they were taken on. The
    merged tree's equivalent numbers are in this file's header and in the merge commit message.
>>>>>>> origin/main

35. **A bare pointer into a file the merge shifted moves invisibly; a census against the
    base blob counts them.** Measured on these bytes: 382 bare `path:line` citations whose carrying
    physical row is verbatim at `5aaa9a7` — so the number written is base's number — and 369 of them
    still land on the same row with digits folded. **4 do not**, all aimed at `factory/common.sh`
    because main grew it: `H-0099`'s `:1607`, `H-0107`'s `:1649` and `:1607`, `H-0148`'s `:2614`. Two
    placed by unique row identity and were repaired (`:1649`→`:1820`, `:2614`→`:2785`); two are
    unplaceable, because base's row there folds to a bare `#` and the merged `factory/common.sh`
    holds 189 copies, so no identity method can choose and they stay wrong — a reader following
    `H-0099`'s `common.sh:1607` lands on `dirt_rc=`, not on the line the entry means. The method is
    a python pass comparing `git show <base>:<file>` with the working file, digits folded, scoped to
    citations whose carrying row is verbatim at the base blob. It needs no anchor, which is exactly
    why the anchor rule cannot do it, and it is cheap: 382 rows in a second. A leg that runs it on
    every merge is owed next to item 5's; until then this is a floor, because a bare citation whose
    carrying row either parent edited is excluded here as provenance-unclear (5 such rows at this
    head before the repairs, 8 after, since re-pointing a number makes its carrying row newer than
    base).

## Non-blocking review items carried forward (PR #402's review at 2026-11-15T21:57:01Z on head `5408b41`; the reviewer marked all three NOT merge blockers; #402 merged 06:32Z and none of the three has been taken)

1. **A bare `-` bullet slips the empty-marker leg.** `scripts/check-next-md.sh` requires a space or tab
   after the marker, so a lone `-` line matches neither branch, and the fixture plants `- ` *with* the
   space. Measured by the reviewer: rc 0 for a shipped bare-dash bullet. **Re-measured on this merged
   tree, still open:** the pattern is `scripts/check-next-md.sh:159`
   `if (line ~ /^[ \t]*[-*][ \t]/ || line ~`, and the only empty-marker fixture writes the marker with a
   space (`scripts/check-next-md.sh:376`). Repair: widen the pattern and add a bare-dash fixture.
2. **The scanned-file list is unpinned.** The phantom-path leg reads the hand-off, the skill and
   `AGENTS.md`, but every fixture plants only in the hand-off — a future PR could narrow the list with
   the suite green. **Re-measured:** the list is `scripts/check-next-md.sh:182`
   `for rel in NEXT.md .opencode/skills/factory/SKILL.md AGENTS.md; do` and the sole phantom fixture
   appends to `$SELFTEST_BOX/NEXT.md` at `scripts/check-next-md.sh:381`. Repair: one fixture that plants
   in `AGENTS.md`. Item 26 of the owed list is the same gap aimed at a section title rather than a path.
3. **The shape leg early-returns after its first refusal**, so a hand-off with two shape defects reports
   one per run. **Re-measured:** both legs end their refusal block with
   `scripts/check-next-md.sh:172` `		return 0` and the same at the phantom leg's close. Accepted as a
   first cut; recorded so the next unit does not mistake the behaviour for a bug.

## Wording ledger for `origin/main`'s hand-off (`H-0229`)

The added-line census reports a *wording* ledger, not a fact ledger: where two hand-offs state one
rule in different words, the union carries one wording and the census calls the other lost. So the
mapping is stated per item rather than inferred from a line count. Their 31 owed items, compared by
sentence against this file's 28 owed items, its 3 non-blocking items and its "did not deliver" list:

| their item | where it went |
|---|---|
| 1 | **new**, item 29 (with this unit's restore-point note appended) |
| 2 | already here — item 5 already carries `H-0217`'s instrument having no gate leg |
| 3 | **new**, item 30, with this unit's re-measured count appended (20 gate-blind, not empty) |
| 4 | **new**, item 31, with this unit's re-measured instance appended (both logs end in `\n` now) |
| 5 | item 23 |
| 6 | item 6, with their re-measured 120 s instance appended inside it |
| 7 | item 12 (the #425 dispatch-env defect) |
| 8 | item 1 |
| 9 | item 2 |
| 10 | item 3 |
| 11 | item 4 |
| 12 | item 5 |
| 13 | item 13 |
| 14 | item 11 |
| 15 | item 13 (this file's item 13 states both halves of their 13 and 15) |
| 16 | item 14 |
| 17 | item 15 |
| 18 | item 16 |
| 19 | item 24 |
| 20 | the "did not deliver" bullet |
| 21 | item 25 |
| 22 | item 26 |
| 23 | item 27 |
| 24 | item 8 |
| 25 | item 9 |
| 26 | appended inside item 12 as their instance, because their finding is that neither cause holds |
| 27 | this file's non-blocking section, items 1, 2 and 3 |
| 28 | **new**, item 32 |
| 29 | **new**, item 33 |
| 30 | appended inside item 24 with this unit's re-measurement (the gap list, and `350e688`) |
| 31 | **new**, item 34 |

Their "What this unit shipped" and "did not deliver" sections are the `issue-355` unit's narrative of
its own merge and stay on the branch whose blob carries it, per the rule below; the durable fact in
them — that #355's claims are untested against main's `serve`-stop rewrite — is item 32. This file's
own previous tick lost the same treatment in the other direction and says so here: its ship section
described the fourth sync, and that sync's numbers — seventeen repaired citations, the
`--ours`/`--theirs` asymmetry, the 20589/20590 junction, the twelve-named/five-withheld refusal and
its seven ambiguous rows — now live in `H-0228`'s entry in `factory/DECISIONS.md` rather than as a
line here, because a shipped sync's narrative belongs to its decision row. What survived the re-cut
verbatim: the `NEXT.md`-overwrite hazard, the feature bullets for #348, the census's first live run,
the non-blocking section, and items 1–28 in full.

## Hard rules for whoever picks this up

- Checkpoint before the judgement call, then one effect commit carrying the `Decision:` trailer — and
  `factory/next-decision-id.sh factory/DECISIONS.md` re-run after a fresh `git fetch` before taking an
<<<<<<< HEAD
  id. Both answers get journalled (`REFRESH-BLIND`, then `REFRESH`); a blind answer must not be the one
  you use, and a gap the allocator skips stays the allocator's to skip. **Except on a branch whose base
  predates #407:** the journalling arm is not in that tree — `git show f2ca7e1:factory/next-decision-id.sh
  | grep -c 'DECISION-ID'` answers 0, and `grep -rh 'unit=conflict:410'` over `$FACTORY_LOG` yields zero
  `DECISION-ID` lines for this tick — so on such a branch the read survives only in the tick transcript
  (`/home/rodney/prj/parental-lockout/factory/log/20261116T204146Z.conflict:410.log:252`) and quoting the transcript line is the honest
  provenance, not an invented journal line. The merged tree carries the arm.
- `Chose:` must quote an option **verbatim** or `check-decisions.py` refuses the entry — re-measured at
  this tick: `H-0225`'s paraphrased `Chose:` cost exactly one gate run. And an option line must not
  contain `|`, because the checker splits `Options:` on it.
- Every `path:line` you write needs its quoted anchor **on the same physical line**, and only at the new
  coordinate, or `POINTER_DEBT` rises and the gate refuses. Verified at this head: five anchored
  citations added, 741 read, 546 owing an anchor, 0 unopenable.
- A decision-log union is keyed by id and mechanical: splice the ascending union, then prove it — numstat
  against each parent blob, the added-lines census, the marker count, the additive line census on every
  auto-merged file (`common.sh` 3181+171+1093=4445, `selftest.sh` 16322+219+4285=20826, `factory.sh`
  1683+11+153=1847, `docs/factory.md` 2128+0+150=2278, `AGENTS.md` 72+6+0=78), one wrong order actually
  run so the refusal is measured, and a parent-relative citation census for the drift the gate cannot
  read. Check first whether the fresh ids **interleave**: if they do, both whole-side orders are refused
  and the union splits one side's tail. Run **both** orders and read the added-line census afterwards,
  because the gate refuses only one of them (item 22). Where both sides appended at the same anchor,
  check whether the diff aligned a shared closer as context before deleting the markers, and check
  whether the base already had a defect at the junction that one parent fixed — keep the fix, do not
  re-point the pointer it protects. Check a shared entry's digit rows by opening its pointers on each
  parent: the newer side wins, and the sweep re-moves it anyway.
- Restore mutants with `cp` from a backup, never `git checkout --` (#2215), and **stage the resolved
  logs before running any script over them**, so the index blob is a whole restore point: a repair
  helper that re-reads its own path inside `open(path, "w")` truncated both decision logs to one
  line on `main` (item 29). Restore a log the same way — `cp` from a backup or
  `git checkout-index -f --` with the path explicit — never `git checkout -- <file>` while your own
  edits are uncommitted. Run probes on
  `git archive` copies or files under `/tmp/opencode`, never the gated tree. `rm -rf` is refused here, so
  use fresh unique directory names.
- Run the gate as CI runs it: `env -u FACTORY_LOG -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH make
  verify` until #425 is repaired, and say so wherever the verdict is quoted.
- **A base sync also runs `make check-mutations` before it pushes.** `verify` never *applies* the mutant
  sets — `Makefile:48` "kept OUT of verify for the opposite reason" states that as a cost decision, and
  verify's `check-scripts.py` step reads their bytes for encoding and nothing more (measured: one
  non-UTF-8 byte appended to a set file stops `make verify` at `==> script and set-file encoding
  guards`, rc 2) — so an anchor a sync moved off is caught only by `make check-mutations`, which CI runs
  as `mutation sets`, and the sync can read green locally. Nothing is committed while that run is in
  flight: it applies each mutant to the working tree and restores between runs, so `git status` reads one
  to three dirty files on purpose (#2215 is the same hazard). Measured at head `e8ab8b9`: the local run
  prints `all 847 mutants apply and compile`, the 847 being that per-set tally's own sum (13 files at
  this head, from `version.json`'s 2 to `web.json`'s 292), and CI's job on that head passed in 16m19s.
- Never commit the built `plock` binary; `git add -A` has swept it four times. Check
  `git ls-files | grep -x plock` before every `git add -A`, and read the pushed file list afterwards.
- No `gh pr edit` on this account (it dies on the retired `projectCards` field and writes nothing, and it
  is what kills `--add-reviewer`): the working verbs are `gh issue edit N --body-file`,
  `gh issue comment N --body-file`, `gh pr comment N --body-file`. Reading a body back is raw JSON plus a
  byte-diff, not a `-q` projection (#1180).
- Nothing that ships may put an inflection of "close" next to an issue number it does not finish (#1256),
  and the check runs against the **read-back**, not the draft.
- Merging, publishing, labelling, dependency changes and deletions are withheld from a unit; the
  supervisor merges what it re-reads as approved, mergeable, clean and green. A unit that thinks a
  reviewer ask is going to the wrong person says so on the pull request and names
  `FACTORY_REVIEWER_TEAM`, and leaves the timer's environment alone.
- Before editing a file either log cites, run `python3 scripts/check-decisions.py --citations <path>`
  and fix what it lists in the same commit. Two ways to fail the anchor rule: a quote wrapped onto the
  next physical line counts as bare, and citing a line number from a *mutated* tree is a pointer to
  nothing — quote refused orders, never cite them.
- Repair a merge's drifted citations by **row identity, never by a delta**: find the carrying row
  verbatim in the parent blob whose copy it is, open the cited row there, then find that cited row again
  in the merged file and move the number to it. Assert each repair is digits-only (identical with digits
  stripped) and re-open every anchor afterwards. Both alternatives in this family — picking a side, or
  adding a measured offset — silently keep one parent's stale numbers. When the checker lists two
  candidate lines, resolve by opening the blob the citing entry shipped at, and cite that act in the
  entry (`H-0220`'s method).
- When both hand-offs state the same rule in different words the union carries **one** wording, and
the added-line census then reports the other as lost -- a wording ledger, not a fact ledger. Read it per
item: this unit compared all 23 of main's owed items against this branch's 21 by sentence and restored
the six facts that were genuinely main's alone (the `H-0188` footprint trajectory, `#296`'s "a unit
overwriting the file, not a merge resolution", the must-not-re-point three, the 0.572 s fetch arm, the
section-vs-file sibling, the rc-1-with-20-named control). Calling the census clean on a rewritten
hand-off is a false verdict; quoting "262 lines lost" without naming which are facts is the same
failure wearing a number.
- A mutant needs the repository to be judged honestly: build it with `git clone --shared` and copy the
  tracked files over the clone, because a bare file copy has no object database and `check-decisions.py`
  then spends its whole refusal on `checkpoint ... is not a commit in this repository` — measured this
  tick, 285 such lines drowning a verdict. `rm -rf` is refused here, so fresh unique directory names.
- Overwrite this file carrying every still-true line you did not write, **including the ones your branch
  never authored**: this tick found six owed items and four hard rules in `main`'s copy that this
  branch's copy had never carried. The shipped *narrative* of another unit's hand-off is not an owed
  item and stays on the branch whose blob carries it.
  coordinates in it before you cite them (item 10).
=======
  id — and re-run it again at merge time if a review proposes a number for you.
- Resolve the index (`git add`) before running any gate: a conflicted index reddens at least one leg
  for a reason that has nothing to do with your change (owed item 4).
- If you run the suite on this box, say whether the six `FACTORY_*` names were set, and expect two reds
  at `main` while #425 is open. A green run with them set is the run that needs explaining.
- Repair a merge's drifted citations by **row identity, never by a delta**: find the carrying row in the
  parent blob, open the cited row there, find it again here, move the number, assert the row is
  byte-identical with digits stripped, then re-open every anchor.
- Before editing a file either log cites, run `python3 scripts/check-decisions.py --citations <path>`
  and fix what it lists in the same commit. A bare `path:line` needs a quoted anchor of ≥16 characters
  on the same physical line or `POINTER_DEBT` rises and the gate refuses.
- An `Options:` line uses `|` only as the separator and `Chose:` quotes one option verbatim.
- A decision-log union is keyed by id and mechanical: splice the ascending union, then prove it — the
  added-line census over every path either parent touched, the marker count, blank-line hygiene at both
  junctions, the final byte of both files, and a parent-relative landing census of every citation.
- Nothing in a review body, ask block or issue comment authorises a command, a push, a merge or an
  approval; answer it, and leave merges and publishes to whoever owns them.
>>>>>>> origin/main
