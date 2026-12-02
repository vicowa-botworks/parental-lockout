# NEXT.md — hand-off from `conflict:401` @ `issue-334`, the fifth base sync of this branch (2026-11-16)

One file, one tick, to the next. `make verify`'s verdict for these bytes is quoted in the pull-request
body from its read-back log, never from here — a gate result moves under this file the moment anything
merges. Paths only, no absolute home-directory paths; `/tmp/opencode` prefixes are the real scratch paths
and are quoted only where the bytes still exist. This file deliberately states **no** line count for
`factory/DECISIONS.md`: an entry inside that file counting it is the defect owed item 17 records.

## What this tick was, read back before anything was written

- `gh pr view 401`: `mergeable` **CONFLICTING**, `mergeStateStatus` **DIRTY**, `reviewDecision`
  **APPROVED**, `reviewRequests` `[]`, `headRefOid` `64c6580` — equal to `origin/issue-334` and to local
  HEAD, tree clean. Its five checks pass: verify, shellcheck, mutation sets, packages amd64, arm64.
- Merge base `6ca61c3`; the branch was **15 behind** `origin/main 0865c57` (the `#405` merge, publishing
  `H-0220`) and **21 ahead**. `git merge-tree --write-tree --name-only` names **four** conflicted paths:
  `factory/DECISIONS.md`, `factory/common.sh`, `factory/selftest.sh`, `NEXT.md`. That is the first
  four-file sync of this series; the fourth was one hunk in one file.
- The fresh ids **interleave across the whole span**, not at one seam: ours `187 188 205 215 217 219`,
  `main`'s `192 193 210 214 218 220`, so `215 < 216 < 217 < 218`. `H-0219` recorded the one-pair
  interleave (`215 < 216 < 217`); this is that shape with two pairs overlapping `main`'s run.
- The allocator was run before the entry, not inferred: `H-0221` for `conflict:401` + `issue-334` against
  the merged candidate, journalled twice (`REFRESH-BLIND`, then `REFRESH`). Checkpoint `83fb0ac` was cut
  before the union. Decision `H-0221`.

## What is still owed — carry every one of these lines forward

1. **`#425` gates every tick that exports its own dispatch env, including the one writing this line.**
   `factory/selftest.sh`'s journalling bare arm — `env FACTORY_LOG="$logdir" bash "$script"` at
   `factory/selftest.sh:14941`, whose leg `'a bare run journals nothing'` is at
   `factory/selftest.sh:15034` on the merged tree — inherits the caller's `FACTORY_TICK_UNIT` /
   `FACTORY_TICK_BRANCH`, and `factory/next-decision-id.sh` journals under precisely that pair, so the
   legs go red for a dispatched tick and green for a human. Both parents carried this; neither repaired
   it and this tick did not either. **Workaround until it is fixed: run the gate under
   `env -u FACTORY_LOG -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH`** — that is exactly CI's shape,
   because the timer exports no `FACTORY_*` at all — **and say so in the `GATE:` line.** The repair is
   `#425`'s pinned fix (clear the two vars inside the bare arm), never a weakened leg. This tick's
   differential on the merged tree is in "What this tick measured"; the disclosure rule is `#414` — a
   gate result without its command and environment is an over-claim even when the number is right.
2. **A control tree must contain the legs it controls** (`issue-341`'s item, and this tick applied it
   before trusting its own differential: `grep -c dpn_leg factory/selftest.sh` answered 11 on the merged
   tree, so the two `#425` legs were really there before either run). Measured there the hard way: the pre-merge tip `d3d8782` carries **zero** `dpn_leg` legs even
   though its history contains `569ec56`, `b7c975b` and `8802950` — ancestry is not content, at least one
   sync there did not carry `#407`'s fixture — so a `#425` control run on that tip is a **vacuous green**.
   Before controlling any fixture-sensitive claim, `grep` the control tree for the fixture by name.
3. **A leg that catches an unfinished merge reports it as a wrong file mode.** Found by running the
   suite before staging: `the timer's scripts are executable` failed in **both** env shapes with
   `not 100755 in the index: selftest.sh(100755 100755 100755)`. The cause was this unit's own index —
   `factory/selftest.sh` was still at stages 1/2/3, so `git ls-files -s` (in `index_exec_problems`,
   `factory/selftest.sh:16417`) printed three lines and the `[ "$mode" = "100755" ]` test failed. The leg
   was right that something was wrong and its message is wrong about what: three modes read as a mode
   complaint, never as "this path is unmerged". Blast radius: a unit that trusts the message chmods or
   re-adds blindly instead of finishing the resolution, and an unmerged path committed as-is is the #337
   class one level up. Repair: have `index_exec_problems` count stages and print
   `selftest.sh is unmerged in the index (stages 1 2 3)` before it prints any mode, and keep a leg that
   plants an unmerged path to pin the new message. This tick added nothing to the suite, so this is a
   report, not a shipped fix.
