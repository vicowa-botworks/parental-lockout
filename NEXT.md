# issue-620 -- the countdown keeps the until time; the census wall is the only red, and the re-take is owed

Written by the `unclaimed:620` unit at head `fbfcc6b6`, executing D-0185 (the countdown
shape) and delivering #620. The previous wave's hand-off is this file's revision at
`44affacd`; the ones before it are in git history.

## What this wave did

- **#620 fixed, measured on both sides.** `renderCountdowns` in
  `internal/web/static/app.js` replaced the `<time data-unix>` element's whole text with
  the bare delta on its first pass, so the held row read "Locked out until 7h 11m" -- a
  duration wearing an "until"'s sentence. The fix caches the server's clock into
  `data-clock` on the first pass and re-prints it beside the wait on every pass after.
  Direct measurement, headless Chrome against the rendered cell shape: the old script
  returns `10m 57s` where the server wrote `05:30`; the served fixed script returns
  `05:30 (wait 10m 57s)` with `data-clock="05:30"` on the element. The probe fixture is
  gone with the tick's scratch; the measurement is reproducible from `D-0185`'s Refs line.
- **The pin is a needle test on the served script** --
  `internal/web/lockout_countdown_test.go`, `TestTheLockoutCountdownKeepsTheUntilTime`,
  for the reason #601's applier pin is one: the gate has no JavaScript runtime, and the
  script is the only place the defect lives. The old defect line is pinned absent as well.
  Four tests green in `internal/web` at the commit: the new pin, the applier pin, and both
  lockout-cell pins from #601.
- **D-0185 records the shape and what lost**, including the ticket's colon: the title
  writes "locked out until" with no colon while both body lines carry one, the page has
  never rendered one, and the cell's prefix is pinned at
  `internal/web/dashboard_override_form_test.go:314` -- the colon is the ticket author's
  punctuation in both lines, not a string the fix owes.
- **The gate at the commit**: every `make verify` clause green through `capture manifest
  contract`; the sole red is `==> screenshot manifest`, 9 problems -- `internal/web/static/app.js`
  is a source of every manifest entry, so moving it puts all nine frames on the drift arm
  until they are re-taken. That red is structural for any source change and is disclosed on
  the pull request; nothing past it was measured this tick because the gate halts there.

## What is still owed

- **The nine-frame re-take, the census pair first.** The farm route is the only one for
  `lock.png`/`testlock.png` (D-0130's recipe, clone template 9001 on bottestfarm, the
  ~64-minute data-plane window -- it does not fit a 45-minute tick, and #2412's hard stop
  forbids starting it near the ceiling: a force-kill mid-operation leaves a running clone
  on a shared node). The other seven frames re-shoot from the page fixtures on any host
  with Chrome, per `testing/capture/README.md`. Until the re-take lands, `manifest.py
  check` is red on the drift arm for all nine and `make verify` halts there; the pull
  request discloses it and the supervisor merges on review, not on a green manifest.
- **The pull request is open, unreviewed, and its reviewer list is the supervisor's to
  fill** -- requesting the review is not this unit's verb.
- **The cell is longer than the frames show.** `05:30 (wait 7h 10m)` wraps further at
  360 px than the committed `dashboard.png` depicts; the re-take is what puts the new
  shape on film. If a reviewer wants the parenthetical reworded (the ticket writes
  "11 minutes remaining"; D-0185 chose "wait 10m 57s" in the product's existing duration
  format), that is a one-line change in `renderCountdowns` plus the needle test -- named
  here so it is a decision, not a surprise.
- **A prior tick's work was wiped by a service restart and reconstructed from its log.**
  The 22:25Z tick on this unit died mid-decision-phase with the fix, the entry and the
  test uncommitted; this wave rebuilt all three from the tick log and re-measured every
  claim against the live tree. Nothing from that tick survived except the checkpoint
  `875493bc`, which is this branch's pre-D-0185 checkpoint and D-0185's Checkpoint field.

## Constraints a stranger would break

- Do not re-shoot the census pair inside a tick with under ~64 minutes of budget left
  (#2412). Do not synthesize receipts for frames no run shot (#301/#294's invention rule).
- `internal/web/static/app.js` is a source of every manifest entry: any move of it re-ages
  all nine frames at once. Plan the re-take around that, not frame by frame.
- The served script is pinned by needle tests; changing `renderCountdowns`' text means
  updating `internal/web/lockout_countdown_test.go` in the same commit.