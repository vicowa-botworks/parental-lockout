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

## Constraints a stranger would break

- The unit file is argued directive by directive: any new filesystem directive goes
  in with its reason, and `systemd-analyze verify deploy/plock.service` is the check
  (docs/setup.md "Verifying the hardening" carries the recipe).
- Do not "simplify" the new test's parser: the Key=Value fatal is deliberate drift
  detection, and the skip on a non-sandboxed `ProtectSystem` is honest, not slack.
