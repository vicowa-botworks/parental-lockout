# NEXT — issue-582 unit: the close-out sweep lands, recovered from the quarantine stash, and the two profiles frames are re-captured

State at push: branch `issue-582` on top of `e6a9efab` (#582's removal), one checkpoint
`2c5af280`, and one judgement call, D-0143: recovering the previous tick's quarantined
close-out WIP -- apply the supervisor's `stash@{0}`, revert the single live mutant it
carried (W221 in `internal/web/profiles.go`), and clear the dead run's mutation journal by
hand after proving the tree clean. The gate verdict and the red/green evidence ride the
pull-request body, not this file.

## What this branch shipped

- The close-out sweep the review on #585 named: the test battery off `Profile.Timezone`
  (21 files), the mutation anchors in `scripts/mutations/web.json` and
  `scripts/mutations/schedule.json` re-anchored to the post-removal surface, the docs
  (`README.md`, `docs/cli.md`, `docs/setup.md`, `docs/PLAN.md`), the two stale comments
  (`internal/enforce/enforce.go`, `cmd/plock/status.go`), and the e2e and capture fixtures
  off the profile `timezone` key -- including `testing/capture/workflow.py`'s walks of the
  retired `/profiles/{id}/timezone` route, which this unit finished after the recovery:
  the quarantine stopped short of `testing/capture/`, so the unusable-zone create refusal,
  the timezone Local refusal and the move phase are gone from the walk, and the fixture
  configs' `timezone` keys are gone with it.
- `DECISIONS/D-0143.md`: the recovery route, its measurements (73 of the journal's 77
  recorded files identical to the dispatched tree; the stash matching the journal's
  originals on every recorded file but one, whose delta is exactly W221), and what lost.
- `docs/screenshots/360/`: `profiles.png` and `profiles-refused.png` re-captured at the
  post-removal surface and the manifest re-recorded as a union of the `pages` and
  `pages-noprof` receipts, because a plain record would drop the other fixture's receipt
  block; `manifest.py check` is green (9 frames current, 2 carried).
- Measured after the sweep: `go vet ./...` clean, `go test ./...` green,
  `scripts/check-mutations.py` green over all 842 mutants in 11 sets.

## What is still owed

- The PR's CI legs re-run on the new head: `verify` and `mutation sets` were red at
  `e6a9efab`. This push is expected to clear both, but the CI legs are the verdict, not
  this page.
- The review on #585 is `CHANGES_REQUESTED`; only a fresh review clears it. The sweep
  answers every blocking item the review named; the two stale screenshot frames were the
  last red the local gate still held before this push.