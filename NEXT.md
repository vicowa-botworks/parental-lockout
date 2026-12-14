# NEXT — issue-563 / checks_failing:567 unit (D-0125)

State at push: branch `agent/checks-failing-567`, stacked on PR #567's approved head `b3a700f5` over
checkpoint `839a1af2`; this round ships the escalation record (D-0125), not a fix. Gate verdicts
and the post-push review state ride the pull-request body, never this file.

## What this unit found and did

- PR #567's only red check is `verify`, and inside it the `screenshot manifest` leg refuses
  exactly two frames: `docs/screenshots/360/lock.png` and `docs/screenshots/360/testlock.png`.
  Both because e2286347 (the #563 heading fix) moved `internal/web/static/app.css`, which is in
  every page's source set, and the manifest's revision-based drift arm (#144/#302) refuses a frame
  that predates a source move. Measured at `b3a700f5`: `python3 testing/capture/manifest.py check`
  exits 1 with those two issues and nothing else.
- The re-take is walled on this machine, measured: the census is `"sessions": []` with no warning
  — fixture.sh's own refusal words, "genuinely nobody is logged in" — every local session is a
  remote sshd tty or a manager, and all four clauses of the daemon's isLockable fail. Declaring 0
  refuses at setup, declaring the 2 refuses in the driver, and a stubbed census would photograph a
  fiction. The three readings that could move the wall are #566's; this unit escalated (D-0125,
  `DECISIONS/D-0125.md`, ask and receipts posted on #566, label `question`).
- PR #567 was NOT pushed to. Its head carries hermesvicowa's APPROVED and any push spends it
  unrecoverably (#269). The landing is a stacked branch with its own PR — the pattern #568 (branch
  `issue-565`) already uses on the same head. `issue-563` is untouched at `b3a700f5`.
- Coordination: the sibling dispatch `unclaimed:566` (20:26:03Z) took D-0124 from the allocator at
  21:08:49Z and was SIGTERM'd at the 2700 s ceiling at 21:11:03Z with nothing committed — branch
  `issue-566` still sits at trunk `217a6161`. Its journal claim still holds D-0124; a re-dispatch
  on #566 should re-run the harness allocator, not assume the id was wasted.

## What is still owed (all of it, none silent)

- The merge decision on #567: re-take the two frames on a machine that holds a lockable session
  once #566 resolves, or a human override. A human's, not a unit's — the reviewer said so on #567.
- #566's route decision: operator re-take machine, gate amendment, or sanctioned farm capture.
  The ask is posted on #566 with the label `question`; the receipt comment above it carries this
  tick's measurements.
- From the #563 wave's page, carried forward because nothing here retires it: the remaining
  acceptance of #561. Measured since that page was written: #561 now reads CLOSED (closedAt
  readable; stateReason is not readable through this box's gh broker), so whether it closed through
  acceptance or without it is not answerable from here. The line stays until someone who can read
  the close event says which.
- PR #568 (branch `issue-565`) is stacked on the same head and inherits the same two reds; it does
  not resolve them and must not be read as resolving them.

## Hard rules for whoever picks this up

- Do not hand-edit the `rev:` lines in `docs/screenshots/360/manifest.json`. The rev records the commit
  a frame was taken at; writing a number nobody photographed is the invention #301 and #294 name,
  and the drift arm exists to refuse it.
- Do not weaken the manifest's drift arm or the capture refusal chain to green a leg. The
  tamper-resistance class is AGENTS.md's escalate class; D-0125 is the record of why.
- Do not push to `issue-563` while #567 is APPROVED (#269). The approved head is spent by any
  push, recoverably by no verb a unit holds.
- The census is read through the daemon's own isLockable; `plock status --json --config` is the
  measurement route. A census that does not come from the daemon photographs a fiction, and both
  `testing/capture/fixture.sh` and the driver refuse one.
- Every body posted from a branch whose name claims a ticket needs a `Refs #N` line even when the
  number appears nowhere in the text — `scripts/check-close-verb.py` refuses otherwise (measured
  on #568). Run it over every body before posting.