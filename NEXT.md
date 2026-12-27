# NEXT — issue-603 unit: the #614 conflict resolves in place a second time -- the fifth wave's merge of main and its re-shoot land under the #603 deferral record, and the census re-take stays owed to a unit with the window

State at push: branch `issue-603`; the head is a docs follow-up on top of the merge commit
(of `a4add03c`, this branch's prior head, and `fce16aa1`, the head of `issue-591-merge-main`,
the base PR #614 is open against). The merge carries the D-0180 entry and the first version of
this page; the follow-up carries the measured gate verdict below. The dispatch (`conflict:614`)
again named `origin/main` as the base; the live API answers `baseRefName=issue-591-merge-main`
(read at this tick), and the merge that clears the CONFLICTING is the one against that ref:
`main@d877473b` is an ancestor of `fce16aa1` (measured: `git merge-base --is-ancestor` answers
YES -- the fifth wave's `ee4b5c5c` merged it), so merging the base carries main's intent, and
merging main alone would leave #614 CONFLICTING against its base (D-0167's measurement,
re-verified at `fce16aa1`: the merge-tree of main into this head conflicts on `NEXT.md`,
`docs/screenshots/360/manifest.json` and three PNGs the base already resolved per D-0178). The
push spends no approval: #614 carries no review (`reviews` empty, read at dispatch), and the
push is to `issue-603` only, so #609's APPROVED head at `fce16aa1` (hermesvicowa,
2026-12-25T15:25:45Z, read at this tick) is untouched.

## What this branch shipped