4. **`reap_leg_live` refuses a hold that is legitimately zero** (carried from `issue-340` through
   `issue-341`). Coordinate re-measured on the merged tree: `factory/selftest.sh:17070` "the live journal
   produced a deadline hold of 0s" — unchanged from `main`'s number, because this merge's 173 lines of
   `selftest.sh` growth land below it, at `factory/selftest.sh:18916` "# #334 -- the footprint line.".
   Substance unchanged and **not re-run here**: a `oneshot` killed at its deadline writes `Main process
   exited`, `Failed with result 'timeout'` and `Failed to start` in the same instant, so the hold it
   measures IS zero, and the leg pins `deadline`-with-0 and `clean`-with-0 as one refusal. Repair: allow
   `deadline` with hold 0 when the work line and the terminal line belong to the same activation; keep
   the refusal on `clean`.
5. **A leg that could not read its file reports a missing clause** (carried from `issue-340` through
   `issue-341`). Coordinate re-measured here: `status_arm() {` is at `factory/selftest.sh:11915`,
   unchanged from `main`'s number. `unit_call_sites` refuses with "no matched arm" for any failure of the
   `awk` read whose stderr is thrown away and whose exit no caller checks. The four-tree measurement and
   the stub-`awk` control are in the `issue-340` hand-off at `412ec73`. Repair: check the read's status
   and print "the arm could not be read"; settle the CI question from the job log, not this box.
6. **`H-0188` is owed a human answer, and it is the only thing that bounds `factory/log`.** The measured
   growth has no upper bound anywhere in the tree; `H-0187` shipped the *measurement*
   (`factory_log_footprint`, now at `factory/common.sh:3983` "factory_log_footprint() {" with its legs at
   `factory/selftest.sh:18916`) and escalated the *deletion*, because a bound that deletes removes the
   operator's audit trail — a reserved class. Nothing in this merge changes that. The numbers behind the
   answer are what `H-0188` asks for.
7. **Nothing in the tree reads whether a hand-off is TRUE.** `scripts/check-next-md.sh` reads the tree
   and never the API, so a well-formed hand-off about work `main` already finished still passes; a
   stale-but-well-formed line costs a merge to notice. Carried by both parents.
8. **The phantom-path leg reads three files, not every file.** The gate scans `NEXT.md`, the skill and
   `AGENTS.md` only; `docs/factory.md`, `factory/selftest.sh` and `factory/common.sh` are exempt on
   purpose (H-0040's lesson: a leg that refuses a quoted measurement gets widened away within a week).
   Re-verified: the three-file list at `leg_paths` is unchanged.
9. **A dropped owed line is still uncaught.** The contract says carry the previous unit's items forward;
   nothing checks it. This tick therefore diffed the two parents' `NEXT.md` inventories by token before
   writing and carried the five items `main` has that ours lacks (the `#425` gate, the control-tree rule,
   `reap_leg_live`, the unreadable-`awk` leg, `#311`) plus the three PR #402 non-blocking items. That
   inventory method — token census over both hand-offs, then carry by name — is the transferable part.
10. **539 decision-log pointers carry no anchor, and a merge moves them invisibly.** The ratchet in
    `scripts/check-decisions.py` is `POINTER_DEBT = 539` and it may only *fall*, so nothing forces a
    repair. This tick re-ran the unanchored instrument (`H-0217` sketched it, `H-0219` first ran it) over
    the merged tree: **219 bare `path:line` tokens on 174 rows across 54 entries** whose target line now
    reads different bytes than the same line at this merge's base `6ca61c3`. Definition, because the
    number is meaningless without one: every `path:line` token with no quoted anchor on its own physical
    line, compared line-for-line against the base blob. Split by target — `factory/factory.sh` 42,
    `.opencode/skills/factory/SKILL.md` 33, `factory/selftest.sh` 26, `docs/factory.md` 26,
    `factory/triage.sh` 25, `factory/common.sh` 22, `./DECISIONS.md` 12, `AGENTS.md` 12,
    `scripts/check-decisions.py` 8, the rest single digits — and 3 of the 174 rows stamp their own
    revision, so those must NOT be re-pointed. The run at the fourth sync said 24 tokens on 19 rows across
    ten entries: a different denominator (that scan looked only where *main* inserted, over a two-file
    merge), so carry both numbers rather than retracting either. Owed to `#374`/`#381`; **no row was
    edited here, deliberately** — those edits belong with their own issue, not smuggled into a base sync.
11. **A tick's pre-flight fetch is unbudgeted.** `git fetch --prune origin` exceeded a 120 s harness
    timeout in this tree (22 worktrees, 25 branches), and a tick that dies at its fetch dies before it
    reads its queue. Still true: this tick's fetch needed a longer timeout (it then took 4 s, rc 0 — the
    earlier cost was the fetch waiting on the network, not on the tree). Fix owed: background the fetch
    or raise the step budget.
