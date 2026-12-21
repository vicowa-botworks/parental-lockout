# NEXT — issue-589 unit: the #589 timezone-surface sweep lands — all seven stale surfaces plus the eighth, the dashboard frame re-shot

State at push: branch `issue-589`, checkpoint `75e451b8`, one judgement call, D-0147. The pull
request for #589 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. #589 enumerated seven surfaces that still
described the world #582 removed — the per-profile timezone, retired in PR #585 — and this unit
sweeps all seven, plus an eighth found by a due-diligence pass over the same class, and re-shoots
the one frame whose pixels moved.

## What this branch shipped

- The seven surfaces, each verified at this head by direct measurement, not by quoting the
  ticket's prose: the dashboard caption reads "in this machine's own zone"
  (`internal/web/templates/dashboard.tmpl`); the legacy accept-and-drop shim has its first
  in-tree pin (`internal/config/legacy_timezone_test.go` — the key loads with the rules intact,
  is not re-encoded, and a typo'd sibling key is still refused); the dev document's
  `"timezone": "UTC"` line is gone (`deploy/run-dev.sh`); `docs/security.md`'s clock clause says
  no config field carries a timezone since #582; the `Row` clock comment names the machine's one
  zone (`internal/dashboard/dashboard.go`); the capture harness's zone block says the declared
  `TZ` is load-bearing, not a canary (`testing/capture/fixture.sh`); and the W237 mutant's note
  names the measured arm — with the 404 guard neutered the copy request answers 303 and saves a
  windowless profile, a shape the document can hold (`scripts/mutations/web.json`, note-only: the
  mutant's patterns are untouched).
- The eighth — D-0147's scope call, the unit's only judgement: `cmd/plock/manage_test.go`'s
  comment still headed the retired `TestProfileAddCopiesRulesAndTheirTimezoneTogether` and
  claimed the zone came across. D-0147 chose the class over the letter; the three borderline
  mentions that record the deprecation rather than the pre-#582 model were measured and left
  standing (constraints below).
- The re-take: the caption moves pixels, so the two page fixtures re-ran headless at `e4d717c1`
  (6/6 and 1/1 pages fit at 360 and 1024 px) and the manifest was re-recorded as a union record —
  one `--fixture-env` per fixture, `--shot` on every receipt-backed frame, so both fixtures'
  receipts date all seven frames (#1595's measured shape). Only `docs/screenshots/360/dashboard.png`
  moved bytes; the other six re-shot frames are byte-identical. `lock.png` and `testlock.png` stay
  carried, as since #569 — census-walled on this host.
- The gate: `make verify` at `20a33ff3` (the effect head, clean tree), measured 21 Dec 2026 —
  `verify: OK` -- the run's terminal echo, printed only after every leg passes (`Makefile:178`); the race leg green at every package (`internal/web` 124.7 s, zero race reports), the manifest attack suite at 0 problems with its 9 hole classes recorded as findings, the e2e verdict self-test 24 ok, cross-builds on all three targets, and the decision-log union contract 45 ok / 0 failed. The final head differs from it only by this page's `docs(next)` commit; the hand-off
  clauses pass at the final head, measured separately (`scripts/check-next-md.sh`).

## What is still owed

- Nothing from #589 itself: all seven enumerated surfaces and the eighth are delivered and
  verified at this head. The PR's CI rollup on the new head is the pending measurement; the
  rollup's verdict is the run's, not this page's claim.
- Carried from the issue-587 page, now resolved and recorded here so the next tick does not
  re-derive them: (1) #587's `-race` acceptance — re-measured at PR #588's head `5cbf80c0` by
  the branch_without_pr unit on 21 Dec 2026, `verify: OK` including the race leg on the host
  where it reproduced, zero race reports; PR #588 merged 2026-12-21T05:25:35Z APPROVED. (2) The
  two #585 leftovers — `deploy/run-dev.sh`'s legacy key and `docs/security.md`'s clock clause —
  are #589's items 3 and 4, delivered by this branch, both confirmed fixed at this head rather
  than carried from the last hand-off's prose.

## Constraints a stranger would break

- The re-take route is the only honest one: a manifest receipt must come from a real capture run
  (union record per #1595), never a hand-edited row — that is the invention #301/#294 refused,
  and D-0147's what-lost arm keeps it. If a page source moves again, re-run the fixtures and
  re-record the union; a re-run without `--out` stages only (`testing/capture/manifest.py`).
- The legacy-shim pin is a fail-open guard, not decoration: dropping the shim in a refactor makes
  every pre-#582 document fail the strict decoder with no test going red. The shim and its pin
  (`internal/config/legacy_timezone_test.go`) stand or fall together.
- Three "timezone" mentions D-0147 measured as legitimate and left standing: the deprecation
  record in `cmd/plock/manage_test.go`, `internal/web/profiles_edit_test.go:13`'s name sentence,
  and `testing/e2e/verdict-selftest.sh:218`'s phrase. They record the deprecation, not the
  pre-#582 model; a later sweep that "cleans" them erases the record the sweep exists to keep
  honest.
- The W237 mutant's note was rewritten to match the measured behaviour; the mutant's patterns
  were not touched, and editing mutation patterns to make a note match is forbidden — an anchor
  retires only when the code changes, and here the code did not.