- The stack and the deferral record (carried, unchanged): `issue-603` stands at the head the
  census re-take must land on, and D-0161 (`374bdeee`) records the deferral -- the measured
  ~64-minute farm window (D-0130 08:41-09:45; #586) against the tick ceiling, the
  landing-point evidence (`f0c56779` not on main), and what lost.
- The first conflict resolution (carried): D-0167 merged the base at `12d7ea04` under the
  deferral record, and this unit's prior page recorded that merge's gate.
- This merge: the base's fifth-wave advance past `12d7ea04` -- the merge of `main@d877473b`
  (`ee4b5c5c`, D-0178: #612's transport column, the in-place conflict merges D-0171/D-0172,
  and the citation repair), the post-merge re-shoot re-dating all seven receipt-backed frames
  at `ee4b5c5c` (`5a7ca39c`: `settings.png` MOVED `77f04506eb1a` -> `57bfac32a3bb`, the
  merged page standing 64 px taller, 360x3963 -> 360x4027 with the divergence starting at row
  2210; `audit`, `dashboard`, `profiles`, `profiles-refused`, `users` and `users-no-profiles`
  byte-identical, measured per #2468), and the base hand-off (`fce16aa1`). The one conflict,
  `NEXT.md`, resolves to this branch's side and is rewritten here as this unit's hand-off,
  carrying forward every line of the base side's page that is still true (D-0164's resolution
  shape; the #337 rule against dropping another unit's in-flight lines).
- No re-shoot is owed by this merge, measured: the head side moved docs and decision files only
  since the merge-base `12d7ea04` (`git diff --stat 12d7ea04 a4add03c` names
  `DECISIONS/D-0161.md`, `DECISIONS/D-0167.md` and `NEXT.md` and nothing else), so the merged
  tree's frames, manifest and templates are the base's, and the merge moves no source the
  drift arm measures. The merged head's manifest state is the base's: the union record at
  `5a7ca39c` re-dated the seven receipt-backed frames at `ee4b5c5c`, and `manifest.py check`
  reads exactly two problems, both the census pair -- the #603 debt, disclosed, not new.
- The gate at the pushed head, measured: `make verify` is green through `==> capture manifest
  contract` (56 rules) and red at `==> screenshot manifest` with exactly the two census-pair
  problems -- `lock.png` and `testlock.png`, each predating the page's move -- and
  `make: *** [Makefile:111: verify] Error 1`. That is the base head's disclosed gate and nothing
  new; the census re-take above is what turns it green. The clauses verify does not reach past
  that stop were run directly and pass: the capture manifest attack suite (33 attacks, 0
  problems, 9 hole classes listed), the empty-selection refusal (all three attack suites refuse
  both a no-match filter and the empty one), the e2e verdict self-test (24 ok, 0 failed), the
  fixture window guard, `go vet ./...`, `go build ./...` and `go test -race ./...` (every package
  ok), the version stamp (both probes ok), the dependencies guard (stdlib only), the cross-builds
  (all targets compile) and the decision-log union self-test (45 ok). `check-decisions.py` reads
  clean at the merge head (151 entries, 319 citations, debt 191 unchanged, 0 refused).

## What is still owed

- #603's farm re-take -- the census pair (`lock.png`, `testlock.png`), re-shot on a D-0130 farm
  clone at a head carrying the masthead move, union-recorded (all nine frames: a two-frame
  record demotes the seven receipt-backed page frames to carried, #1595), retrieved byte-exact
  over the agent file-read channel, and destroyed with `purge=1` plus residue verification
  (#1068). The recipe is memory #2528 (D-0156, measured twice): clone template 9001,
  `chmod 644 /etc/gitconfig`, deliver the plock binary as base64-xz chunks over `agent/exec`,
  the capture hook in kid's `.profile` gated on the tty2 `getty@tty2` autologin override
  (#1771), the SETUP and DRIVER scripts run as separate commands, Chrome from the guest's own
  apt. The window is ~64 minutes. The base's re-shoot dated the seven receipt-backed frames but
  left the census pair carried -- unchanged by this merge.
- The window mismatch -- the ~64-minute farm window does not fit a 45-minute tick
  (`FACTORY_TICK_TIMEOUT=2700`). The next dispatch must budget the window, or split staging
  across ticks the way D-0130 did, keeping the clone alive and destroying it with `purge=1`.
  This is a dispatch-budget fact for the supervisor, not a question for a reviewer.
- The merge order #604's review stated carries over verbatim: "merge #603's re-take with this
  PR (or onto `main` first), in the order #603 states." Until the re-take lands, `make verify`
  is red at `==> screenshot manifest` with exactly the two census-pair problems on this branch
  and on the base, and the same two will red on `main` once the #591 merge is in.
- #609: `APPROVED` at `fce16aa1` as of this tick's measurement (hermesvicowa,
  2026-12-25T15:25:45Z), `MERGEABLE`, rollup `UNSTABLE`. The base page's "nobody has been
  re-asked yet" is superseded by that measurement. Which ref merges belongs to the reviewer and
  the supervisor, not to a tick.
- #614's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.
- The `question` label on #614 predates this wave and is still on the PR. Label removal is not a
  tick's verb (no remove-label verb exists on this box, measured 23 Dec) -- if a human decides
  the label is stale, it comes off in the web UI.
- The PR body is stale about the stack: it describes the pre-merge state ("reset from main onto
  `90b6426`"). The PR body cannot be rewritten from this box (no body-edit verb, measured
  23 Dec), so the pr-comment on #614 supersedes those lines.
- The dispatch-versus-live-base mismatch is filed here, not resolved here: a stranger following
  the dispatch text would merge `origin/main`, which does not clear #614's CONFLICTING against
  its live base and would re-open the manifest/PNG conflicts the base resolved per D-0178.

## Constraints a stranger would break

- Do NOT start the farm re-take in a tick whose remaining window is under ~64 minutes (#2412):
  the force-kill orphans a running clone on the shared bottestfarm node. Budget the window or
  split the run first.
- Do NOT hand-edit a manifest row or synthesize a receipt (#301/#294; #1716 names it). Only new
  PNG bytes from a real run clear the drift arm. The census pair's receipts are gone on
  purpose: #589's union re-record dropped them per #1595 -- do not "repair" the pair by hand.
- The landing head must carry `f0c56779` (the masthead move). Re-verify it at action time --
  the stack head may move, and a receipt at a stale head ages again.
- No history rewrite after `manifest.py record` (#2497): the base's receipts date at `ee4b5c5c`
  (recorded at `5a7ca39c` -- this supersedes the `93eb67c6` coordinate the prior page of this
  branch carried, before `5a7ca39c` re-dated them), and an amend or rebase orphans the receipt
  chain and the drift arm then refuses the frames the record re-dated. Refine entries in a
  separate commit on top.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame, all nine
  named. A single fixture's auto-record over a committed set drops the other fixture's receipts.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules'
  hard-coded needles in the same commit: the witness reads the live table, the rules' needles
  are literals, and the gap between them is what `48b3a1b3` fixed. This merge moves no page
  source beyond what the base carries, so the needles stand as the base measured them.
- Do not push to `issue-591` (#604's APPROVED head) nor to `issue-591-merge-main` (its head
  `fce16aa1` is #609's APPROVED head): a push there spends the approval (measured 10 Nov on
  #269). This tick's push is to `issue-603` only, which carries no review.
- The manifest check reads the working tree: mid-merge it can hold frames against staged
  sources as "uncommitted change" (measured on the prior wave -- the rows clear once the merge
  commits). Do not read a mid-merge manifest run as the branch's state.