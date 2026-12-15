# NEXT — conflict:569 unit (D-0131): the merge of main into PR #569's branch

State at push: branch `agent/checks-failing-567`, merged with `origin/main` (`8242b125`, the #570
wave) over checkpoint `49af077a`; this round is PR #569's conflict unit — the merge resolution
itself, not a fix for #566 or #567. Gate verdicts and the post-push review state ride the
pull-request body, never this file.

## What this unit did

- Merged `origin/main` into the branch and resolved the three conflicting paths, keeping both
  sides' intent. `main` moved under the stack: #570 (issue-564) landed the audit writer's actor
  shape (D-0127) and its re-recording (D-0128), while this branch carries #567's stack (the #563
  heading rule, over `app.css`) and this unit's escalation record (D-0125).
- `docs/screenshots/360/manifest.json` and `docs/screenshots/360/audit.png` conflicted because
  both waves re-captured on different trees. #570's own hand-off named this merge and told the
  resolver to take the stack's re-taken frames (`users-no-profiles.png` matches the moved
  `app.css`); the stack's side is the base. But neither side's `audit.png` can date against the
  merged tree — the stack's stands behind #570's `audit.tmpl` move, main's stands behind the
  stack's `app.css` move — so the capture was re-run on the merged tree (both fixtures, receipts
  and all) and the manifest re-recorded from those receipts. No `rev:` line was hand-edited; the
  receipts are the only honest dating (#302).
- `NEXT.md` conflicted because both waves rewrote it. This page is the merge's hand-off; every
  owed line either wave still owns is carried below, because deleting a line another unit wrote
  because this branch did not write it is the #337 failure.
- The merge carries `Decision: D-0131` and `DECISIONS/D-0131.md` in the same commit.

## What is still owed (all of it, none silent)

- The census wall, unchanged and still the branch's only red: `lock.png` and `testlock.png` pin a
  two-lockable-session census this box no longer holds (measured: `plock status --json` answers
  `"sessions": []`, no warning). #566 files it, it is labeled `question`, and D-0125 escalated
  the route. Until a human answers #566 — operator re-take machine, gate amendment, or sanctioned
  farm capture — the `screenshot manifest` leg refuses exactly those two frames and nothing else.
- The merge decision on #567 (branch `issue-563`, head `b3a700f5`, APPROVED): re-take the two
  frames once #566 resolves, or a human override. A human's, not a unit's. This unit did not push
  to `issue-563` and did not spend that approval.
- PR #568 (branch `issue-565`, head `b3a700f5`) is stacked on the same head and inherits the same
  two reds; it does not resolve them and must not be read as resolving them.
- From the #563 wave, carried forward because nothing here retires it: the remaining acceptance of
  #561. Measured since that page was written: #561 reads CLOSED, and whether it closed through
  acceptance or without it is not answerable from this box. The line stays until someone who can
  read the close event says which.
- From the #564 wave, carried forward: the login-button contrast finding — white on the ticket's
  #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1; the darker #4a7aa7 (4.53:1) is recorded in D-0119 as
  the auditable flip. #539's boot-console observation: a person with PVE web credentials looks at
  a hung fresh clone's boot screen and records why early boot stalls; until that is answered,
  whether `create` verifies is luck. #529's last acceptance criterion is a manual run: on the
  Wayland seat that printed `INCONCLUSIVE: it locked and confirmed…`, the same run must now print
  the failure, with the `NOT CONFIRMED after 48s` line still present below it.
- The push of this merge spends hermesvicowa's APPROVED on #569 (a push voids the approval, #269);
  the review row reads DISMISSED and `mergeStateStatus` reads BLOCKED until a reviewer is asked
  again. The re-ask is the supervisor's path, not a tick's.
- The nav transcription is now common to every wave (the same re-transcription landed on both
  sides); it pins this host's Chrome generation. A Chrome update re-breaks the witness on an
  unchanged page — #565 files the class. Before editing anything on a drift refusal, measure which
  side moved: the tree's nav markup/CSS, or the browser generation.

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
  admin's username or "" — never a placeholder string. The Account column's "nobody" cell is for
  records that name no account at all; do not "fix" it back to Username-always.
- Every body posted from a branch whose name claims a ticket needs a `Refs #N` line even when the
  number appears nowhere in the text — `scripts/check-close-verb.py` refuses otherwise. Run it
  over every body before posting.