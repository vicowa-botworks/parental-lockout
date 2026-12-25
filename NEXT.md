# NEXT — issue-591 unit: the fifth conflict resolution lands the merge of main@d877473b on the stack, the post-merge re-shoot dates the seven receipt-backed frames at the merge head, the census pair stays owed

State at push: branch `issue-591-merge-main`, head `5a7ca39c` plus this page's `docs(next)`
commit. The dispatch named PR #609 as CONFLICTING/DIRTY and asked for the conflict resolved in
place — the route memories #2683/#2741 rule (resolve on the branch the dispatch names; a stacked
replacement would leave #609 permanently CONFLICTING). This push spends the approval #609 carried
at `65e8cf27` (hermesvicowa, 2026-12-25T11:23:29Z): after the push the review state reads
`REVIEW_REQUIRED` until the supervisor re-asks, and nobody has been re-asked yet. #604 is open
against a different ref (`issue-591`, head `3768f8eb`, MERGEABLE, APPROVED as of this tick's
measurement) and this push does not touch it; which ref merges belongs to the reviewer and the
supervisor.

## What this branch shipped

- The merge (`ee4b5c5c`, D-0178): origin/main advanced past the stack with the #599 arc — #612's
  transport column (`d877473b`), with its own in-place conflict merges (D-0171, D-0172) and two
  settings re-shoots, and the citation repair. The conflicts — `NEXT.md`,
  `docs/screenshots/360/manifest.json`, `docs/screenshots/360/settings.png` — resolve to this
  branch's side, the side whose bytes the merged tree carries; `settings.tmpl` takes main's side
  (the #599 transport column under this branch's shell, the stack never moved it past the base).
  `DECISIONS/D-0158.md`, `D-0171.md`, `D-0172.md` land from main. The merge aged one anchored
  citation main's own entries carry -- `DECISIONS/D-0158.md:7`'s `internal/web/static/app.css`
  pointer moved 604 -> 626 under this stack's +24/-2 -- re-aimed in the same commit as AGENTS.md
  requires; D-0178's citation of that anchor carries the quoted fragment the gate needs to count it.
  `check-decisions.py` reads clean at the merge head (148 entries, 319 citations, debt 191
  unchanged, 0 refused).
- The post-merge re-shoot (`5a7ca39c`): both page fixtures re-ran at the merge head after a
  re-seed and a binary rebuild — the stale binary would have embedded the pre-merge templates and
  the setup refuses to stage against it (the #207 shape the guard exists for). Pages 6/6 and
  pages-noprof 1/1 fit at 360 and 1024 px. Pixel truth, measured per #2468 (sha256 of `ee4b5c5c`'s
  committed bytes vs the new photograph, frame by frame): `settings.png` MOVED `77f04506eb1a` ->
  `57bfac32a3bb` — the merge this head carries moved /settings's sources past the frame `ee4b5c5c`
  committed, the manifest check at the merge head refused that frame as drift, and the re-captured
  merged page stands 64 px taller (360x3963 -> 360x4027: the top 2210 rows byte-identical, the
  divergence starting at row 2210), so the frame had to move; `audit`, `dashboard`, `profiles`,
  `profiles-refused`, `users` and `users-no-profiles` byte-IDENTICAL — their sources did not move
  and Chrome reproduced them exactly. The union record re-dates all seven at `ee4b5c5c` with both
  runs' receipts and both fixture envs (#1595's measured shape). `manifest.py check`: exactly two
  problems, both the census pair, each ending in the re-take instruction; every other frame green.

## What is still owed

- #603: the census pair's farm re-take — unchanged by this merge, and the ordering constraint
  #604's review stated ("merge #603's re-take with this PR, or onto `main` first", in the order
  #603 states) carries over verbatim. Until it lands, `make verify` is red on this branch at
  `==> screenshot manifest` with exactly two problems, and the same two will red on `main` once
  the merge is in. The re-take route, the ~64-minute budget and the precedent are in #603's body.
- #609's review: this push spends the approval #609 carried at `65e8cf27`; nobody has been re-asked
  yet — re-asking is the reviewer's and supervisor's path, not a tick's. #604 stays `APPROVED` on
  its own ref and this push does not touch it.
- #614 (base `issue-591-merge-main`) stacks on this ref; this push moves that base forward, so
  #614's mergeability recomputes against the new head. Evidence filed here, not resolved here:
  #614 is its own unit.
- The full gate at `5a7ca39c` is not measured at this head: a tick stops once its pull request is
  open or updated, and the full `make verify` sequence is the CI rollup's and the reviewer's
  measurement. What was measured at `5a7ca39c`: `check-decisions.py` clean (148 entries, 319
  citations, debt 191, 0 refused), the manifest check at its two disclosed census problems, both
  page fixtures green at both viewports, the refusal contract's self-test green (91 rules), the
  commit-verb scan clean over every message `origin/main..HEAD` carries. The prior head `a4f9b06c`'s
  full gate list is in this page's history and every clause it names is source-stable across this
  merge except the settings frame.

## Constraints a stranger would break

- Do not push to `issue-591` or its head: it is #604's APPROVED head, and any push there spends
  the approval (#269's measurement; the skill's rule for approved heads). The stacked ref is where
  this work lives.
- No history rewrite after `manifest.py record` (#2497): the record ran at `ee4b5c5c` and the
  receipts date there; an amend or rebase of that merge orphans the receipt chain and the drift arm
  then refuses the frames the record re-dated. Refine entries in a separate commit on top.
- The census pair's receipts are gone on purpose: #589's union re-record dropped them per #1595
  (receipts live in gitignored `testing/capture/runs/`, so a re-record without their fixture-envs
  cannot carry them forward). Do not "repair" the pair by hand-editing a row or synthesizing a
  receipt — that is the invention #301/#294 refused, and only new PNG bytes from a real run clear
  the drift arm.
- The page fixtures refuse a stale binary and a stale trail by design: `pages-setup.sh` refuses to
  stage against a binary that does not embed the tree's pages, and `cdp.pin_appended_rows` refuses
  a trail whose appended rows are anything but the one sign-in the declared count allows (#207).
  Re-seed and rebuild before a re-shoot; do not relax either guard to make a run pass.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A single
  fixture's auto-record over a committed set drops the other fixture's receipts. And the frames
  must be copied from `testing/capture/runs/<fixture>/` into the `--dir` before `record` — the
  record checks the receipt's shas against the bytes on disk in `--dir` and refuses a frame whose
  file changed since the photograph.
- The farm re-take's budget is real: the ~64-minute data-plane window measured on #2037/#586 does
  not fit a tick's ceiling. A tick that attempts it mid-budget leaves the farm in an unknown
  state; #603's re-take belongs to a unit with the window, `purge=1` and residue verification
  included.