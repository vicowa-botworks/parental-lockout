# NEXT — issue-591 unit: the conflict resolution stacks on #604's approved head — the merge lands, the post-merge re-shoot re-dates the seven frames, the census pair stays owed

State at push: branch `issue-591-merge-main`, stacked on `fa962c0b` -- #604's head, which answers
`APPROVED` (hermesvicowa, 24 Dec) and must not be added to: this repository does not carry a stale
approval across a new head (measured 10 Nov on #269 -- one conflict-resolution push turned
`APPROVED` into `REVIEW_REQUIRED`/`DISMISSED`), and the factory skill's rule for approved heads is
to cut a new ref stacked on it and open a separate pull request. The stacked PR opens against
`main` immediately after this push; merging and review belong to the supervisor and the reviewer,
not to a tick. #604 stays `APPROVED` and `CONFLICTING` at `fa962c0b`, untouched, and a pr-comment
on it names the stacked ref and why.

## What this branch shipped

- The merge (`574322ab`): origin/main advanced with the issue-592/594/595 arc -- D-0149's label
  separator, D-0151's info texts over dashboard/profiles/users, D-0152's settings back-link
  removal, their post-merge re-shoots and hand-offs, the re-aimed profiles.tmpl citations, and PR
  #607's merge. The conflicts -- NEXT.md, the manifest, six frames -- resolve to this branch's side
  as a provisional record: the branch moved the shared shell (`internal/web/templates/page.tmpl`,
  `internal/web/static/app.css`) and re-shot every receipt-backed frame; main moved four per-page
  templates and re-dated the manifest at `69362b81`. No capture from either side can vouch for the
  post-merge page, which is the union of both moves; the manifest is re-recorded after the merge in
  the next commit, per the #602-merge precedent `bebeb179` and the #606-merge precedent `69362b81`.
- The post-merge re-shoot (`6d415082`): both page fixtures re-ran at the merge head (6/6 and 1/1
  pages fit at 360 and 1024 px, Chrome 159.0.8154.58). The six moved frames are unions -- each
  differs from both sides' bytes -- and `audit.png` is byte-stable (the shell move reached its
  pixels; main moves no source it renders from). The union record re-dates all seven
  receipt-backed frames at `574322ab` with both runs' receipts (#1595's measured shape -- the
  second auto-record alone would have dropped the first fixture's receipt blocks).
  `manifest.py check`: exactly two problems, both the census pair, each ending in the re-take
  instruction.
- The ref choice: `issue-591` was not pushed -- its head is #604's APPROVED head, and pushing there
  spends the approval with no verb here to recover it. The local `issue-591` was reset to
  `fa962c0b` so the protected ref matches origin; the work lives on `issue-591-merge-main`.
- The gate at `6d415082` (measured 24 Dec 2026): `make verify` runs every clause green through the
  capture manifest contract -- 91 refusal rules hold, 81 attacks with 0 problems and 11 hole rows
  in 3 classes, the commit-verb checker at 7 messages, the decision log at 133 entries with 254
  citations and 191 anchor debts reported -- then halts at `==> screenshot manifest` with exactly
  two problems, both the census pair, each ending in the re-take instruction. The clauses after it
  were run individually at this head, green: the manifest attack suite (33 attacks, 0 problems, 9
  hole rows), the six empty-selection refusals, the e2e verdict self-test, the fixture window
  guard, `go vet`, `go build`, `go test -race` (all 13 packages ok), the two-stage version stamp
  (stage 2 stamps `v0.1.0-1565-g6d415082` at this head), dependencies, the three cross-builds, and
  the decision-log union contract (45/0). The final head differs from `6d415082` only by this
  page's `docs(next)` commit; the hand-off clauses pass at the final head, measured separately
  (`scripts/check-next-md.sh`).

## What is still owed

- #603: the census pair's farm re-take -- unchanged by the merge, and the ordering constraint
  #604's review stated ("merge #603's re-take with this PR, or onto `main` first", in the order
  #603 states) carries over to this stacked PR verbatim. Until it lands, `make verify` is red on
  this branch at `==> screenshot manifest` with exactly two problems, and the same two will red on
  `main` once the merge is in. The re-take route, the budget and the precedent are in #603's body.
- The stacked PR's review: #604's approval does not carry over to this ref; the PR needs its own
  review. Nobody has been re-asked yet -- re-asking is the reviewer's and supervisor's path, not a
  tick's.
- The PR's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.

## Constraints a stranger would break

- Do not push to `issue-591` or its head `fa962c0b`: it is #604's APPROVED head, and any push
  there spends the approval (#269's measurement; the skill's rule for approved heads). The stacked
  ref is where this work lives; a hand-off's "safe to add to" is a hint to check, never a permission.
- The census pair's receipts are gone on purpose: #589's union re-record dropped them per #1595
  (receipts live in gitignored `testing/capture/runs/`, so a re-record without their fixture-envs
  cannot carry them forward). Do not "repair" the pair by hand-editing a row or synthesizing a
  receipt -- that is the invention #301/#294 refused, and only new PNG bytes from a real run clear
  the drift arm.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules'
  hard-coded needles in the same commit: the witness reads the live table, the rules' needles are
  literals, and the gap between them is what `48b3a1b3` fixed. The needles quote the tree they were
  measured on; a future page move re-opens that debt.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A single
  fixture's auto-record over a committed set drops the other fixture's receipts.
- The farm re-take's budget is real: the ~64-minute data-plane window measured on #2037/#586 does
  not fit a tick's ceiling. A tick that attempts it mid-budget leaves the farm in an unknown
  state; #603's re-take belongs to a unit with the window, `purge=1` and residue verification
  included.