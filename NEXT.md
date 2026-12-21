# NEXT — issue-582 unit: the #585 review's last blocker is answered — runAll joins every runner, and the time.Local race has no orphan left to race with

State at push: branch `issue-582` on top of `9e49d909`, one checkpoint `39c240f1`, and one
judgement call, D-0144: `runAll` joins every runner before it returns, so no daemon
goroutine outlives the command — the root cause the review measured, not the pin it raced
with. The gate verdict and the red/green evidence ride the pull-request body, not this file.

## What this branch shipped

- The join (`cmd/plock/serve.go`): `runAll` drains every runner's result after the first
  one decides the exit status, so the cancel it issues is spent before the command
  returns and every runner is joined. Bounded by the shutdown contract the usage text
  already promises: the web drain's ten seconds, the engine's five-second grace between
  ticks. A runner that answers neither is a shutdown bug the join surfaces instead of
  hides behind a return.
- The join test, pinned deterministically (`cmd/plock/serve_test.go`):
  `TestOneRunnerFailingCancelsTheOthers` checks the survivor's stop at the moment `runAll`
  returns, with `GOMAXPROCS(1)` for the test's duration and nothing blocking in between.
  Measured both directions: against the pre-fix `runAll` the orphaned shape fails 10 of 10
  runs (probe clone at the checkpoint), the joined shape passes 10 of 10. The intermediate
  shapes were measured and lost: a strict check with no pin passed the orphan 1 run in 3,
  and with the pin but the started-wait ahead of the check, 1 run in 5 — a blocking wait
  hands the orphan scheduling luck.
- The review's two comment sites (`cmd/plock/status_test.go`): `pinZone`'s doc now states
  its real precondition — safe only while `runAll` joins — and the call site's "nothing
  runs a parallel test" rationale is replaced with the measured one, because the race the
  review caught was with a leaked goroutine, not a parallel test.
- `DECISIONS/D-0144.md`: the route, what lost, and the measurements.
- Measured after the fix: `go build ./...` and `go vet ./...` clean;
  `go test -race -count=1 ./cmd/plock/` green 7 of 7 runs on this host, where 2 of 3
  failed before the fix with the review's exact mechanism.

## What is still owed

- The review on #585 is `CHANGES_REQUESTED`; only a fresh review clears it. This push
  answers the one blocker it named. The two non-blocking leftovers it named are NOT in
  this unit and stay open: `deploy/run-dev.sh`'s dev config still writes the legacy
  `"timezone": "UTC"` key — accepted and dropped by design (D-0142's aging path in
  `internal/config/config.go`'s profile unmarshaler), so nothing is broken, but the key
  is meant to age out of files — and `docs/security.md:40` still carries the pre-#582
  timezone/DST clause. Both files are pinned by tests (`internal/config/poll_floor_test.go`,
  `cmd/plock/security_doc_test.go`, `cmd/plock/docs_pinned_test.go`), so either fix is a
  test-and-file pair, not a one-liner.
- The PR's CI legs re-run on the new head. The review's `-race` leg sat green at
  `9e49d909` while the race reproduced 3 of 3 on the reviewer's machine: a green CI leg is
  not the verdict on this fix, the reviewer's re-run is.