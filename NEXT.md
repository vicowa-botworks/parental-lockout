# NEXT — checks_failing:569 review wave on PR #569 (branch `agent/checks-failing-567`)

State at push: both reviews at head `4827c21b` answered in commits, the capture re-recorded on
the merged tree from both fixtures' own receipts, and the gate re-run. This page supersedes the
conflict unit's page; the merge's account is the git log up to `4827c21b`. Gate verdicts and the
post-push review state ride the pull-request body, never this file.

## What this unit did

- Measured every finding in both reviews at head against the tree before touching it. Both
  blocking findings held: `DECISIONS/D-0131.md` was unparseable by the decision-log gate (an H1
  heading, `;`-separated options, and a `Chose:` matching no option verbatim -- the gate read the
  file as 0 entries), and the manifest leg refused THREE frames at this head, not two: the
  census-wall pair plus `audit.png`, whose `sources_rev` predated the merge that moved
  `audit.tmpl`. The old page's "only red" claim was false at this head for that third frame.
- Repaired D-0131's grammar -- the reviewer's three measured edits: level-2 heading, options as
  three ` | `-separated entries with the `(N)` prefixes kept, `Chose:` set to option (3)'s exact
  text, and the detail moved to `Why:` (continuation prose folds into the field value and breaks
  the exact match). The gate now reports 112 entries across 34 logs, rc 0, citation debt
  unchanged at 191. The entry's decision, checkpoint and id are unchanged.
- Completed D-0131's residual: both fixtures re-run on the merged tree -- `pages` 6/6 pages fit
  at 360 px and at 1024 px, `pages-noprof` 1/1, its re-taken frame byte-identical to the
  committed one -- and the manifest re-recorded from both runs' receipts in one pass, so every
  frame a receipt vouches for carries that receipt's date. `audit.png` dates at the merge commit
  and is byte-identical to main's actor-shape capture (`10135e14...`): the merged tree's own run
  vouches for the pixels and they match the other side's render -- D-0015's control frame.
- Answered both reviews in one PR comment and re-read it back; the merge push already spent the
  APPROVE at `9f67de4` (#269), so a reviewer must look again before merge.

## What is still owed (all of it, none silent)

- The census wall, unchanged and still the branch's only red: `lock.png` and `testlock.png` pin a
  two-lockable-session census this box no longer holds (measured: `plock status --json` answers
  `"sessions": []`, no warning). #566 files it, it is labeled `question`, and D-0125 escalated
  the route. Until a human answers #566 -- operator re-take machine, gate amendment, or sanctioned
  farm capture -- the `screenshot manifest` leg refuses exactly those two frames and nothing
  else, and `make verify` stays red on that leg. Every other leg is green at this head.
- Re-review: both reviews at `4827c21b` stand `CHANGES_REQUESTED`, and this push does not clear
  them -- a reviewer must look again before merge. The re-ask is the supervisor's path, not a
  tick's.
- The merge decision on #567 (branch `issue-563`, head `b3a700f5`, APPROVED): re-take the two
  frames once #566 resolves, or a human override. A human's, not a unit's. No unit pushed to
  `issue-563`; that approval is unspent.
- PR #568 (branch `issue-565`, head `b3a700f5`) is stacked on the same head and inherits the same
  two reds; it does not resolve them and must not be read as resolving them.
- From the #563 wave, carried forward because nothing here retires it: the remaining acceptance of
  #561. Measured since that page was written: #561 reads CLOSED, and whether it closed through
  acceptance or without it is not answerable from this box. The line stays until someone who can
  read the close event says which.
- From the #564 wave, carried forward: the login-button contrast finding -- white on the ticket's
  #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1; the darker #4a7aa7 (4.53:1) is recorded in D-0119 as
  the auditable flip. #539's boot-console observation: a person with PVE web credentials looks at
  a hung fresh clone's boot screen and records why early boot stalls; until that is answered,
  whether `create` verifies is luck. #529's last acceptance criterion is a manual run: on the
  Wayland seat that printed `INCONCLUSIVE: it locked and confirmed…`, the same run must now print
  the failure, with the `NOT CONFIRMED after 48s` line still present below it.
- The nav transcription is now common to every wave (the same re-transcription landed on both
  sides); it pins this host's Chrome generation. A Chrome update re-breaks the witness on an
  unchanged page -- #565 files the class. Before editing anything on a drift refusal, measure
  which side moved: the tree's nav markup/CSS, or the browser generation.

## Hard rules for whoever picks this up

- Do not hand-edit the `rev:` lines in `docs/screenshots/360/manifest.json`. The rev records the
  commit a frame was taken at; writing a number nobody photographed is the invention #301 and
  #294 name, and the drift arm exists to refuse it.
- Do not weaken the manifest's drift arm or the capture refusal chain to green a leg. The
  tamper-resistance class is AGENTS.md's escalate class; D-0125 is the record of why.
- Do not push to `issue-563` while #567 is APPROVED (#269). The approved head is spent by any
  push, recoverably by no verb a unit holds.
- The census is read through the daemon's own isLockable; `plock status --json --config` is the
  measurement route. A census that does not come from the daemon photographs a fiction.
- The audit hook's shape is (event, detail, actor): a new audit call site must pass the acting
  admin's username or "" -- never a placeholder string. The Account column's "nobody" cell is for
  records that name no account at all; do not "fix" it back to Username-always.
- Every body posted from a branch whose name claims a ticket needs a `Refs #N` line even when the
  number appears nowhere in the text -- `scripts/check-close-verb.py` refuses otherwise. Run it
  over every body before posting.