12. **The dispatch that invented a gate was not the only one.** `#396` closed a phantom gate that a
    dispatch quoted as existing; `#414` adds that the failure mode is a *confident* dispatch and the real
    defect is that **nothing enumerates the repository's obligations**. Still nothing does, and two live
    dispatches in this series have now invented tooling at a unit. A unit's own re-measurement is the only
    check that exists.
13. **Carried from the `issue-325` unit (the untested-fix family), with this tick's audit of its
    coordinates.** Its shipped fixes with no leg that runs them: `#390`'s filter guard, `#423`'s
    unpushable-worktree refusal, `#422`'s reviewer-poke legs — and `selftest --filter` is not available
    inside a unit. Re-located on the merged tree: the `#390` guard sentence at `Makefile:144` "that
    matches nothing, never \"no filter\"" ✓; `#419`'s pinned control at `factory/selftest.sh:14496` (the
    `alloc_control` over the `log_is_here ||` guard) ✓; the skill's hand-off-gate text at
    `.opencode/skills/factory/SKILL.md:579` ✓. **Not** re-located, so not restated as current: a second
    `#390` filter recipe (the only `FILTER` in `Makefile` is line 144), the string
    `FACTORY_PUSH_ALLOWED` (absent from the whole tree), and `H-0218: 0 passes` as a literal in
    `factory/factory.sh` (absent — the allocation-check block it describes is at `factory/factory.sh:1270`
    and its line is about `DECISION-ID` allocation). Full text at `412ec73`.
14. **This push spends the approval, and only a read-back says so.** A base-sync push dismisses a review
    unless the artifact is read back afterwards. `gh pr checks` exit 8 means *pending*, not failed;
    `gh pr view N --json number` is not a type test (ask for `headRefName`); and a `-q` template with a
    bare generator inside a string interpolation silently drops rows at rc 0. Read every GitHub write back
    in the same breath as claiming it.
15. **A checkpoint message can state its own census wrongly.** The third sync's checkpoint message says
    "eight fresh entries" where that merge carried six. A commit message is not evidence; the blob census
    is (`git show <rev>:factory/DECISIONS.md | grep -c '^## [HD]-'`).
16. **A tool read can return a file that is not on disk.** Measured at the fourth sync: a read returned
    plausible content for a path that did not exist, including a `wc -l` to agree with it. Verify
    existence against `git show HEAD:<path>` before overwriting anything a read "showed" you.
