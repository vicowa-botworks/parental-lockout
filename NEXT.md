# NEXT — issue-593 unit: PR #605's second conflict with main is resolved — #613's column drop meets the 70 px time boxes, the merged tree is re-shot, and all nine frames stand receipt-backed

State at push: branch `issue-593`, checkpoint `29e5f76b`, one judgement call, D-0162. The dispatch
named PR #605 CONFLICTING/DIRTY against `main` a second time and ordered it resolved in place,
keeping both intents; main had advanced past the branch's point with #613's removal of the accounts
page's "Why not" column (`5ddbfab0`) and its re-shoot of the two /users frames without it. A
conflicting branch admits no other move for a unit — no rebase, no force-push available — and a
replacement stacked branch would leave #605 dirty forever, which is the defect named, so the
resolution rides here: the merge of origin/main (`b46ff42e`) landed as `baf023be` (D-0162) and the
post-merge re-shoot + union record as `1c2b8278`. PR #605's head `7810f52a` was human-APPROVED when
this dispatch arrived, and the conflict-resolution push burns that approval — unrecoverable by any
verb the unit has, the review reads DISMISSED — so the pull request waits on review behind this
resolution (D-0155 and D-0162 both name the cost). Merging and review belong to the supervisor and
the reviewer, not to a tick.

## What this branch shipped

- The merge (`baf023be`, D-0162): the conflicts divide by kind. `NEXT.md` and
  `docs/screenshots/360/manifest.json` are texts both sides rewrote — this branch's issue-593
  hand-off and nine-frame union record against issue-600's hand-off and main's seven-frame
  re-dating at `5ddbfab0`. The two /users frames carry no conflict: the branch's copies are
  byte-identical to the merge base, so main's no-column bytes land clean and `users.tmpl` takes
  main's side clean with them. The manifest resolves to main's side for the measured mechanical
  reason D-0155 named: the merged on-disk bytes for the two /users frames are main's no-column
  bytes, and main's manifest is the side whose `png_sha256` agrees with them. `NEXT.md` resolves to
  this branch's side and is rewritten here as this unit's hand-off, carrying forward issue-600's
  still-true lines (#337).
- The re-shoot (`1c2b8278`): the merge moves the two /users frames' source (`users.tmpl` at
  `5ddbfab0`), so the drift arm owes them a receipt from a commit at or after the merge, and only a
  real run can give it. Both page fixtures re-ran headless at the merge head (6/6 and 1/1 pages fit
  at 360 and 1024 px, the #202 census holding), and the union record names all nine — one
  `--fixture-env` per fixture, `--shot` on every receipt-backed frame (#1595's measured shape,
  D-0156's what-lost): the seven page frames off fresh host receipts, the census pair off the
  surviving farm receipts in `testing/capture/runs/`.
- The census pair owed no farm re-take this time — unlike D-0155's merge, which aged it and sent its
  re-take to #603's farm run. This merge moves no source the census pair renders from
  (`lock.tmpl`, `testlock.tmpl`, `page.tmpl`, `app.css` all untouched on main's side), its pixels
  did not move, and its farm receipts survive on disk for the record to re-stamp from; a farm run
  would spend the ~64-minute data-plane window (#2037, #586) to re-prove unchanged pixels.
- The pixel truth, measured by sha256 of every file before and after the re-shoot, not by eye: all
  nine PNGs are byte-identical across the run — the merged tree renders exactly the committed bytes.
  This branch's 70 px rule applies only to `.time-input` elements, which live in `profiles.tmpl`
  alone (measured: the class names two matches, both in `profiles.tmpl`), so the accounts page —
  main's columnless markup — renders main's no-column bytes unchanged, and the five sibling page
  frames come back byte-stable.
- The gate: `make verify` measured at `1c2b8278` — every clause green including the screenshot
  manifest (`manifest.py check` rc=0: 9 photographs current, all nine receipt-backed) and the
  decision-log contract; the CI rollup on the pushed head is the pending measurement.

## What is still owed

- PR #605 waits on review: the approval was burned by the conflict-resolution push (D-0155, D-0162),
  and the review now reads DISMISSED. Reviewer assignment is the supervisor's path, not a tick's.
- The CI rollup on the new head is the pending measurement; the rollup's verdict is the run's, not
  this page's claim. The review verdict and the merge belong to the reviewer and the supervisor.
- #603 tracks the farm re-take of the census pair; this branch's instance landed at the previous
  push and stands green here off the surviving receipts. The #591 stack still needs the pair at its
  own head, or inherits it by merge order with the re-take branch last — until then #603 stays open
  behind that fact.
- The issue stays open behind `Refs #593` until the whole delivery lands.

## Constraints a stranger would break

- The width override must stay `width: 70px`, never `max-width: 70px`: a max-width override makes
  the two time boxes resolve to a second computed max-width on the page, and the #202 census arm in
  `testing/capture/pages.py` refuses `/profiles` outright (D-0150's what-lost arm, measured not
  preferred).
- The re-take route is the only honest one: a manifest receipt must come from a real capture run
  (union record per #1595, `--out` publish then `record` in the same sitting), never a hand-edited
  row — that is the invention #301/#294 refused and #1716 names. A two-frame record demotes the rest
  to carried (D-0156's what-lost, measured on this branch), so the record names all nine.
- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/` (the
  receipts re-dated at the current HEAD) and leaves `docs/screenshots/360/` untouched. The committed
  set moves only through the driver's publish (`--out docs/screenshots/360 --overwrite`).
- Build the binary before every re-take (`go build -o plock ./cmd/plock`): templates are go:embed,
  so a stale binary serves the page it was built from and the browser photographs what the daemon
  said. `plock` at the tree root, `testing/capture/runs/` and `bin/` are gitignored.
- The receipt's head must stay reachable: no history rewrite (amend or rebase) after `record` — it
  orphans the receipt chain and the drift arm then refuses the frames it re-dated (measured 24 Dec
  on this branch, #2497). Refine in a separate commit on top.
- The census pair ages again on ANY commit that moves a screenshot source (`app.css`, `page.tmpl`, a
  page template the pair renders from): the drift arm refuses a carried frame whose page moved, and
  no unit verb re-shoots those two frames on this host — every logind session here is
  tty/unspecified while the locker rule accepts ksmserver on X11 or kwin_wayland (#2037). The next
  re-take needs the farm route again (D-0156, D-0130).
- A stray untracked directory inside this tree halts the whole queue (#415), so throwaway probes go
  in `$FACTORY_SCRATCH` and nowhere in the tree.