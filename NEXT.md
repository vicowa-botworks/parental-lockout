# NEXT — issue-593 unit: the profiles time boxes render at 70 px, PR #605's conflict with main is resolved, and the merged page is re-shot

State at push: branch `issue-593`, checkpoint `46f0554b`, one judgement call, D-0155. The dispatch
named PR #605 CONFLICTING/DIRTY against `main` and ordered it resolved in place, keeping both
intents. A conflicting branch admits no other move for a unit -- no rebase, no force-push available
-- and a replacement stacked branch would leave #605 dirty forever, which is the defect named, so
the resolution rides here: the merge of origin/main (`f93d084f`) landed as `141e2440`, the
post-merge re-shoot as `ed7e11a2`, and the entry's cost record as `37f8c72d`. PR #605's head was
human-APPROVED when the dispatch arrived, and this push burns that approval -- unrecoverable by any
verb the unit has -- so the pull request returns to review behind the resolution (D-0155 names the
cost). Merging and review belong to the supervisor and the reviewer, not to a tick.

## What this branch shipped

- The width (`fde4296c`): the two inputs carry a `time-input` class and a `width: 70px` rule
  beside the shared width model (`internal/web/static/app.css`), the file's own shape for a
  control sized by a rule beside the model. The override is `width`, not `max-width`, because the
  #202 census refuses a page whose typed controls resolve to two different computed max-widths;
  the model's `max-width: 22ch` stays standing so the census's one-value rule holds.
- The first re-take (`0bdd35c0`): the width rule moved pixels on the two frames that render the
  Add-a-window form, so the pages and pages-noprof fixtures re-ran headless at `fde4296c` and the
  manifest was re-recorded as a union record -- one `--fixture-env` per fixture photographed into
  the dir, `--shot` on every receipt-backed frame, so both fixtures' receipts date all seven frames
  (#1595's measured shape).
- The merge (`141e2440`, D-0155): the four conflicts divide by kind -- `NEXT.md` and the manifest
  are text both sides rewrote, and the two profiles frames are binaries both sides moved bytes on
  (this branch for the 70 px, main for #592's separator and #594's texts). The frames resolve
  provisional to this branch's side and the manifest to main's: the cleanly merged sibling frames
  carry main's bytes after the merge, and the capture driver's self-record refuses a frame whose
  on-disk bytes contradict the manifest with no receipt of the run to cover it -- issue-595's own
  merge measured exactly that refusal on `users-no-profiles.png`. `internal/web/templates/profiles.tmpl`
  auto-merges with both intents standing, and the three citations the merge could have shifted hold
  where they were (`internal/web/templates/profiles.tmpl:59`, `:170`,
  `internal/web/static/app.css:477` -- measured at the merge). The re-shoot that follows is what
  makes the provisional side safe: the drift arm owes every frame a receipt from a commit at or
  after the merge, and only a real run can give it.
- The post-merge re-shoot (`ed7e11a2`): both page fixtures re-ran headless at the merge head
  (6/6 and 1/1 pages fit at 360 and 1024 px, the #202 census holding -- the override is width and
  the model's `max-width: 22ch` stays standing, the typed controls keeping one computed
  max-width). Only `profiles.png` and `profiles-refused.png` moved bytes; the five merged frames
  came back byte-identical to main's versions. The union record re-dated all seven receipt-backed
  frames with both fixtures' receipts behind them (#1595's measured shape), and the 70 px was
  measured off the merged PNG itself: the two time boxes' border cores sit at x 70-137 and
  x 187-254 of `docs/screenshots/360/profiles.png`, outer extents x 69-138 and x 186-255 --
  70 px each, the ticket's number.
- The gate: `make verify` at `37f8c72d` (the refinement head, clean tree), measured
  24 Dec 2026 -- every clause green up to and including the capture refusal contract (81 attacks,
  0 problems) and the capture manifest contract (56 rules), then halting at
  `==> screenshot manifest` with exactly the two census-pair FAILs (`lock.png`, `testlock.png` --
  the same two the branch carried before the merge). The clauses after the manifest were run
  individually at this head and are green: the capture manifest attack suite (33 attacks,
  0 problems), the empty-selection refusals on all three attack suites, the e2e verdict self-test
  (24 ok), the fixture window guard, `go vet`, `go build`, `go test -race ./...` (no failures,
  zero race reports across the 13 packages), the two-stage version stamp, dependencies (stdlib
  only), the cross-builds (all targets compile), and the decision-log union contract (45 ok).

## What is still owed

- The farm re-take of the census pair by D-0130's testfarm route, tracked as #603. This branch's
  `internal/web/static/app.css` move ages the two frames, so the re-take has to land at a head that
  carries both moves -- or the two PRs must merge in an order where the re-take PR is last -- or
  the pair ages again on the second merge. Until then this branch's gate is red on exactly those
  two frames.
- PR #605 returns to review: the approval was burned by this push (recorded in D-0155). Reviewer
  assignment is the supervisor's path, not a tick's.
- Nothing else is owed by this branch: the ticket's ask is delivered and measured at the merged
  page, and the CI rollup on the new head is the pending measurement; the issue stays open behind
  `Refs #593` until the whole delivery lands.

## Constraints a stranger would break

- The width override must stay `width: 70px`, never `max-width: 70px`: a max-width override makes
  the two time boxes resolve to a second computed max-width on the page, and the #202 census arm
  in `testing/capture/pages.py` refuses `/profiles` outright -- the frame could not be re-taken
  at all (D-0150's what-lost arm, measured not preferred).
- The re-take route is the only honest one: a manifest receipt must come from a real capture run
  (union record per #1595, `--out` publish then `record` in the same sitting), never a hand-edited
  row -- that is the invention #301/#294 refused. A re-run without `--out` stages only; the
  record refuses a `--shot` name whose on-disk bytes are not the run's receipt's bytes. And the
  receipt's head must stay reachable: a history rewrite after the record orphans the receipt chain
  and the drift arm then refuses the frames it re-dated -- measured 24 Dec 2026, an amend of the
  merge commit after the union record turned four green frames red, and the record was restored by
  resetting the stack, not by re-running.
- The census pair's staleness is the gate's evidence, not a cover-up to route around: the drift
  arm refuses a carried frame whose page moved (`testing/capture/manifest.py`), and no unit verb
  re-shoots those two frames on this host -- every logind session here is tty/unspecified while
  the locker rule accepts ksmserver on X11 or kwin_wayland (#2037, mirrored in `testing/e2e/lib.sh`).
- `plock` at the repo root and everything under `testing/capture/runs/` and `bin/` are gitignored;
  a stray untracked directory inside this tree halts the whole queue (#415), so throwaway probes
  go in `$FACTORY_SCRATCH` and nowhere in the tree.