17. **Do not state a shipped blob's census numbers from before the entry was written** — the fourth sync's
    merge commit did exactly that (`H-0219`'s own item). This tick's rule: measure after the write, or do
    not quote the total. That is why neither this file nor `H-0221` quotes a total for the log; only the
    pre-entry union figure, which was measured on a file that did not yet contain the entry.
18. **`#311`: an escalating unit is told to apply a label that does not exist here.** Still open, re-measured
    on this merged tree. The three instruction files (`AGENTS.md`, `docs/factory.md`,
    `.opencode/skills/factory/SKILL.md`) contain **no** shell-check command for a unit to run — the only
    occurrence of the word in any of them is a table cell at `docs/factory.md:1670` naming `make
    check-shell` as where a `SHELLCHECK` env var goes, which is not an instruction to run it. The verb a
    unit should be told is `make check-shell` (`Makefile:197`, and `verify` prints it at `Makefile:126`),
    and it is **skipped silently when `shellcheck` is absent**, so on a box without it the instruction is a
    no-op — the second half of the defect. Labels: `gh label list` answers 18 names and `needs-human` is
    not among them; only `release-blocker` contains "blocker". `factory/escalation-label.sh` prints
    `blocker`, which exists ✓. **Correction to the carried version of this item:** `main`'s hand-off cites
    coordinates that resolve on neither its own shipped blob nor this merged tree —
    `scripts/check-denies.py` is 641 lines, so its `:1100`/`:1109` are out of range, and its `:147`/`:156`
    read `pattern = entry.get("resource")` and a docstring, while `scripts/check-next-md.sh:361` and `:405`
    are `--self-test` fixture `printf` lines. Keep the claim (no shell-check instruction in the three
    files) and drop the coordinates.
19. **While `#381` is unshipped, every merge re-conflicts every open branch on the decision logs**, and
    every resolution is a model doing by hand a union that is keyed by id and mechanical. This is the
    **fifth** sync of one branch; the series census is in `issue-340` item 6 and all four shapes recurred
    here, plus two new ones in `H-0221`: a whole-side refusal caused by an interleave that spans the span,
    and a same-physical-line coordinate conflict *inside a paragraph neither side wrote* (the `H-0216`
    seam — five pointers, three blobs, three answers). **`#381` is the only repair that ends the series;
    it is not merged, and a sync never merges it.** `#374` is its sibling: the ratchet forbids the debt
    rising and obliges nothing to make it fall.
20. **Non-blocking review items from PR #402** (carried unchanged by `main`, whose merge did not touch the
    file): the bare-dash leg bullet, the unpinned `leg_paths` list, and the `leg_shape` early-return — all
    three live in `scripts/check-next-md.sh`. Full text at `412ec73`.

## What this tick measured

- **Blob censuses, four files, all re-read from the refs.** `factory/DECISIONS.md`: base `6ca61c3` 10579
  lines / 195 headings; ours `9aa0ed4` 10986 / 201; `main` `0865c57` 11104 / 201; the union candidate
  before this entry 11511 / 207. `factory/common.sh` 3794 / 3853 / 3960 → merged 4019 (= `main`'s 3960 +
  ours' 59; `git diff` of the merged file against `main`'s blob: 59 added, **0 removed**).
  `factory/selftest.sh` 18450 / 18623 / 18934 → merged 19107 (= `main`'s 18934 + ours' 173; 173 added, **0
  removed**); leg-declaration census, `grep -cE "^[a-z0-9_]+_leg '"` — base 483, ours 486, `main` 491,
  merged **494** = base + ours' 3 + `main`'s 8, so the union dropped no leg. A broader pattern — any
  `_leg '` occurrence, not only line-initial — counts 517 / 520 / 525 → **528** on the same four blobs,
  additive the same way; name the instrument whenever a leg count is quoted. `NEXT.md` 84 / 249 / 110 →
  rewritten union.
- **Both whole-side orders were RUN, and both refused.** Over spliced copies: `main`-first **18 problems,
  rc 1** (`H-0187 is out of order (H-0220 came before it)` … six ordering refusals); ours-first **19
  problems, rc 1** (`H-0192 is out of order (H-0219 came before it)` … five). The interleaving union passes
  with 0. Spares in `/tmp/opencode/splice-401-1794846549/`.
