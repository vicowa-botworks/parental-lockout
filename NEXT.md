# NEXT — #539 / agent/provision-farm-harness unit (D-0110, D-0115, D-0116)

State at push: branch `agent/provision-farm-harness`, this round ships the farm
harness (D-0110), the auth guard the digest-pinned shellcheck accepts (D-0115),
and the merge of `origin/main` (D-0116: the NEXT.md conflict yields to both
intents), over checkpoints `18bbd352`, `20f879c7` and `fdb70257`. Gate verdicts
and the post-push review state ride the pull-request body, never this file.

## What this unit shipped

- `testing/farm/farm-provision.sh` — create / status / console / destroy
  throwaway test instances on the bottestfarm Proxmox node over its API
  alone: clone from the template only, tag with `farm-harness`, budgeted
  agent wait, tag-guarded purge with zero-residue verification, token via a
  curl stdin config that never reaches argv or the transcript.
- `testing/farm/README.md` — the runbook, the measured farm facts (2026-12-12
  probes) the budgets come from, the guard table, and the first real
  create-to-destroy run this unit made, with what it left owed.
- `.gitignore` — `testing/farm/runs/`, the same class as the e2e transcripts:
  a transcript names a host, and the run directory is where a console
  ticket's one-shot password is allowed to live.
- `DECISIONS/D-0110.md` — the harness's shape, what lost, and why the farm
  stays out of `make verify`.
- `DECISIONS/D-0115.md` — the auth guard's if form: the CI-pinned shellcheck
  (v0.10.0) reads the `&&`-`||` chain as SC2015 while the host's 0.11.0 passes
  it; the rewrite passes both, rc=0 over 26 scripts at each version.
- The D-0116 merge of `origin/main` — trunk's fourteen commits land here whole,
  and the one file both sides rewrote, this page, yields to the union: the farm
  unit's hand-off above and below, trunk's page carried whole as the record and
  its still-owed content carried forward.

## What the D-0116 merge carries from trunk (issue-529 unit; PR #534 merged at 361ed241)

Trunk's hand-off page, preserved verbatim as the record of what the merge brings
in -- its owed items live in the section below, and its "Review of this branch's
pull request" item is spent, #534 having merged at 361ed241:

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

1. Review of this branch's pull request. Approvals come from others; a human
   merges.
   Two reviews stand REQUEST_CHANGES at `dfd8d6c4`, with two blockers:
   the SC2015 gate failure, fixed at `72fff932` (D-0115); and the "unit-tested"
   claim for the two residue predicates, which has no test artefact in the
   tree -- owed as the reviewer framed it, a self-test feeding the recorded
   response shapes (an empty `[]` volume list, a purged config answering 500
   with `data:null`) into the two predicates, or a corrected claim. The three
   non-blocking notes (the collision check's fail-open parse, the VNC ticket
   file's umask window, the header's URL claim) are owed with them.
2. The boot-console observation on #539: a person with PVE web credentials
   looks at a hung fresh clone's boot screen and records why early boot
   stalls (3 of 5 clones hung: running, uptime 969 s, guest cpu 0, no agent
   within 900 s; two verified in 13 s; kid-desktop on the same image
   answers). Until that is answered, whether `create` verifies is luck, and
   the harness can only tell you which — it dies loudly by design on the
   agent wait, leaving a hung VM tagged and destroyable. Two real
   create → status → console → destroy cycles ran inside this unit; the
   second passed end-to-end (all legs rc=0, residue CLEAN in ~5 s); their
   transcripts are in the gitignored run directories.
3. The guest delivery path — resolved 2026-12-13, nothing owed. #554 was
   closed as not planned by the operator: what shipped is sufficient.
   D-0117's `deliver` sets a clone's network config inline
   (`ipconfig0`/`nameserver`/`searchdomain`, reboot-applied,
   agent-verified), and D-0118 added the cloud-init user half
   (`--ciuser`/`--sshkey`/`--cipassword` behind an explicit
   `--replace-user-data`; user, key and password hash all verified through
   the agent). The rationale on the record: to create a testing
   environment it is enough to create a user with a password and an ssh
   key — from there everything else is done over ssh. Arbitrary user-data
   documents (software installation, custom first boot beyond the standard
   options) are deliberately dropped, not pending: the PVE API offers no
   snippet upload at any privilege (Bugzilla #2208) and the node-access
   fallback is no longer owed. Reopen #554 only if a farm-side need
   re-emerges.
4. Whether a clone self-configures at first boot from the template's
   bootstrap snippet — ANSWERED 2026-12-13: read through the guest agent's
   file-read on a healthy clone; its whole content is `package_update: true`
   plus installing and enabling `qemu-guest-agent`, and the base image
   already carries the agent (a clone with the snippet cleared still had its
   agent up in ~12 s), so the snippet's measured contribution is a first-boot
   apt update. Nothing user-, kiosk- or lockout-side is in it.
5. Carried forward from trunk's hand-off page (issue-529 unit) -- the words
   below are trunk's, and the referents in them are trunk's:
   - Issue #529's last acceptance criterion is a manual run: on the Wayland seat that printed
     `INCONCLUSIVE: it locked and confirmed…`, the same run must now print the failure, with
     the `NOT CONFIRMED after 48s` line still present below it. No Wayland seat was available
     to this unit; whoever holds one owes that run and its transcript.
   - #530 is no longer out: its session-type-aware locker rule rides this branch via the
     D-0112 merge, so the harness can finally corroborate a Wayland lock -- which makes the
     seat run in item 1 the more meaningful run, since a Wayland lock can now be confirmed,
     and refuted, on both signals.
   Trunk's third owed item -- "Review of this branch's pull request; a human merges" -- is
   spent: #534 merged at 361ed241, the merge this page's D-0116 entry records.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the
  pull request, a human merges.
- The farm is external: never wire the harness into `make verify` or CI
  (D-0110). It is still linted and shape-guarded where the gate can see it.
- Destroy purges only a VM tagged `farm-harness`, never a template, and must
  verify zero residue before it calls itself successful. That guard is
  load-bearing; do not widen it to name- or id-based ownership.
- Farm probes on the shared node create real VMs: always purge, always
  verify residue, and leave `cluster/nextid` where you found it.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.
