# NEXT — issue-593 unit: the profiles time boxes render at 70 px, and the seven re-shootable frames re-shot

State at push: branch `issue-593`, checkpoint `9399f36d`, one judgement call, D-0150. The pull
request for #593 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. The ticket asks for one thing -- 70 px on the
From and Until boxes of each profile's Add-a-window form -- and this branch delivers it with the
delivery shape D-0150 chose: the width rule, the seven locally re-shootable frames re-shot, and
the census pair's farm re-take named as the remainder.

## What this branch shipped

- The width (`fde4296c`): the two inputs carry a `time-input` class and a `width: 70px` rule
  beside the shared width model (`internal/web/static/app.css`), the file's own shape for a
  control sized by a rule beside the model. The override is `width`, not `max-width`, because the
  #202 census refuses a page whose typed controls resolve to two different computed max-widths;
  the model's `max-width: 22ch` stays standing so the census's one-value rule holds. Measured off
  the re-shot frame's own pixels: the two boxes' outer borders sit at x 69-138 and x 186-255 of
  `docs/screenshots/360/profiles.png`, 70 px each.
- The re-take (`0bdd35c0`): the width rule moved pixels on the two frames that render the
  Add-a-window form, so the pages and pages-noprof fixtures re-ran headless at `fde4296c` (6/6
  and 1/1 pages fit at 360 and 1024 px, the #202 census holding) and the manifest was re-recorded
  as a union record -- one `--fixture-env` per fixture photographed into the dir, `--shot` on
  every receipt-backed frame, so both fixtures' receipts date all seven frames (#1595's measured
  shape). Only `profiles.png` and `profiles-refused.png` moved bytes; the other five re-shot
  frames are byte-identical. `lock.png` and `testlock.png` stay carried -- census-walled on this
  host -- and the manifest check says so: the drift arm refuses both at the page's move, the same
  two FAILs #604 measured on the #591 branch.
- The gate: `make verify` at `0bdd35c0` (the effect-plus-re-shoot head, clean tree), measured
  24 Dec 2026 — every clause green up to and including the capture refusal contract (81 attacks,
  0 problems) and the capture manifest contract (56 rules), then halting at
  `==> screenshot manifest` with exactly the two census-pair FAILs above. The clauses after the
  manifest were run individually at this head and are green: the capture manifest attack suite
  (33 attacks, 0 problems), the empty-selection refusals on all three attack suites, the e2e
  verdict self-test (24 ok), the fixture window guard, `go vet`, `go build`, `go test -race
  ./...` (all 13 packages ok, zero race reports -- `cmd/plock` 45.1 s, `internal/schedule`
  163.5 s, `internal/web` 124.9 s), the two-stage version stamp, dependencies (stdlib only), the
  cross-builds (darwin/arm64, windows/amd64), and the decision-log union contract (45 ok).

## What is still owed

- The farm re-take of the census pair by D-0130's testfarm route, tracked as #603 (filed by the
  #591 unit against that branch's masthead move). This branch's `app.css` move ages the same two
  frames, so the re-take has to land at a head that carries both moves -- or the two PRs must
  merge in an order where the re-take PR is last -- or the pair ages again on the second merge.
  Until then this branch's gate is red on exactly those two frames and its merge is gated on
  that re-take; the issue stays open behind `Refs #593` until the whole delivery lands.
- Nothing else is owed by this branch: the ticket's ask is delivered and measured, and the PR's
  CI rollup on the new head is the pending measurement; the rollup's verdict is the run's, not
  this page's claim. Reviewer assignment is the supervisor's path, not a tick's (the skill names
  `FACTORY_REVIEWER`/`FACTORY_REVIEWER_TEAM` as the keys its poke reads).

## Constraints a stranger would break

- The width override must stay `width: 70px`, never `max-width: 70px`: a max-width override makes
  the two time boxes resolve to a second computed max-width on the page, and the #202 census arm
  in `testing/capture/pages.py` refuses `/profiles` outright -- the frame could not be re-taken
  at all (D-0150's what-lost arm, measured not preferred).
- The re-take route is the only honest one: a manifest receipt must come from a real capture run
  (union record per #1595, `--out` publish then `record` in the same sitting), never a hand-edited
  row -- that is the invention #301/#294 refused. A re-run without `--out` stages only; the
  record refuses a `--shot` name whose on-disk bytes are not the run's receipt's bytes.
- The census pair's staleness is the gate's evidence, not a cover-up to route around: the drift
  arm refuses a carried frame whose page moved (`testing/capture/manifest.py`), and no unit verb
  re-shoots those two frames on this host -- every logind session here is tty/unspecified while
  the locker rule accepts ksmserver on X11 or kwin_wayland (#2037, mirrored in `testing/e2e/lib.sh`).
- `plock` at the repo root and everything under `testing/capture/runs/` and `bin/` are gitignored;
  a stray untracked directory inside this tree halts the whole queue (#415), so throwaway probes
  go in `$FACTORY_SCRATCH` and nowhere in the tree.