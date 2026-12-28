# NEXT — issue-601 unit: the second conflict merge of origin/main lands #614's census re-take beside the dashboard rework, the seven receipt-backed frames are re-vouched at the merge head, and the census pair ages again against this branch's app.js

State at push: branch `issue-601`; the head is the hand-off commit on top of the re-shoot
`c474960a`, which sits on the merge `cbdea8d2` (of this branch's prior head `3a716e77`'s
lineage and `origin/main` `2ceec2a6`). The merge carries the D-0183 entry (filed in the
merge commit itself, D-0176's shape) and resolves the three measured conflicts --
`NEXT.md`, `docs/screenshots/360/dashboard.png`, `docs/screenshots/360/manifest.json` --
all to main's side; the re-shoot re-vouches the merged tree's frames; this page sits after
them. The dispatch (`conflict:615`) named `origin/main` as the base and the live API
agrees (`baseRefName=main`, measured at this tick), so the merge that clears the
CONFLICTING is the one against main, and it is done: `git merge-tree` at the pushed head
answers clean. The push spends the approval hermesvicowa gave at `6a2d577e` -- the
reviewer's own review named the merge seam it would have to cross ("Approving the code
and the resolution. The merge itself stays gated on the census-pair re-take (#603)"),
and the pr-comment on #615 discloses it. The issue's four items stand as the prior page
of this branch recorded them: the bonus dropdown applies on change, "none" posts nothing,
"Unlock" replaces "Until the window ends", and the Lockout column answers with the
household's clock.

## What this branch shipped

- The four items (carried, unchanged): `internal/web/templates/dashboard.tmpl`,
  `internal/web/static/app.js`, `internal/dashboard/dashboard.go` -- the dropdown's change
  listener posts through the hidden-field CSRF path, choosing a duration IS the grant, and
  the lockout cell answers a bonus row's end ahead of the "scheduled, not enforced" gap.
- The first conflict resolution (carried, D-0176): the merge `c2b8d243` of `d877473b` and
  the re-shoot `f0ef89b3` that re-vouched the merged tree then; the reviewer's APPROVED at
  `6a2d577e` grades that resolution sound.
- This merge (D-0183): `origin/main` at `2ceec2a6` -- the #591 masthead name row (#609) and
  the census pair's farm re-take (`a2af2ece`/#614, manifest green across all nine frames at
  its own head) -- merged into the branch. The code auto-merged with no conflict; the three
  conflicts resolved to main's side for the mechanical reason D-0155 states and D-0182's
  sixth merge took: main's manifest is `capture-manifest/2` with all nine frames
  receipt-backed at `55027a86` and its `png_sha256` agrees with the merged tree's disk on
  every frame, while this branch's manifest predates the re-capture. `dashboard.png` was
  the one frame both sides re-shot; the merge carries main's bytes and the merged head is
  red on it by construction until the re-shoot.
- The re-shoot at the merge head (`c474960a`, measured): the pages fixture and the
  no-profiles fixture re-shot the merged tree at `cbdea8d2`; six of the seven
  receipt-backed frames came back byte-identical and `dashboard.png` moved
  (74842 -> 68447 bytes -- the merged dashboard renders the bonus-time dropdown under
  main's name-row shell, bytes no earlier receipt vouched for). The union record (#1595:
  one `--fixture-env` per fixture, `--shot` on every receipt-backed frame) re-dated all
  seven at the merge head from the fresh receipts. The census pair stays carried: `app.js`
  is one of their sources and this branch moves it, so main's farm record cannot vouch the
  merged tree.
- The gate at the pushed head, measured: `manifest.py check` reads exactly the two
  census-pair problems (`lock.png` and `testlock.png`, each predating the page's move to
  `cbdea8d2`) and nothing else -- the disclosed #603 debt, not new. The full `make verify`
  verdict at the pushed head is the CI rollup's to answer; this page claims only the
  manifest leg and the legs measured directly below.

## What is still owed

- #603's farm re-take -- the census pair (`lock.png`, `testlock.png`), re-shot on a D-0130
  farm clone at a head carrying BOTH the masthead move and this branch's `app.js`
  (the landing head must carry `cbdea8d2` or later), union-recorded (all nine frames: a
  two-frame record demotes the seven receipt-backed page frames to carried, #1595),
  retrieved byte-exact over the agent file-read channel, and destroyed with `purge=1` plus
  residue verification (#1068). The recipe is memory #2528 (D-0156, measured twice): clone
  template 9001, `chmod 644 /etc/gitconfig`, deliver the plock binary as base64-xz chunks
  over `agent/exec`, the capture hook in kid's `.profile` gated on the tty2
  `getty@tty2` autologin override (#1771), the SETUP and DRIVER scripts run as separate
  commands, Chrome from the guest's own apt. The window is ~64 minutes.
- The window mismatch -- the ~64-minute farm window does not fit a 45-minute tick
  (`FACTORY_TICK_TIMEOUT=2700`). The next dispatch must budget the window, or split staging
  across ticks the way D-0130 did, keeping the clone alive and destroying it with `purge=1`.
  This is a dispatch-budget fact for the supervisor, not a question for a reviewer.
- #615: `APPROVED` at `6a2d577e` as of this tick's measurement, now spent by the push; the
  pull request returns to review behind this resolution. The `question` label from the
  #2499 park predates this wave and is still on the PR. Label removal is not a tick's verb
  (no remove-label verb exists on this box, measured 23 Dec) -- if a human decides the
  label is stale, it comes off in the web UI. Which ref merges belongs to the reviewer and
  the supervisor, not to a tick.
- The merge order #604's review stated carries over verbatim: "merge #603's re-take with
  this PR (or onto `main` first), in the order #603 states." Until the re-take lands,
  `make verify` is red at `==> screenshot manifest` with exactly the two census-pair
  problems on this branch, and the same two red on any head that moves a census source
  without re-taking the pair.
- The #603 unit's own page (`issue-603` branch, carried here per #337): its dispatch-versus-
  live-base mismatch note about #614 is now stale -- #614 merged (`a2af2ece` is on main,
  measured) -- but its census re-take debt is the same debt this page names above, now
  aging against a head that must also carry this branch's `app.js`.

## Constraints a stranger would break

- Do NOT start the farm re-take in a tick whose remaining window is under ~64 minutes
  (#2412): the force-kill orphans a running clone on the shared bottestfarm node. Budget
  the window or split the run first.
- Do NOT hand-edit a manifest row or synthesize a receipt (#301/#294; #1716 names it). Only
  new PNG bytes from a real run clear the drift arm. The census pair's carried entries are
  the honest state until the farm run lands -- do not "repair" the pair by hand.
- The landing head must carry `cbdea8d2` (this merge) -- a receipt at a stale head ages
  again, and the census pair's re-take must stand at a head carrying both the masthead
  move and this branch's `app.js`. Re-verify at action time.
- No history rewrite after `manifest.py record` (#2497): the receipts date at `cbdea8d2`
  (recorded at `c474960a`), and an amend or rebase orphans the receipt chain and the drift
  arm then refuses the frames the record re-dated. Refine entries in a separate commit on
  top.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A
  single fixture's auto-record over a committed set drops the other fixture's receipts --
  measured this tick: the pages-noprof auto-record carried #302 notes on the three frames
  the first fixture's run had already re-shot, until the union record named all seven.
- A re-transcription of `_NAV_ROWS`/`NAV_HEADER` must update the refusal-contract rules'
  hard-coded needles in the same commit: the witness reads the live table, the rules'
  needles are literals, and the gap between them is what `48b3a1b3` fixed. This merge
  moves no page source beyond what the two sides carried, so the needles stand as measured.
- Do not push to `issue-591`, `issue-591-merge-main` (#609's APPROVED lineage) nor
  `issue-603` (the census re-take's landing branch) without reading their review state
  first: a push there spends an approval (measured 10 Nov on #269). This tick's push is to
  `issue-601` only, and its approval burn is disclosed on #615.
- The manifest check reads the working tree: mid-merge it can hold frames against staged
  sources as "uncommitted change" (measured on the prior wave -- the rows clear once the
  merge commits). Do not read a mid-merge manifest run as the branch's state.