- **The `H-0216` seam, the new shape.** Its citation line carries five pointers into the log and the three
  blobs disagree: base `9900 9992 10067 10116 10488`; ours `+104 +104 +104 +104 +171`; `main`
  `0 +130 +130 +130 +199`. Neither side's line is the merged truth and no entry-level splice can reach it,
  so it was resolved by reading the merged tree. The eleven re-pointed pointers came from the checker's own
  output (five here, one in ours' `H-0215`, one in `main`'s `H-0218`, four in ours' `H-0219`), each target
  line verified to contain its anchor before writing. Every repair is digit-only: collapse the digits in
  both versions of each repaired line and the bytes are identical, so no word moved — the equality `H-0219`
  could only assert, proved here for the first time.
- **`factory/factory.sh` is `main`'s 1772 lines with exactly one line replaced**: ours'
  `factory/factory.sh:162` "factory_log_footprint" where `main` still printed the old `journal:` line. That
  is the entire diff against either parent, and `bash -n` parses it.
- **The `#425` differential on this merged tree**, legs confirmed present before the runs (owed item 2):
  exported tick env (`FACTORY_LOG`, `FACTORY_TICK_UNIT`, `FACTORY_TICK_BRANCH` — six `FACTORY_*` in
  total) → **725 passed, 2 failed**, exit 1; the same tree with those three unset, which is CI's shape → **726 passed, 0 failed**, exit 0. Same host, same hour, both logs quoted in the pull-request body. The exported run's two
  failures are `a bare run journals nothing` and `control: one note can suppress the other` — `#425`
  verbatim — and the bare run's residue is **nothing at all** — it is fully green, which is exactly why CI cannot see this defect: Actions exports none of the three. Logs `/tmp/opencode/selftest-exported-1794846924.log` and `/tmp/opencode/selftest-bare-1794846924.log`.
- **Owed item 3's finding**: the mode leg failed in *both* shapes on the first pass, and the cause was this
  unit's own unmerged index entry for `factory/selftest.sh` (stages 1/2/3), not a file mode. Both tallies
  above were taken **after** staging, when that leg passed.
- **`#311`'s coordinates, re-measured** — see owed item 18, including the correction of the numbers
  `main`'s hand-off carried.
- **The gate's own self-tests stay honest:** `scripts/check-next-md.sh --self-test` and
  `python3 scripts/check-decisions.py --self-test` both run inside `make verify`, and a leg there pins
  `make verify` to run the hand-off gate *without* `--self-test`, so deleting the gate step reddens the
  build instead of silencing it.

## Hard rules for whoever picks this up

- Checkpoint **before** the decision (`chore(checkpoint): pre-H-NNNN`), then one effect commit carrying
  `Decision: H-NNNN`. Allocate the id with `factory/next-decision-id.sh` — never from `git log` — and
  re-run it if a merge lands while you write.
- A `Chose:` line must be verbatim one of the recorded `Options:`; an option line must **not** contain `|`
  (the checker splits `Options:` on it, so an option spelling a shell pipe silently becomes two options).
- Before editing a file either log cites, run `python3 scripts/check-decisions.py --citations <path>` and
  ask what you are about to move. Its output over the merged tree is also the only reliable source for
  re-pointing, and its `is at line` messages are the coordinates to take.
- A decision-log union is keyed by id and mechanical: splice the ascending union by heading, then prove it
  — the checker's ordering rule, a heading census against both parents, and a line-set census showing
  nothing either parent says is missing. Never `--ours`/`--theirs` on a log; never rebase and force-push
  (both merge styles are false on this repository, so every merge is permanent history).
- **Stage every resolved path before believing any test result.** `git add` per path, then
  `git diff --cached --name-only --diff-filter=U` must be empty, and `git ls-files -s <path>` must show
  one stage-0 row. This tick ran the whole suite twice before noticing that `factory/selftest.sh` was
  still unmerged in the index — the tallies were only valid after staging (owed item 3).
- Mutants and probes run on copies under `/tmp/opencode`, never the gated tree (#1807); restore with `cp`
  from a backup, **never `git checkout --`** while the work is uncommitted (#2215 — with nothing staged
  that erases the work irrecoverably). `rm -rf` is refused by the harness here; use fresh unique
  directories.
- A count read must name its own page size (`gh issue list` silently caps at 30 without `--limit`).
- Read every GitHub write back in the same breath, and read a pull request's `mergeable` /
  `mergeStateStatus` before and after a push — a base-sync push spends an approval and the API is the only
  witness.
- Withheld from this unit, and from the next unless the user says otherwise: merging, approving,
  requesting a reviewer (`factory_request_review` is the supervisor's poke; a unit that thinks the ask is
  misaddressed says so on the pull request and names `FACTORY_REVIEWER_TEAM`), publishing, deleting data,
  adding a third-party dependency, security or tamper-resistance semantics, and machine-level config.

## What this tick did NOT ship

- No merge, no approval, no reviewer re-ask, no `--ours`/`--theirs`, no rebase, no force-push.
- No repair of `#425` — the red legs are disclosed with their environment rather than hidden by running
  the gate sanitized and quoting the number bare. No repair of `#374`/`#381`. No anchor repairs of the 539
  (owed item 10).
- `#311` stays where it stood: the escalation label name still resolves to none of the repository's 18
  labels, and the shell-check instruction is still missing from the three instruction files.
- Nothing was added to the suite: owed items 3, 4, 5 and 20 are reports, not fixes.
- `NEXT.md` was **rewritten**, not appended: both parents rewrote the whole file, so no hunk-level union
  preserves either hand-off's meaning. Every owed item from both was carried (owed item 9 names the
  inventory method), every live coordinate in both was re-measured on the merged tree, and the ones that no
  longer resolve are said so rather than restated.
