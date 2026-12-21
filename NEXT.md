# NEXT — issue-582 unit: both orphans of the #585 review's race are joined — runAll joins every runner, Serve joins its credential watcher, and the time.Local race has nothing left to race with

State at push: branch `issue-582` on top of `021b6b05`, checkpoint `ac2a7370`, and two
judgement calls, D-0144 and D-0145: `runAll` joins every runner before it returns, and
`Serve` joins the credential watcher before it returns -- the root cause the review
measured, at both layers it lives at. The gate verdict and the red/green evidence ride
the pull-request body, not this file.

## What this branch shipped

- The join (`cmd/plock/serve.go`, D-0144): `runAll` drains every runner's result after
  the first one decides the exit status, so the cancel it issues is spent before the
  command returns and every runner is joined. Bounded by the shutdown contract the usage
  text already promises: the web drain's ten seconds, the engine's five-second grace
  between ticks.
- The join test, pinned deterministically (`cmd/plock/serve_test.go`, D-0144):
  `TestOneRunnerFailingCancelsTheOthers` checks the survivor's stop at the moment `runAll`
  returns, with `GOMAXPROCS(1)` for the test's duration and nothing blocking in between.
  Measured both directions: against the pre-fix `runAll` the orphaned shape fails 10 of 10
  runs, the joined shape passes 10 of 10.
- The second orphan (`internal/web/server.go`, D-0145): `Serve` spawned the credential
  watcher and no test joined it -- the watcher outlived the test that started it, and
  every tick's channel receive runs `time.Now`, which reads `time.Local`. That read raced
  `useZone`'s pin and reddened the `-race` leg at `021b6b05`, the head that carried
  D-0144. `Serve` now derives a context it can stop on every return path and joins the
  watcher before returning; the direct-watcher test joins its own goroutine the same way.
- The second pin, deterministic too (`internal/web/rotation_test.go`, D-0145):
  `TestServeDoesNotReturnWhileTheCredentialWatcherIsStillReading` blocks the watcher's
  second config read and proves `Serve` cannot return while the watcher is inside a clock
  read -- the join is the only thing holding `Serve`, so the pin cannot pass by luck.
- Measured after the second fix: the race pair that failed at `021b6b05` passes 5 of 5
  `-race` runs; `go test -race -count=1 ./internal/web/` green on this host where the
  full gate's race leg had reddened it (108.5 s) one head earlier.

## What is still owed

- The review on #585 is `CHANGES_REQUESTED`; only a fresh review clears it. The two
  pushes answer the one blocker it named, at both layers. The two non-blocking leftovers
  it named are NOT in this unit and stay open: `deploy/run-dev.sh`'s dev config still
  writes the legacy `"timezone": "UTC"` key -- accepted and dropped by design (D-0142's
  aging path), so nothing is broken, but the key is meant to age out of files -- and
  `docs/security.md:40` still carries the pre-#582 timezone/DST clause. Both files are
  pinned by tests, so either fix is a test-and-file pair, not a one-liner.
- The PR's CI legs re-run on the new head. The review's `-race` leg sat green at
  `9e49d909` while the race reproduced 3 of 3 on the reviewer's machine: a green CI leg
  is not the verdict on this fix, the reviewer's re-run is.