# NEXT — issue-603 unit: the #614 conflict resolves in place on the stack -- the #591 line's advance lands under the #603 deferral record, and the census re-take stays owed to a unit with the window

State at push: branch `issue-603`; the head is a docs follow-up on top of the merge commit
`cc96d703` (of `72c3b08f`, this branch's prior head, and `12d7ea04`, the head of
`issue-591-merge-main`, the base PR #614 is open against). The merge carries the D-0167 entry and
the first version of this page; this follow-up carries the measured gate verdict below. The
dispatch (`conflict:614`) text named
`origin/main` as the base; the live API answers `baseRefName=issue-591-merge-main` (read twice at
the tick) and the supervisor's journal queued the merge of `origin/issue-591-merge-main`
(`CONFLICT-UNRESOLVED ... UNION-REFUSED reason=no-log-conflict ... (NEXT.md)`, probed at 00:55,
02:41 and 04:28 on 25 Dec). Only the base merge clears the CONFLICTING: `main@4be09ba8` does not
carry `12d7ea04`, so a merge of main alone would leave #614 CONFLICTING against its base and would
reopen the census re-take question D-0161 deferred. The push spends no approval: #614 carries no
review (`reviewDecision` empty, read at dispatch), so unlike the burns D-0155, D-0162 and D-0164
record there is nothing to consume.

## What this branch shipped

- The stack and the deferral record (carried from `72c3b08f`, unchanged): `issue-603` stands at
  the head the census re-take must land on, and D-0161 (`374bdeee`) records the deferral -- the
  measured ~64-minute farm window (D-0130 08:41-09:45; #586) against the tick ceiling, the
  landing-point evidence (`f0c56779` not on main), and what lost.
- The merge (this commit): the base branch's advance -- the merge of `main@b46ff42e` (`93eb67c6`:
  the accounts page's "Why not" column drop meets the masthead move), the post-merge re-shoot of
  the two /users frames with the union record re-dating all seven receipt-backed frames at
  `93eb67c6` (`23fdb19e`), and the base hand-off (`12d7ea04`) -- lands under the deferral record.
  The one conflict, `NEXT.md`, resolves to this branch's side and is rewritten here as this unit's
  hand-off, carrying forward every line of the base side's page that is still true (D-0164's
  resolution shape; the #337 rule against dropping another unit's in-flight lines).
- No re-shoot is owed by this merge, measured: the head side moved docs only since the stack point
  `90b64226` (`git diff --stat 90b64226..72c3b08f` names `DECISIONS/D-0161.md` and `NEXT.md` and
  nothing else), so the merged tree's frames, manifest and templates are the base's, and the merge
  moves no source the drift arm measures. Merge commits do not count for `newest_commit` (D-0164's
  measurement), so the merged head's gate is the base head's gate: red at `==> screenshot manifest`
  on exactly the two census-pair problems, the #603 debt, and green on everything the base's CI
  measured green at `12d7ea04`.
- The gate at the pushed head, measured: `make verify` is green through `==> capture manifest
  contract` (56 rules) and red at `==> screenshot manifest` with exactly the two census-pair
  problems -- `lock.png` and `testlock.png`, each predating the page's move to `f0c56779` -- and
  `make: *** [Makefile:111: verify] Error 1`. The clauses verify does not reach past that stop were
  run directly and pass: the manifest attack suite (33 attacks, 0 problems), the e2e verdict
  self-test (24 ok, 0 failed), the fixture window guard, `go vet ./...`, `go build ./...` and
  `go test -race ./...` (every package ok). That is the base head's gate and nothing new; the
  census re-take above is what turns it green.

## What is still owed

- #603's farm re-take -- the census pair, re-shot on a D-0130 farm clone at a head carrying the
  masthead move, union-recorded (all nine frames: a two-frame record demotes the seven
  receipt-backed page frames to carried, #1595), retrieved byte-exact over the agent file-read
  channel, and destroyed with `purge=1` plus residue verification (#1068). The recipe is memory
  #2528 (D-0156, measured twice): clone template 9001, `chmod 644 /etc/gitconfig`, deliver the
  plock binary as base64-xz chunks over `agent/exec`, the capture hook in kid's `.profile` gated on
  the tty2 `getty@tty2` autologin override (#1771), the SETUP and DRIVER scripts run as separate
  commands, Chrome from the guest's own apt. The window is ~64 minutes.
- The window mismatch -- the ~64-minute farm window does not fit a 45-minute tick
  (`FACTORY_TICK_TIMEOUT=2700`). The next dispatch must budget the window, or split staging across
  ticks the way D-0130 did ("staged in-guest ... by the prior tick"), keeping the clone alive and
  destroying it with `purge=1`. This is a dispatch-budget fact for the supervisor, not a question
  for a reviewer.
- The merge order #604's review stated carries over verbatim: "merge #603's re-take with this PR
  (or onto `main` first), in the order #603 states." Until the re-take lands, `make verify` is red
  on this branch at `==> screenshot manifest` with exactly the two census-pair problems, and the
  same two will red on `main` once the #591 merge is in.
- #609's own conflict -- #609 (base `main`, head `12d7ea04`) is human-`APPROVED` but
  CONFLICTING/DIRTY against `main@4be09ba8`; resolving that is its own unit, not this one's. When
  it lands, `main` carries the masthead move and this stack. Its approval at `12d7ea04` stands, and
  a push to that ref would spend it.
- #614's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.
- The PR body is stale about the stack: it describes the pre-merge state ("reset from main onto
  `90b6426`"). The PR body cannot be rewritten from this box (the gh shim has no body-edit verb,
  measured 23 Dec), so the pr-comment on #614 supersedes those lines.
- The dispatch-versus-live-base mismatch is filed here, not resolved here: a stranger following the
  dispatch text would merge `origin/main`, which does not clear #614's CONFLICTING against its
  live base and would re-open the census re-take this tick's budget forbids starting (#2412).

## Constraints a stranger would break

- Do NOT start the farm re-take in a tick whose remaining window is under ~64 minutes (#2412): the
  force-kill orphans a running clone on the shared bottestfarm node. Budget the window or split the
  run first.
- Do NOT hand-edit a manifest row or synthesize a receipt (#301/#294; #1716 names it). Only new PNG
  bytes from a real run clear the drift arm. The census pair's receipts are gone on purpose: #589's
  union re-record dropped them per #1595 -- do not "repair" the pair by hand.
- The landing head must carry `f0c56779` (the masthead move). Re-verify it at action time -- the
  #591 stack head may move, and a receipt at a stale head ages again.
- No history rewrite after `manifest.py record` (#2497): the base's receipts date at `93eb67c6`,
  and an amend or rebase orphans the receipt chain and the drift arm then refuses the frames the
  record re-dated. Refine entries in a separate commit on top.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame, all nine
  named. A single fixture's auto-record over a committed set drops the other fixture's receipts.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules' hard-coded
  needles in the same commit: the witness reads the live table, the rules' needles are literals,
  and the gap between them is what `48b3a1b3` fixed. This merge moves no page source beyond what
  the base carries, so the needles stand as the base measured them.
- Do not push to `issue-591` (its head `fa962c0b` is #604's APPROVED head) nor to
  `issue-591-merge-main` (its head `12d7ea04` is #609's APPROVED head): a push there spends the
  approval (measured 10 Nov on #269). This tick's push was to `issue-603` only, which carries no
  review.
- The manifest check reads the working tree: mid-merge it holds the two /users frames against the
  staged `users.tmpl` as an "uncommitted change" (4 problems at the resolved-but-uncommitted tree;
  the two /users rows clear once the merge commits, measured). Do not read a mid-merge manifest run
  as the branch's state.