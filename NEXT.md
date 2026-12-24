# NEXT — issue-591 unit: the sign-out control lands on the masthead's name row; the census pair ages and is filed

State at push: branch `issue-591`, checkpoint `6e5ea87a`, one judgement call, D-0148. The pull
request for #591 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. #591 asked for the logout button to move to the
right top; D-0148 chose the masthead's name row — the form leaves `<nav>` for a new
`.masthead__top` flex row, right of the product's name, and the nav keeps its five entries.

## What this branch shipped

- The move itself (`f0c56779`): the logout form moves whole into `.masthead__top` beside the
  name (`internal/web/templates/page.tmpl`, `internal/web/static/app.css`); the nav's five
  entries stay; `internal/web/state_vocabulary_test.go` follows the shell's new shape.
- The re-take (`d03ffde7`): the move ages all nine recorded frames — the stylesheet and
  `page.tmpl` moved, so every frame's recorded page moved. The seven receipt-backed frames were
  re-shot on this host's Chrome 159.0.8154.58: the pages fixture green 6/6 at both viewports,
  then the pages-noprof fixture, then one union record over both `--fixture-env`s and all seven
  `--shot` frames, so both fixtures' receipts date every frame (#1595's measured shape — the
  second auto-record alone would have dropped the first fixture's receipt blocks).
- The census pair stays carried (`lock.png`, `testlock.png`): both pages need a real lockable
  session and the host's logind census is all tty/unspecified while the locker rule accepts
  ksmserver on X11 or kwin_wayland (`internal/platform/locker.go`). The drift arm has no escape
  hatch for a carried frame whose page moved, so the manifest clause fails at this head with
  exactly those two problems. Filed as #603 with the D-0130 farm route and the #586 precedent;
  the re-take must land with or before this merge, or the same drift arm fires on `main`.
- The transcription follow-through (`48b3a1b3`): the re-transcribed `_NAV_ROWS`/`NAV_HEADER`
  (rows dropped, `y` 93 -> 110 and 136 -> 152, header `h` 192 -> 169) left three hard-coded
  transcription-side fragments in the refusal-contract rules quoting the pre-move numbers — the
  gate measured 3 of 91 rules failing at `d03ffde7`. The needles now quote the tree they were
  re-measured on (23 Dec, the #591 masthead move, Chrome 159.0.8154.58); 91/91 hold. The 5044
  fixture keeps its constant: that rule's assertion is the browser version carried into the
  refusal, not the y facts, and it passed unchanged.
- The gate at `48b3a1b3` (measured 24 Dec 2026): `make verify` runs every clause green through
  the hand-off file, shellcheck, the deny list, the self-test attack suite, the capture refusal
  contract (91/91), the capture refusal attack suite (81 attacks, 0 problems), the capture
  manifest contract (56 rules) — then halts at `==> screenshot manifest` with exactly the two
  census problems of #603 above. The clauses after it were run individually at this head, green:
  the capture manifest attack suite (33 attacks, 0 problems, 9 hole classes recorded as
  findings), the empty-selection refusals on all three attack suites, the e2e verdict self-test
  (24 ok, 0 failed), the fixture window guard, `go vet`, `go build`, the two-stage version stamp
  (stage 2 stamps `v0.1.0-1538-g48b3a1b3` at this head), dependencies (stdlib only), the three
  cross-builds (linux/amd64, darwin/arm64, windows/amd64), the decision-log union contract (45
  ok, 0 failed), and `go test -race ./...` -- all 13 packages ok, race rc=0, `internal/web`
  128.1 s, `internal/schedule` 166.5 s, zero race reports.

## What is still owed

- #603: the census pair's farm re-take. Until it lands, `make verify` is red on this branch at
  `==> screenshot manifest` with exactly two problems, and the same two will red on `main` once
  the masthead move is in. The re-take route, the budget and the precedent are in #603's body.
- The PR's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.

## Constraints a stranger would break

- The census pair's receipts are gone on purpose: #589's union re-record dropped them per #1595
  (receipts live in gitignored `testing/capture/runs/`, so a re-record without their fixture-envs
  cannot carry them forward). The manifest check is green at origin/main with the carried state
  stated in its own sentence; do not "repair" the pair by hand-editing a row or synthesizing a
  receipt — that is the invention #301/#294 refused, and only new PNG bytes from a real run clear
  the drift arm.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules'
  hard-coded needles in the same commit: the witness reads the live table, the rules' needles are
  literals, and the gap between them is what `48b3a1b3` just fixed. The needles quote the tree
  they were measured on; a future page move re-opens that debt.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A single
  fixture's auto-record over a committed set drops the other fixture's receipts.
- The farm re-take's budget is real: the ~64-minute data-plane window measured on #2037/#586 does
  not fit a tick's 2700 s ceiling. A tick that attempts it mid-budget leaves the farm in an
  unknown state; #603's re-take belongs to a unit with the window, purge=1 and residue
  verification included.