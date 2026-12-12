# NEXT — #539 / agent/provision-farm-harness unit (D-0110: the farm gets a harness)

State at push: branch `agent/provision-farm-harness`, this round ships
`DECISIONS/D-0110.md` over checkpoint `18bbd352`. Gate verdicts and the
post-push review state ride the pull-request body, never this file.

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

## What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a human
   merges.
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
3. The guest-delivery path, owed on #539: measured 2026-12-12, the token
   cannot upload a cloud-init snippet (six shapes refused; the snippets store
   is opaque in both directions). What remains is a farm-side answer — a
   token with a snippet-write path, or an operator with node access — not the
   measurement. The harness deliberately has no `deliver` subcommand.
4. Whether a clone self-configures at first boot from the template's
   bootstrap snippet — unobservable until item 2 is answered, because the
   guest never reaches the stage where self-configuration would show.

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