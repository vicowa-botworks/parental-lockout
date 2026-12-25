# NEXT — issue-596 unit: the shell's header sticks; this wave merges main's settings column in and hands the merge back resolved

State at push: branch `issue-596`, checkpoint `a7e54b04` (pre-D-0169), the merge resolution and
D-0169. PR #608 is open against `main`; its head `bf43293b` was human-APPROVED (hermesvicowa,
2026-12-25T01:45:22Z) and this tick's conflict-resolution push burns that approval -- the measured
shape D-0155, D-0162 and D-0163 named, unrecoverable by any verb the unit has -- so the pull request
returns to review behind the resolution, and the burn is named on the PR after the push. Merging and
review belong to the supervisor and the reviewer, not to a tick. The issue's line: "Currently the tab
bar will scroll off-screen when scrolling down. Make it so the tabs stay in place and only the tab
content scrolls".

## What this branch is

The sticky masthead (D-0153): `header.masthead` becomes a sticky box pinned at the viewport top,
opaque over the body's own `var(--bg)` token and at `z-index: 5`, below the skip link's focused
reveal; `#main` carries `scroll-margin-top: 12rem` so a fragment landing is not parked under the
pinned bar. Two rules, no template byte, no script. The vocabulary sync (`85e7a15d`) keeps
`internal/web/state_vocabulary_test.go`'s `layoutHooks` table honest -- the sticky rule is the first
one that reads a name in it. The census pair (`lock.png`, `testlock.png`) is carried from the farm
re-take `7810f52a` (D-0156) because it needs a lockable session this host cannot give (#2037, #603).

## This wave: the merge with main's settings column (D-0169)

PR #608 came back CONFLICTING/DIRTY against main: three conflicts -- `NEXT.md`,
`docs/screenshots/360/manifest.json`, and `settings.png` -- narrower than D-0163's five, because
main's ten commits touch one product source, `settings.tmpl` (#597's enforcement column), and nothing
else. The resolution (checkpoint `a7e54b04`, merge `053ac799`, decision D-0169) takes this side:

- The manifest and `settings.png` take this branch's side -- the side whose `png_sha256` agrees with
  the merged tree's disk on every frame but settings (zero mismatches measured; main's carries five),
  because the auto-merge kept this branch's masthead-carrying bytes for the five page frames.
- `NEXT.md` takes this branch's side and is rewritten as this hand-off.
- The auto-merge carries both intents: the masthead rule (`internal/web/static/app.css:60`) beside
  main's 70 px time box (`internal/web/static/app.css:516`), and `settings.tmpl` is exactly main's
  column layout.
- The merge aged two of D-0154's live citations with this branch's own moves --
  `internal/web/state_vocabulary_test.go` 424 to 423 and `internal/web/static/app.css` 605 to 643,
  both measured -- re-aimed in the merge commit, with POINTER_DEBT holding at 191.

## The gate at this head

- `python3 testing/capture/manifest.py check` at the merge measures 3 problems: `settings.png` drift
  (last photographed at `c4ad094a`, the merged page has moved to `053ac799` -- the re-shoot is owed,
  see below), and the census pair `lock.png` / `testlock.png` carried and aged by the masthead rule
  landing in app.css (#603).
- `make verify` halts at `==> screenshot manifest` with exactly those 3; every clause before it is
  green. The clauses after the manifest were run individually at the previous head and are green
  (capture manifest attack suite, e2e verdict self-test, `go vet`, `go build`, `go test -race ./...`,
  the three cross-builds, the decision-log union).

## What is still owed

1. The settings re-shoot: the merged settings page is main's column under this branch's masthead, and
   neither side's frame shows both. It needs a binary built at the merge head (`settings.tmpl` is
   go:embed'd, `testing/capture/fixture.sh` refuses older ones), the pages fixture re-run, and a union
   record with no history rewrite after it (#2497). Deferred from this tick for budget; it does not
   change the CI outcome (the census wall keeps verify red), but it is the frame that makes the
   committed tree honest.
2. The farm re-take of the census pair by D-0130's testfarm route, tracked as #603: the masthead rule
   ages the pair, and the re-take has to land at a head carrying every masthead-adjacent move. Until
   it lands the manifest check is red on exactly those two rows.
3. Review of #608: the approval at `bf43293b` is burned by this push; the pull request returns to
   review behind the resolution. #604 is open and CONFLICTING as this one was, and #603's re-take
   must land with or before it -- the merge order across the open neighbours is the supervisor's call.