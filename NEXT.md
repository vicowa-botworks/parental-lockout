# NEXT — issue-577 unit (D-0139): the service sandbox now declares the policy directory writable

State at push: branch `issue-577`, cut from `origin/main` at `8bf2087a` (the merge of
#576). One judgement call, D-0139: `ReadWritePaths=/etc/plock` joins the unit's
`[Service]` section, the comment that made the omission look deliberate is corrected,
and a test in `cmd/plock` pins the declaration against the ExecStart config path. The
gate verdict and the red/green evidence ride the pull-request body, not this file.

## What this branch shipped

- `deploy/plock.service`: `ReadWritePaths=/etc/plock` under `ProtectSystem=strict`,
  with the argument for the carve-out and what it does not grant written beside it.
  The stale claim that the policy file is read and never written by the daemon is
  gone; the comment now names all three write paths -- policy file, certificate,
  audit trail.
- `cmd/plock/unit_sandbox_test.go`:
  `TestUnitSandboxDeclaresThePolicyDirectoryWritable` parses the unit as data and
  fails when the ExecStart `--config` directory is not among the declared writable
  paths under a sandboxed `ProtectSystem`. Measured red with the directive removed,
  green with it; gofmt and vet clean.
- `DECISIONS/D-0139.md`: the choice, the three losers, the tie-break, both anchored
  citations.

## What is still owed

- The live machine from #577 still runs the old unit: the fix lands when this branch
  merges and the operator reinstalls and restarts. No live re-test was possible from
  this box -- the failure lives inside the unit's mount namespace on the operator's
  machine, and nothing here reaches that machine.
- `plock doctor`'s `config.writable` check still cannot see inside the unit's
  namespace: it probes the host filesystem, where the config really is writable. The
  repo test is now the durable pin; a doctor check that reads the INSTALLED unit file
  and re-runs the same invariant at runtime is the natural follow-up, and it is a
  feature beyond #577's prescription, not part of it.
- The e2e suite still runs the bare binary on the host and cannot cover a sandboxed
  daemon; that is one of the three reasons #577 shipped unnoticed, and it stays true
  until someone gives the suite a systemd route.
- The gate itself is red on every full local checkout, and that is not this unit's
  doing: `TestReleaseDocAttributesItsVersionInstanceToACommit` fails at `origin/main`
  `8bf2087a` too, because the guard's unpinned `git describe` inherits an auto
  abbreviation length that scales with the local object database (measured: eight
  characters on this host's grown database, seven on a fresh clone, so CI is green).
  Tracked as #578 with the mechanism and the fix options. Until a durable fix lands,
  expect that one red line on every branch, and treat any other `cmd/plock` failure as
  real.

## Carried forward from the issue-565 hand-off, measured 2026-12-19

The previous page's owed list carried four items; two are spent by the closures they
asked about (#529 closed 2026-12-12, #568 closed 2026-12-18), and the rest is carried
here with its current state measured, not remembered:

- #555 (OPEN, `question` label): a fresh clone's intermittent boot hang needs someone
  with PVE web credentials to look at the hung boot console and record why early boot
  stalls. Unchanged since the last page; it is an access blocker, not a repo task.
- The login button's contrast, measured 1.75:1 (white on #a7c7e7, below WCAG AA) in
  PR #560's body: the pairing is still in `internal/web/static/login.css` (the
  #a7c7e7 background / #ffffff color pair, lines 66-67 as of 2026-12-19), and #559
  closed 2026-12-13 under its own spec -- the ticket asked for a pastel blue
  background and white login text, so the implementation delivered what it was told.
  No open ticket owns the finding; whether WCAG AA overrides the ticket's words is a
  human design call, and the one-line change is the darker blue in that file.

## Constraints a stranger would break

- The unit file is argued directive by directive: any new filesystem directive goes
  in with its reason, and `systemd-analyze verify deploy/plock.service` is the check
  (docs/setup.md "Verifying the hardening" carries the recipe).
- Do not "simplify" the new test's parser: the Key=Value fatal is deliberate drift
  detection, and the skip on a non-sandboxed `ProtectSystem` is honest, not slack.
