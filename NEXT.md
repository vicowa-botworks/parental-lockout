# NEXT — issue-591 unit: the fourth conflict resolution lands the merge of main@93bbd161 on the stack, the post-merge re-shoot dates the seven receipt-backed frames at the merge head, the census pair stays owed

State at push: branch `issue-591-merge-main`, head `a4f9b06c` plus this page's `docs(next)`
commit. The dispatch (`conflict:604`) asked for #604's conflict resolved; the resolution lands on
this stack because that is the ref this worktree carries and the ref #609 is open against — memory
#2596's ruling, the same route D-0164 and D-0168 took. This push spends the approval #609 carried
at `9e5f77fc` (hermesvicowa, 2026-12-24T22:42:21Z): after the push the review state reads
`REVIEW_REQUIRED` until the supervisor re-asks, and nobody has been re-asked yet. #604 stays
`APPROVED` and untouched — `fa962c0b` is an ancestor of this head, so #604's content is fully
inside the stack, and which ref merges belongs to the reviewer and the supervisor.

## What this branch shipped

- The merge (`30d04294`, D-0173): origin/main advanced past the stack with #616's password-fields
  column (`93bbd161`). The conflicts — `NEXT.md`, `docs/screenshots/360/manifest.json`,
  `docs/screenshots/360/settings.png` — resolve to this branch's side, the side whose bytes the
  merged tree carries: the six other frames are byte-identical on main's side since the merge base
  (`4be09ba8`), `settings.png` resolves to the stack's bytes so the manifest and the bytes it
  vouches for land together, and the re-shoot below replaces the settings frame at this head.
  `D-0149.md` auto-merged with both intents (main's citation fix and the stack's re-aim);
  `settings.tmpl` auto-merged (the stack never moved it past the base). The merge also aged one
  anchored citation in `D-0157.md` (`app.css` 473->492, the `max-width: 22ch;` anchor), re-aimed
  in the same commit as AGENTS.md requires; `check-decisions.py` reads clean at the merge head
  (144 entries, 294 citations, debt 191).
- The post-merge re-shoot (`a4f9b06c`): both page fixtures re-ran at the merge head after a
  re-seed and a binary rebuild — the stale binary embedded the pre-merge templates and the setup
  refused to stage against it, and the trail's run-counter guard (#207) refused a second run on an
  un-reseeded fixture; both refusals are the guards working, and both refusals cost this tick's
  window minutes. Pages 6/6 and pages-noprof 1/1 fit at 360 and 1024 px. Pixel truth, measured per
  #2468 (sha256 of the merge head's committed bytes vs the new photograph, frame by frame):
  `settings.png` MOVED `a1c55bfb971c721f` -> `77f04506eb1ac91e` — the page this merge carries
  gained main's password-fields column, so the frame had to move; `audit`, `dashboard`, `profiles`,
  `profiles-refused`, `users` and `users-no-profiles` byte-IDENTICAL — their sources did not move
  in this merge and Chrome reproduced them exactly. The union record re-dates all seven at
  `a4f9b06c` with both runs' receipts and both fixture envs (#1595's measured shape).
  `manifest.py check`: exactly two problems, both the census pair, each ending in the re-take
  instruction; every other frame green.

## What is still owed

- #603: the census pair's farm re-take — unchanged by this merge, and the ordering constraint
  #604's review stated ("merge #603's re-take with this PR, or onto `main` first", in the order
  #603 states) carries over verbatim. Until it lands, `make verify` is red on this branch at
  `==> screenshot manifest` with exactly two problems, and the same two will red on `main` once
  the merge is in. The re-take route, the ~64-minute budget and the precedent are in #603's body.
- #609's review: this push spends the approval #609 carried; nobody has been re-asked yet —
  re-asking is the reviewer's and supervisor's path, not a tick's. #604's approval at `fa962c0b`
  stands but its head cannot merge (CONFLICTING against main); the reviewer decides which ref to
  weigh — this stack carries #604's content in full.
- #614 (base `issue-591-merge-main`) stacks on this ref; this push moves that base forward, so
  #614's mergeability recomputes against the new head. Evidence filed here, not resolved here:
  #614 is its own unit.
- The full gate at `a4f9b06c` is not measured at this head — this tick ran under the 45-minute
  `conflict:<PR>` ceiling and spent it on the merge, the re-shoot and the pushes. What was measured
  at `a4f9b06c`: `check-decisions.py` clean, the manifest check at its two disclosed census
  problems, both page fixtures green at both viewports, the refusal contract's fixtures green. The
  full `make verify` sequence and the clauses after the manifest are the CI rollup's and the
  reviewer's pending measurement; the prior head `23fdb19e`'s full gate list is in this page's
  history and every clause it names is source-stable across this merge except the settings frame.

## Constraints a stranger would break

- Do not push to `issue-591` or its head `fa962c0b`: it is #604's APPROVED head, and any push
  there spends the approval (#269's measurement; the skill's rule for approved heads). The
  stacked ref is where this work lives.
- No history rewrite after `manifest.py record` (#2497): the receipts date at `a4f9b06c`, and an
  amend or rebase orphans the receipt chain and the drift arm then refuses the frames the record
  re-dated. Refine entries in a separate commit on top.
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