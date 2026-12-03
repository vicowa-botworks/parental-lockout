# NEXT — #531 / agent/remove-factory-loop unit (D-0103: the delivery harness leaves this repository)

State at push: branch `agent/remove-factory-loop`, this round ships `DECISIONS/D-0103.md` over
checkpoint `74284f6`. Gate verdicts and the post-push review state ride the pull-request body,
never this file.

## What this unit shipped

- `factory/` in full — 48 files: the supervisor, installer, triage, the harness self-suite, and the
  harness decision-log copy whose canonical home is the DECISIONS tree of
  `vicowa-botworks/delivery-factory` — plus the factory guide under docs and the three delivery skills,
  deleted per the owner instruction of 3 Dec 2026.
- `Makefile`: the two harness verify clauses and the `selftest` recipe retire in place, line for
  line; the two rationale blocks name the absence instead of describing a loop that no longer runs.
- `DECISIONS.md`: the four surviving coordinates at deleted harness files are revision-pinned to
  `2adea1ba:`; `POINTER_DEBT` re-measured 589 -> 191 in the same commit as the entry.
- `scripts/check-decisions.py`: the log pair narrows to this repository's one product log
  (`LOG_REL`, `ENTRY_DIRS`), and the filed-not-an-id fixture moved to `DECISIONS/notes.md`.
- `scripts/check-next-md.sh`: the skill arms became presence-conditional (a tree with no factory
  skill satisfies the contract now; a skill that is present must still name NEXT.md and this gate)
  and the self-test polarity followed; the phantom-path scan keeps watching this file and AGENTS.md.
- `AGENTS.md` rewritten as the product rulebook: the decision discipline stays, the queue,
  supervisor and worktree sections are replaced by a pointer to the harness repository.

## What is still owed (all of it, none silent)

1. Nothing from the delivery loop — the supervisor, timer, queue and harness log live in
   `vicowa-botworks/delivery-factory` and report their own state there.
2. Review of this branch's pull request. Approvals come from others; the standing ruling of
   2 Dec 2026 — merge whatever re-reads APPROVED at the current head with `mergeable=true` and
   `mergeable_state=clean` at the moment of merging — governs this repository too, and with no
   supervisor here the moment belongs to whoever holds the approval.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull request, a human
  merges.
- Deleted harness paths are cited revision-qualified (a `2adea1ba:`-prefixed coordinate) or
  described in words: this file's own phantom-path scan refuses a bare name of what is gone, and
  that is the rule doing its job, not the rule being wrong.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`; `DECISIONS.md` is read,
  never appended.
