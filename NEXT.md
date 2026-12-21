# NEXT — issue-587 unit: the zone-pin tests run their body in a re-exec'd subprocess under TZ; the in-process time.Local write that raced is gone

State at push: branch `issue-587`, checkpoint `552ea137`, one judgement call, D-0146. PR #588 is
open against `main` at head `02d123ab` (opened 21 Dec 2026; CI queued at the push); merging and the
acceptance re-run belong to the reviewer, not to a tick. #587 filed a
`-race` report -- `useZone`'s in-process `time.Local = loc` write against the runtime's
`time.sendTime`/`time.Now` read -- gate-blocking on the host where the scheduling lands and invisible
on CI's runner. The write is the defect; this unit removes it rather than contains it.

## What this branch shipped

- The re-exec pin (D-0146, `internal/web/audit_row_zone_test.go`): `runInZone` re-executes the test
  binary under `TZ=<zone>` with the zone in the child's environment from exec, so `time.Local` is the
  child's startup zone and the parent holds no in-process write for the detector to catch. The child is
  the same `-race`-instrumented binary, so a race inside it would still be reported.
  `internal/platform/locker_forged_test.go` already re-execs this way; the zone now rides that
  mechanism, not a process global.
- The three zone-dependent tests converted: `TestTheAuditRowIsStampedTheSameWhoeverReadsIt` and
  `TestTheReaderGivesTheOffsetAndNotTheName` (`internal/web/audit_row_zone_test.go`) each run one
  re-exec'd child per zone; `TestARuleCreatedThroughTheUIIsOneTheEvaluatorAgreesWith`
  (`internal/web/profiles_test.go`) runs its body under `TZ=UTC`. The `useZone` save-and-restore helper
  is deleted; no in-process `time.Local` write remains anywhere in `internal/web`.
- Why not a package-wide `TestMain` pin: `internal/web/pages_test.go`'s `insideWindow` is built from
  `time.Local` at package init, so changing the parent's zone under it would desync the very fixture a
  pin was meant to stabilise. The subprocess route leaves the parent's zone, and that fixture, alone.
- D-0145's citation of the now-deleted `useZone` write is revision-qualified to `2540f900` in the same
  commit the fix lands, and `scripts/check-decisions.py` exits 0 with every must-be-zero bucket empty.

## What is still owed

- The PR's CI legs re-run on the new head, but a green CI leg is NOT the verdict: #587 measured the race
  as scheduling-dependent -- 1 of 1 runs failed at the head it names, a `-count=3` run on this host
  stayed clean, and CI's runner never lands the window. The acceptance is green under `-race` on a host
  where it reproduces: the reviewer's re-run, not one runner's scheduling luck.
- The two #585 leftovers stay open, non-blocking, and are NOT in this unit: `deploy/run-dev.sh:184`'s
  legacy `"timezone": "UTC"` key and `docs/security.md:40`'s pre-#582 timezone/DST clause. Both are
  test-pinned test-and-file pairs, fine as follow-ups, and both were confirmed still present at this
  head rather than carried from the last hand-off's prose.
