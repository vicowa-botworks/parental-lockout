# NEXT — issue-563 unit (D-0121), with the conflict:567 merge round (D-0129)

State at push: branch `issue-563`. The stack ships the fix that keeps
column headings whole (D-0121, over checkpoint `7b8791e7`); this round
merges origin/main -- #570's audit-actor round, D-0127/D-0128 -- into the
stack so PR #567 can merge (D-0129, over checkpoint `d19cadd7`). Gate
verdicts and the post-push review state ride the pull-request body, never
this file.

## What this unit shipped

The merge round (D-0129):

- origin/main (`8242b125`) merged into `issue-563`. Git refused three
  paths: NEXT.md (this page), `audit.png`, and `manifest.json`. The other
  paths both sides touched needed no arbitration, measured:
  `testing/capture/pages.py` is byte-identical on both sides (the nav
  re-transcription, `8423a9a7` == `7ae9d9c5`), and the five shared
  pages-fixture frames are byte-identical too -- the 360 px frames sit
  below the 40rem threshold where the heading rule applies, so main's
  re-capture of them equals the stack's.
- The manifest adjudicated row by row: the photo gate (#302) orders a
  photographed claim against the post-merge history -- a row passes when
  the page's newest source commit is an ancestor of the claim's capture
  head -- and exactly one assignment orders everywhere. `audit.png` keeps
  main's row and main's bytes: the merged audit page's newest source is
  main's `6de73d02`, and main's claim `7ae9d9c5` is the only head that
  descends from it. The six re-taken frames keep the stack's rows: every
  other page's newest source on the merged tree is the stack's `e2286347`
  (`app.css` sits in every page's source set), and the stack's claim
  `8423a9a7` is the head that descends from it. `users-no-profiles.png`
  takes the stack's re-taken frame, as main's own hand-off page directed.
  `lock.png` and `testlock.png` stay carried on both sides -- the census
  wall is unchanged by this merge. The merged manifest's header names the
  newer capture run (main's, `7ae9d9c5` at 2026-12-15T00:31:26Z) so the
  document stamp does not move backwards; every row keeps its own claim.
- `DECISIONS/D-0129.md` -- the row-by-row call, and what lost.

The stack's own round (D-0121, the PR's substance):

- `internal/web/static/app.css` -- `table.rows thead th { overflow-wrap: normal; }`
  (#563): the mechanism (`overflow-wrap: anywhere` on `body` gives every
  cell a min-content width of one character, so the auto table layout can
  squeeze a heading's column below its heading), the measurement before
  and after, and the `white-space: nowrap` variant that lost on a measured
  number (a 660 px document in a 641 px viewport on /users) all live in
  the rule's own comment. Row headers keep their wrapping -- usernames are
  bounded nowhere -- and the phone pass keeps its wrapping too: below 40rem
  the thead is out of the layout.
- `internal/web/narrow_width_test.go` -- `TestTheStylesheetKeepsColumnHeadingsWhole`,
  pinning the rule with its selector. The effect is measured by the #561
  walk's `phase_ui_measurements`, but that is a manual run and CI has no
  Chrome.
- `DECISIONS/D-0121.md` -- the route and what lost: nowrap (measured),
  break-word (the stylesheet's own measurement of itself), per-column
  min-width, `table-layout: fixed`, a wider breakpoint, the bare `th`
  selector.
- `docs/screenshots/360/` -- seven of the nine frames re-taken on this tree
  after the rule moved every page's source (`app.css` sits in every page's
  source set, and `manifest.py check` refuses a PNG whose sources have moved
  since it was photographed -- #302's contract): the six `pages`-fixture frames
  and the `pages-noprof` frame, dated by their runs' receipts
  (`runs/pages/capture.json`, `runs/pages-noprof/capture.json`) through the
  named `record` step. The remaining two -- `lock.png`, `testlock.png` -- cannot
  be re-taken on this machine at all; the census wall is #566.

## What is still owed (all of it, none silent)

1. Review of this branch's pull request as merged. The merge consumes the
   approval the PR carried at `b3a700f5`; approvals come from others, and a
   human merges.
2. #566, the census wall (escalated as D-0125 on PR #569): `lock.png` and
   `testlock.png` pin a two-lockable-session census this box no longer
   holds (measured 2026-12-14: `plock status --json` answers zero sessions,
   no warnings), and every door the fixture contract leaves for re-taking
   them is closed by design on a headless machine: setup refuses a zero
   census, the drivers refuse a page whose rows disagree with the
   declaration, and `record` refuses to date a frame without a receipt. The
   verify leg stays red on exactly those two frames. This merge leaves both
   frames carried and does not settle the wall; the issue names the three
   readings, none is a unit's to settle.
3. #561 stays open: its substance was this fix (#563) and the product call
   #564 records -- the audit Account column rendering "nobody" for every
   admin event. #564's half landed on main via #570 (`8242b125`); this PR
   carries #563's half.
4. Carried forward from the #559 unit's hand-off page (its PR #560 merged
   at f50e2d33); all three were owed at that page's push, both source pages
   below name them, and none has been answered since:
   - The login button's contrast, measured in PR #560's body: white on the
     ticket's #a7c7e7 is 1.75:1, below WCAG AA. The ticket's words are the
     spec until someone says otherwise, and nobody has; the darker blue is
     a one-line change in `internal/web/static/login.css`.
   - #555's boot-console observation: a person with PVE web credentials
     looks at a hung fresh clone's boot screen and records why early boot
     stalls. The issue carries the `question` label for exactly this.
   - #529's last acceptance criterion is a manual run (the issue closed
     2026-12-12; whether the run happened is not verifiable from this
     tree): on the Wayland seat that printed `INCONCLUSIVE: it locked and
     confirmed…`, the same run must now print the failure, with the
     `NOT CONFIRMED after 48s` line still present below it.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on
  the pull request, a human merges.
- The pages' styling cannot go inline: the site CSP is `default-src
  'self'` with no style-src, and the CSP guard forbids 'unsafe-inline'. An
  external stylesheet is the only shape (D-0119).
- The audit hook's shape is (event, detail, actor): a new audit call site
  must pass the acting admin's username or "" -- never a placeholder string
  like "unknown" or "admin". The trail's Actor is evidence; a placeholder
  recorded as the actor would make `?user=<placeholder>` a filter over
  accounts that performed nothing.
- The Account column's "nobody" cell is for records that name no account at
  all; do not "fix" it back to Username-always.
- The nav transcription boxes (`_NAV_ROWS`/`NAV_HEADER` in
  `testing/capture/pages.py`) are machine-rendered geometry: Chrome on the
  capturing host measures them, not the tree. A Chrome update re-breaks
  them on an unchanged page -- #565 files the class. Before editing
  anything on a drift refusal, measure which side moved (the refusal's own
  tie-break): the tree's nav markup/CSS, or the browser generation.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.
- The capture suite is manual by construction (Chrome, a fixture daemon, a
  real machine account), so a stylesheet change owes a grep pin next to it;
  `internal/web/narrow_width_test.go` is where the page-layout pins live.
  The fixture census refuses a stale trail: re-run the fixture's setup
  script before every capture session.

---

## Carried: main's issue-564 unit page (D-0127/D-0128), merged at 8242b125

Carried whole, in its own words, as the record of what the merge brings in;
spent items marked spent, still-owed items left standing. The live page
above supersedes it for this branch.

### NEXT — #564 / issue-564 unit (D-0128)

State at push: branch `issue-564`. The first round shipped the audit page's
Account-column attribution (D-0127, over checkpoint `6d36d790`); this round re-records
the screenshot manifest so the verify leg's gate (#302) is green -- the pages fixture
seeds its audit rows in the writer's new actor shape (D-0128, over checkpoint
`22328353`), and the nav transcription is the sibling's, cherry-picked whole. Gate
verdicts and the post-push review state ride the pull-request body, never this file.

### What this unit shipped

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

### What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a human merges.
   (spent: #570 merged at 8242b125.)
2. The full mutation battery (`make check-mutations`, the per-mutant compile) was not
   run to completion before push: the self-test and the anchor match are verified at
   this head, and CI runs the battery as its own job. (spent: #570 merged -- CI runs
   the battery as its own job, and a failing PR cannot merge here.)
3. Carried forward from the #559 unit's hand-off (its PR #560 merged at ebca4d08):
   - The login-button contrast finding, with its measurement: white on the ticket's
     #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1. The ticket's words are the spec until
     someone says otherwise, and nobody has; the darker #4a7aa7 (4.53:1, passes AA)
     is recorded in D-0119 as the auditable flip.
   - #539's boot-console observation: a person with PVE web credentials looks at a
     hung fresh clone's boot screen and records why early boot stalls. Until that is
     answered, whether `create` verifies is luck, and the harness can only tell you
     which. (the observation itself is tracked as #555, split out of #539; #539
     closed 2026-12-13.)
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
   `app.css`. (the merge instruction is spent by the conflict:567 merge, D-0129:
   `manifest.json` and `users-no-profiles.png` resolved in the stack's favour, as
   this page directed; the wall itself stands -- the two frames stay carried, #566.)

### Hard rules for whoever picks this up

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
