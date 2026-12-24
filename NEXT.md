# NEXT — issue-596 unit: the shell's header sticks, so the tabs stay in place while the contents scroll below them

State at push: branch `issue-596`, checkpoint `c9fb340a`, one judgement call, D-0153. PR #608 is
open against `main` at head `85e7a15d` (opened 24 Dec 2026); the second push of this tick carries
this hand-off commit on top of it. Merging and review belong to the supervisor and the reviewer,
not to a tick. The issue's line: "Currently the tab bar will scroll off-screen when scrolling
down. Make it so the tabs stay in place and only the tab content scrolls".

## What this branch shipped

- The stick (`internal/web/static/app.css`, decision D-0153): `header.masthead` becomes a sticky box
  pinned at the viewport top, opaque over the body's own `var(--bg)` token and at `z-index: 5`,
  below the skip link's focused reveal at `z-index: 10`; `#main` carries `scroll-margin-top: 12rem`
  so a fragment landing is not parked under the pinned bar. Two rules, no template byte, no script.
- The measured case for the shape, in headless Chrome 159.0.8154.58 against the real shell and
  stylesheet: the static header leaves at -9668 px (360) and -2842 px (1024) on a full scroll, the
  defect itself; pinned at 0..192 / 0..149 / 0..110 at 360 / 640 / 1024 for the whole scroll with
  the document flowing beneath; a sticky nav alone rides the header out (top -9599 at 360) because
  the nav is the header's last child and its sticky range is bounded by the title band above it;
  the un-margined skip-link landing hid 192 px of heading (`coveredBy=192`), `coveredBy=0` with
  the margin at both pins.
- The re-take (`c00a5aae`): the stylesheet move aged all nine recorded frames. Both page fixtures
  re-ran at the effect head (6/6 and 1/1 pages fit at 360 and 1024 px) and the union record
  re-dated all seven receipt-backed frames with both fixtures' receipts (`testing/capture/README.md`'s
  measured shape, #1595). `users-no-profiles.png` came back byte-identical; the other six differ by
  +/-1/255 at glyph-edge rows -- measured row-by-row on the dashboard, 7 of 1276 rows (180-182,
  212-215) -- edge blending under the header's new composite layer; the geometry is unchanged and
  the transcription witness's needles pass at this head.
- The vocabulary sync (`85e7a15d`): `internal/web/state_vocabulary_test.go`'s `layoutHooks` table
  still listed `masthead` as a class app.css does not read; the sticky rule is the first one that
  does, and the test refuses a name in two lists. One line out of the table; `go test -race
  ./internal/web/` green after it.

## The gate at this head

- `make verify` runs every clause green up to and including the capture refusal contract (91
  refusal rules) and the capture manifest contract (56 rules), then halts at `==> screenshot
  manifest` with exactly two problems -- the census pair, `lock.png` and `testlock.png`, carried
  and aged by this branch's stylesheet move (#603).
- The clauses after the manifest were run individually at this head and are green: the capture
  manifest attack suite, the empty-selection refusals on all three attack suites, the e2e verdict
  self-test, the fixture window guard, `go vet`, `go build`, `go test -race ./...` (every package
  ok after the vocabulary sync, zero race reports), the two-stage version stamp, dependencies
  (stdlib only), the three cross-builds, and the decision-log union contract.

## What is still owed

- The farm re-take of the census pair by D-0130's testfarm route, tracked as #603: this branch's
  `app.css` move ages the same two frames, so the re-take has to land at a head that carries every
  masthead-adjacent move -- the ordering shape #593's PR body describes -- or the pair ages again
  on the second merge. Until it lands the manifest check is red on exactly those two rows, the
  evidence rather than a cover-up.
- The merge of #608 is the supervisor's, gated on that re-take like #604 and #605 are; both of
  those open PRs touch the same stylesheet and shell, so the merge order across the three is the
  supervisor's call, not this tick's.
- Review of #608.
