# NEXT — issue-591 unit: the second conflict resolution lands the merge of main@b46ff42e on the stack, the post-merge re-shoot re-dates the seven receipt-backed frames, the census pair stays owed

State at push: branch `issue-591-merge-main`, head `23fdb19e` plus this page's `docs(next)`
commit, stacked on `fa962c0b` — #604's head, which answers `APPROVED` and must not be added to
(a push there spends the approval; measured 10 Nov on #269) — and on #609's approved head
`90b64226`. This push spends #609's approval the same way (measured 10 Nov on #269: one
conflict-resolution push turned `APPROVED` into `REVIEW_REQUIRED`/`DISMISSED`); after the push
the review state reads `REVIEW_REQUIRED` until the supervisor re-asks, and nobody has been
re-asked yet. The dispatch (`conflict:604`) asked for #604's conflict resolved; the resolution
lands on this stack because that is the ref this worktree carries, the ref #609 is open against,
and the ref #614 stacks on; #604's content is fully inside it (`fa962c0b` is an ancestor of this
head), and #604 itself is left `APPROVED` and untouched.

## What this branch shipped

- The merge (`93eb67c6`): origin/main advanced past the stack with the issue-600 arc — D-0159's
  removal of the accounts page's "Why not" column (`users.tmpl`), its re-shoot of the two /users
  frames and the union record re-dating all seven receipt-backed frames (`10e3e077`), the
  checkpoint, the hand-off, and PR #613's merge. The conflicts — NEXT.md, the manifest, the two
  /users frames — resolve to this branch's side as a provisional record: the branch moved the
  shared shell (`page.tmpl`, `app.css`) and re-shot every receipt-backed frame at the last merge;
  main moved `users.tmpl` and re-dated the manifest at `10e3e077`. No capture from either side can
  vouch for the post-merge page, which is the union of both moves; `users.tmpl` took main's side
  cleanly (the branch does not touch it since the merge base). The manifest is re-recorded after
  the merge, per the #602-merge precedent `bebeb179`, the #606-merge precedent `69362b81`, and
  this branch's own `574322ab`.
- The post-merge re-shoot (`23fdb19e`): both page fixtures re-ran at the merge head (6/6 and 1/1
  pages fit at 360 and 1024 px, Chrome 159.0.8154.58). The two /users frames are unions — each
  differs from both sides' bytes — and the other five receipt-backed frames came back
  byte-stable: the merge moves no source they render from (`users.tmpl` reaches neither dashboard,
  profiles, profiles-refused, settings nor audit). The union record re-dates all seven at
  `93eb67c6` with both runs' receipts (#1595's measured shape). `manifest.py check`: exactly two
  problems, both the census pair, each ending in the re-take instruction. The refusal contract's
  91 rules hold at the merged tree (`pages.py --self-test`, run before the fixtures).
- The ref choice: `issue-591` was not pushed — its head is #604's APPROVED head. The work lives on
  `issue-591-merge-main`, the ref #609 is open against; a pr-comment on #604 names this push and
  the reason the resolution lands on the stack.

## What is still owed

- #603: the census pair's farm re-take — unchanged by this merge, and the ordering constraint
  #604's review stated ("merge #603's re-take with this PR, or onto `main` first", in the order
  #603 states) carries over verbatim. Until it lands, `make verify` is red on this branch at
  `==> screenshot manifest` with exactly two problems, and the same two will red on `main` once
  the merge is in. The re-take route, the budget and the precedent are in #603's body.
- #609's review: this push spends the approval #609 carried; nobody has been re-asked yet —
  re-asking is the reviewer's and supervisor's path, not a tick's. #604's approval at `fa962c0b`
  stands but its head cannot merge (CONFLICTING against main); the reviewer decides which ref to
  weigh — this stack carries #604's content in full.
- #614 (base `issue-591-merge-main`) stacks on this ref's previous head `90b64226`; this push
  moves that base forward, so #614's mergeability recomputes against the new head and its
  hand-off page may need the same resolution treatment. Evidence filed here, not resolved here:
  #614 is its own unit.
- The PR's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.

## Constraints a stranger would break

- Do not push to `issue-591` or its head `fa962c0b`: it is #604's APPROVED head, and any push
  there spends the approval (#269's measurement; the skill's rule for approved heads). The
  stacked ref is where this work lives.
- No history rewrite after `manifest.py record` (#2497): the receipts date at `93eb67c6`, and an
  amend or rebase orphans the receipt chain and the drift arm then refuses the frames the record
  re-dated. Refine entries in a separate commit on top.
- The census pair's receipts are gone on purpose: #589's union re-record dropped them per #1595
  (receipts live in gitignored `testing/capture/runs/`, so a re-record without their fixture-envs
  cannot carry them forward). Do not "repair" the pair by hand-editing a row or synthesizing a
  receipt — that is the invention #301/#294 refused, and only new PNG bytes from a real run clear
  the drift arm.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules'
  hard-coded needles in the same commit: the witness reads the live table, the rules' needles are
  literals, and the gap between them is what `48b3a1b3` fixed. The needles quote the tree they
  were measured on; a future page move re-opens that debt. (This merge's `users.tmpl` move did
  not reopen it: the 91 rules hold at the merged tree, measured.)
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A single
  fixture's auto-record over a committed set drops the other fixture's receipts.
- The farm re-take's budget is real: the ~64-minute data-plane window measured on #2037/#586 does
  not fit a tick's ceiling. A tick that attempts it mid-budget leaves the farm in an unknown
  state; #603's re-take belongs to a unit with the window, `purge=1` and residue verification
  included.
- The gate at `23fdb19e` (measured 24 Dec 2026): `make verify` runs every clause green through
  the capture manifest contract — the refusal contract's 91 rules hold, the 81-attack capture
  refusal suite reports 0 problems (11 hole rows across 3 disclosed classes), the manifest
  contract's 56 rules hold — then halts at `==> screenshot manifest` with exactly two problems,
  both the census pair, each ending in the re-take instruction. The clauses after the manifest ran
  individually at the same head: the manifest attack suite (33 attacks, 0 problems, 9 disclosed
  hole classes), all six empty-selection refusals, the e2e verdict self-test (24 ok), the fixture
  window guard, `go vet`, `go build`, `go test -race` (all 13 packages ok; the race run's cache
  hits are content-addressed and the merge changes no Go source), the two-stage version stamp,
  `check-deps` (stdlib only), the cross-builds (all targets compile), and the decision-log union
  contract (45 ok). The final head differs from `23fdb19e` only by this page's `docs(next)`
  commit; the hand-off clauses pass at the final head, measured separately.