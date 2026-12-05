# Repository rules for agents

This repository is the `parental-lockout` product. The delivery harness that lived at `factory/`
was extracted to `vicowa-botworks/delivery-factory` (`H-0406`) and removed from this tree on
3 Dec 2026 (`D-0103`). Its supervisor, queue, timer, journal and per-unit worktrees are that
repository's; so is the canonical copy of the harness decision log, as one file per entry under
`DECISIONS/` there. Nothing in this repository runs or needs them — `git log` and the
`2adea1ba:`-pinned coordinates in this repository's decision entries are the access path back.

## Decisions

`DECISIONS.md` is the record that makes an unattended judgement call reversible, and
`scripts/check-decisions.py` enforces its shape inside `make verify`.

- Checkpoint **before** a judgement call (`chore(checkpoint): pre-D-NNNN`), then one effect commit
  carrying `Decision: D-NNNN`. A checkpoint taken afterwards records the state the decision produced,
  which is the thing you already have.
- Write the entry in the same commit as what it decides, and record what *lost*. An entry with one
  option is a description of what happened.
- Roll back with `git revert`, never a rewrite: force-pushing an in-flight branch is forbidden here.
- Four classes of decision are not an agent's to make — a third-party dependency, security or
  tamper-resistance semantics, publishing, deleting data. Comment on the issue, label it `question`,
  write the entry with `Chose: escalated` and `Awaiting:` naming what is owed, and stop.
- A `path:line` citation in the log is a promise that a reader can go and look. When a merge shifts
  the cited file, re-aim the coordinate in the same commit; when a removal retires the file,
  revision-qualify it (`<rev>:path:line`, e.g. `2adea1ba:factory/triage.sh:188-190`). Either way
  `POINTER_DEBT` in `scripts/check-decisions.py` is re-measured with `--citations` and updated in
  that same commit, with the composition of the change beside the number. The number may only fall.
- New entries are filed one per file as `DECISIONS/D-NNNN.md`; `DECISIONS.md` is the historic
  monolith — read it, never append to it.

## Working here

There is no delivery loop in this repository: no timer, no queue, no per-unit trees, no supervisor
that merges. Work on a branch cut from `main`, run the full gate (`make verify`), open the pull
request, take review, and a human merges. The machine-checked contracts the gate holds — commit
verbs, decision shape, the hand-off page (`NEXT.md`, `scripts/check-next-md.sh`), shell command
shape, the deny list — all stay, and apply to whoever commits.
