# NEXT — #564 / issue-564 unit (D-0128)

State at push: branch `issue-564`. The first round shipped the audit page's
Account-column attribution (D-0127, over checkpoint `6d36d790`); this round re-records
the screenshot manifest so the verify leg's gate (#302) is green -- the pages fixture
seeds its audit rows in the writer's new actor shape (D-0128, over checkpoint
`22328353`), and the nav transcription is the sibling's, cherry-picked whole. Gate
verdicts and the post-push review state ride the pull-request body, never this file.

## What this unit shipped

- The web audit writer records the acting administrator: the audit hook's shape
  widens to (event, detail, actor), every mutation call site passes the session's
  username, and a pre-authentication event records an empty actor rather than a
  guessed one. The trail now answers "who changed this" for every mutation the
  interface can perform.
- The audit page's Account column falls back to the record's Actor when the record
  carries no target account, and says "nobody" only for a record neither field names
  -- a pre-authentication failure, a throttle -- where no account caused the event.
- The `?user=` filter matches Username or Actor exactly, so an admin's own mutations
  are found by the admin's name and a child's lockouts are found by the child's, as
  before.
- Four tests in `internal/web/audit_actor_test.go` pin the attribution, the empty
  actor, the three cells, and the filter on either field.
- Ten mutation anchors in `scripts/mutations/web.json` re-pointed at the widened call
  sites -- the writer's signature change moved the lines they guard; no mutant's
  intent changed, and the self-test holds.
- `DECISIONS/D-0127.md` -- the product call the ticket owed, and what lost.

This round (D-0128), to clear the verify leg's screenshot-manifest gate:

- The pages fixture's seeded audit rows follow the writer D-0127 widened:
  `override.granted` names the session account (`parent`), `auth.failure` records an
  empty actor, and the engine's rows carry Username and no actor -- the frame
  photographs the trail the product now writes, not a placeholder. The seed change is
  the prior tick's quarantined edit, restored from the supervisor's stash and
  re-verified against the writer.
- The nav transcription is the sibling unit's, cherry-picked whole (`7ae9d9c5`, the
  same change #567 and #568 carry): this host's Chrome renders the 360 px row wider
  than the 21 Nov boxes, and #565 measured the drift with the tree pinned -- the
  machine moved, not the page. The capture run validated those boxes on this tree
  independently: the witness passes, 6/6 pages fit at 360 px and 1024 px.
- The six pages-fixture frames are re-shot and the manifest re-recorded from the run's
  receipts (`runs/pages/capture.json`); the driver records atomically (#222), so the
  branch cannot ship five stale frames and one fresh one. `lock.png`, `testlock.png`
  and `users-no-profiles.png` stay carried -- their sources did not move on this tree,
  and an honest `carried_from` row is what the manifest says is honest when a run did
  not re-take them. `manifest.py check` is green: 9 photographs current.
- `DECISIONS/D-0128.md` -- the fixture-shape call, and what lost.

## What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a human merges.
2. The full mutation battery (`make check-mutations`, the per-mutant compile) was not
   run to completion before push: the self-test and the anchor match are verified at
   this head, and CI runs the battery as its own job.
3. Carried forward from the #559 unit's hand-off (its PR #560 merged at ebca4d08):
   - The login-button contrast finding, with its measurement: white on the ticket's
     #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1. The ticket's words are the spec until
     someone says otherwise, and nobody has; the darker #4a7aa7 (4.53:1, passes AA)
     is recorded in D-0119 as the auditable flip.
   - #539's boot-console observation: a person with PVE web credentials looks at a
     hung fresh clone's boot screen and records why early boot stalls. Until that is
     answered, whether `create` verifies is luck, and the harness can only tell you
     which.
   - #529's last acceptance criterion is a manual run: on the Wayland seat that
     printed `INCONCLUSIVE: it locked and confirmed…`, the same run must now print
     the failure, with the `NOT CONFIRMED after 48s` line still present below it.
4. The screenshot-manifest census wall (#566, escalated as D-0125 on PR #569): the
   two frames `lock.png` and `testlock.png` pin a two-lockable-session census this
   box no longer holds. This branch does not touch them and does not carry #567's
   stack; whoever merges next reconciles. This round cleared the gate for the six
   pages-fixture frames on this tree; `users-no-profiles.png` also stays carried here
   because its sources did not move on this branch (on #567's tree `app.css` moved and
   it was re-taken -- the merge takes #567's re-taken frame). The re-transcription
   (`7ae9d9c5`) is the same change #567 and #568 carry; when those merge first, this
   branch's copy collapses to nothing and the merge takes the stack's. Expect
   `users-no-profiles.png` and `manifest.json` to conflict at that merge and resolve
   them in the stack's favour: its re-taken frame is the one that matches the moved
   `app.css`.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges.
- The audit hook's shape is (event, detail, actor): a new audit call site must pass
  the acting admin's username or "" -- never a placeholder string like "unknown" or
  "admin". The trail's Actor is evidence; a placeholder recorded as the actor would
  make `?user=<placeholder>` a filter over accounts that performed nothing.
- The Account column's "nobody" cell is for records that name no account at all; do
  not "fix" it back to Username-always.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`; `DECISIONS.md`
  is read, never appended.
- The nav transcription boxes (`_NAV_ROWS`/`NAV_HEADER` in `testing/capture/pages.py`)
  are machine-rendered geometry: Chrome on the capturing host measures them, not the
  tree. A Chrome update re-breaks them on an unchanged page -- #565 files the class.
  Before editing anything on a drift refusal, measure which side moved (the refusal's
  own tie-break): the tree's nav markup/CSS, or the browser generation.
