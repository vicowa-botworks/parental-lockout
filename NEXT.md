# NEXT — issue-529 / the e2e verdict path unit (D-0106, D-0107, D-0112, D-0114)

State at push: branch `issue-529`, this round ships the verdict-path fix, its self-test,
the transcript's own check, the D-0112 merge of origin/main, and the audit window's
instant comparison, over checkpoints `1310e062`, `3e84c8aa`, `ebdef42d` and `c1d7c612`.
Gate verdicts and the post-push review state ride the pull-request body, never this file.

## What this unit shipped

- `testing/e2e/lib.sh`: the judgment path now lives with the locker rule — `lock_confirmed`
  (the two-signal rule), `verdict_for` (the ladder, confirmation first) and
  `transcript_contradiction` (the page's self-check) — one source for e2e.sh and its test.
- `testing/e2e/e2e.sh`: both polling loops ask `lock_confirmed`; the verdict emits through
  `verdict_for`; the run opens an audit-attribution window at daemon start; step 6 labels
  its counters by window; step 8 fails loud on a contradiction between the verdict and the
  page. The header says what the ticket asked: the verdict line is not self-attesting.
- `testing/e2e/verdict-selftest.sh`: new, wired into `make verify`; pins the ladder, the
  two-signal rule, the contradiction check and the wiring, with `locker_pid` and `loginctl`
  stubbed as #529's test plan names them. Proven against four mutants — the #529 ladder
  order, a re-inlined ladder, the dropped audit window, the neutered grep — each red before
  trust.
- `DECISIONS/D-0106.md`, `DECISIONS/D-0107.md`, `testing/e2e/README.md`, `Makefile`, and
  the two `Makefile:156` citation re-aims the new verify line forced.
- The D-0112 merge of `origin/main`: #530's session-type-aware `locker_pid` call and this
  branch's `lock_confirmed` gate stand together in both polling loops, and D-0112 records
  how both recorded intents survive the conflict git marked.
- D-0114: the audit window compares instants, not string prefixes. The window opens on a
  Z-stamped UTC instant and the daemon stamps events in the box's local RFC3339Nano, so
  both window blocks now parse both sides as aware instants; a timestamp that names no
  instant is absent, and step 6 says so on the page. The self-test stands at 24
  assertions: the two daemon-shape fixtures are the re-review's own measurements, red
  against the pre-fix code at the checkpoint and green after.

## What is still owed (all of it, none silent)

1. Issue #529's last acceptance criterion is a manual run: on the Wayland seat that printed
   `INCONCLUSIVE: it locked and confirmed…`, the same run must now print the failure, with
   the `NOT CONFIRMED after 48s` line still present below it. No Wayland seat was available
   to this unit; whoever holds one owes that run and its transcript.
2. #530 is no longer out: its session-type-aware locker rule rides this branch via the
   D-0112 merge, so the harness can finally corroborate a Wayland lock -- which makes the
   seat run in item 1 the more meaningful run, since a Wayland lock can now be confirmed,
   and refuted, on both signals.
3. Review of this branch's pull request; a human merges.
