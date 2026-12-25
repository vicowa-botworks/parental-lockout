# NEXT — issue-596 unit: the shell's header sticks, so the tabs stay in place while the contents scroll below them

State at push: branch `issue-596`, checkpoint `6d2b8af4` (pre-D-0163), the conflict resolution and
its re-shoot, D-0163. PR #608 is open against `main`; head `baf57e80` was human-APPROVED
(hermesvicowa, 2026-12-24T19:24:33Z) and this tick's conflict-resolution push burns that approval
-- the measured shape D-0155 and D-0162 named, unrecoverable by any verb the unit has -- so the
pull request returns to review behind the resolution, and the burn is named on the PR after the
push. Merging and review belong to the supervisor and the reviewer, not to a tick. The issue's
line: "Currently the tab bar will scroll off-screen when scrolling down. Make it so the tabs stay
in place and only the tab content scrolls".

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
- The vocabulary sync (`85e7a15d`): `internal/web/state_vocabulary_test.go`'s `layoutHooks` table
  still listed `masthead` as a class app.css does not read; the sticky rule is the first one that
  does, and the test refuses a name in two lists. One line out of the table; `go test -race
  ./internal/web/` green after it.
- The re-takes: the stylesheet move aged all nine recorded frames, and the merge with main aged the
  set again -- it lands the opaque sticky rule into app.css, a source every frame renders from. The
  original re-take (`c00a5aae`) re-ran both page fixtures and union-recorded the seven
  receipt-backed frames (`testing/capture/README.md`'s measured shape, #1595); `users-no-profiles.png`
  came back byte-identical and the other six differ by +/-1/255 at glyph-edge rows -- measured
  row-by-row on the dashboard, 7 of 1276 rows (180-182, 212-215) -- edge blending under the
  header's new composite layer. The merge-head re-shoot (`b56f2e50`, after D-0163's merge) re-took
  the seven page frames off a binary built at the merge head -- the templates are go:embed, so the
  binary must be built from the current sources and `fixture.sh` refuses older ones -- and
  union-recorded all nine, with no history rewrite after the record (#2497): measured
  pixel truth, sha256 before vs after -- profiles, profiles-refused and users moved, their
  pre-bytes being main's masthead-absent frames, while audit, dashboard, settings and
  users-no-profiles came back byte-identical.

## The conflict and its resolution (D-0163)

PR #608 came back CONFLICTING/DIRTY against main: five conflicts -- `NEXT.md`,
`docs/screenshots/360/manifest.json`, and the three PNGs both sides re-took (`profiles.png`,
`profiles-refused.png`, `users.png`). The resolution (checkpoint `6d2b8af4`, merge `c4ad094a`)
takes D-0162's shape:

- The manifest and the three conflicted PNGs take main's side -- the side whose `png_sha256` agrees
  with the resolved bytes (measured at the checkpoint: main's manifest 3 identity mismatches against
  the merged tree, this branch's 6). The merge commit's manifest disagrees with the merged tree on
  three frames -- audit, dashboard, settings, this branch's re-shoot bytes landing clean against
  main's record -- the measured shape `baf023be` (four) and `141e2440` (two) shipped; the re-shoot
  is what makes the committed tree honest.
- `NEXT.md` takes this branch's side and is rewritten as this hand-off -- the precedent's ordering:
  the page lands in the commit after the re-shoot.
- The auto-merge carries both intents: the masthead rule (`internal/web/static/app.css:60`) beside
  main's 70 px time box (`internal/web/static/app.css:516`), main's columnless users markup, and
  this branch's vocabulary-table sync.
- The merge shifted three decision-log citations with the masthead rule -- D-0150's and D-0155's
  app.css pointers (477 to 515, 478 to 516, both measured) -- re-aimed in the merge commit, with
  POINTER_DEBT holding at 191.
- `manifest.py check` at the merge measured 15 problems across all nine frames -- identity on three,
  staleness on all, the census pair included; the re-shoot and union record left 7 stated and
  current and exactly 2 problems -- the census pair, carried.

## The gate at this head

- `make verify` runs every clause green up to and including the capture refusal contract (91
  refusal rules) and the capture manifest contract (56 rules), then halts at `==> screenshot
  manifest` with exactly two problems -- the census pair, `lock.png` and `testlock.png`, carried
  and aged by the merge landing the masthead rule into app.css (#603).
- The clauses after the manifest were run individually at this head and are green: the capture
  manifest attack suite (33 attacks, 0 problems, 9 hole classes recorded as findings), the
  empty-selection refusals on all three attack suites (6 of 6), the e2e verdict self-test (24 ok),
  the fixture window guard, `go vet`, `go build`, `go test -race ./...` (all 13 packages ok,
  `internal/web` 134.8 s, zero race reports), the two-stage version stamp, dependencies (stdlib
  only), the three cross-builds (linux/amd64, darwin/arm64, windows/amd64), and the decision-log
  union contract (45 ok).

## What is still owed

- The farm re-take of the census pair by D-0130's testfarm route, tracked as #603: the merge lands
  the masthead rule into app.css, a source the pair renders from, so the pair ages here for the
  first time since the farm re-take (`7810f52a`, D-0156) -- the re-take has to land at a head that
  carries every masthead-adjacent move, the ordering shape the PR body describes, or the pair ages
  again on the next merge. Until it lands the manifest check is red on exactly those two rows, the
  evidence rather than a cover-up.
- The merge of #608 is the supervisor's. #604 is open and CONFLICTING against main as this one was,
  and its review carries the same ordering constraint -- #603's re-take must land with or before it;
  #605 merged at `d4800a2f` carrying the 70 px rule this branch composes with. The merge order
  across the open neighbours is the supervisor's call, not this tick's.
- Review of #608: the approval at `baf57e80` is burned by this push; the pull request returns to
  review behind the resolution.