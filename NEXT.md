# NEXT — issue-565 unit (D-0123/D-0135/D-0137), with the conflict:568 merge resolution (D-0133, D-0135, D-0137)

State at push: branch `agent/conflict-568`, cut from `issue-565`'s head `13ee86c6` --
pull request #568's head, human-APPROVED at exactly that commit (two approvals; the
review of 2026-12-16T07:06Z at this head is a correction and names no re-ask). Pushing
`issue-565` would spend that approval, unrecoverable by any verb this unit has, so the
unit stacks instead. Round 1 (D-0133, `fc4f0798`) merged the stack base at `f4fc5026`;
round 2 (D-0135, `70a722b5`) merged the stack base's head `ae01d628`; main has since
absorbed the whole stack (#567, merged 2026-12-16) and landed the census re-take's union
record (D-0136), so round 3 (D-0137, this merge) merges `origin/main` at `247700c5`
directly -- the stack base is now main itself, and the pull request against main is
mergeable by construction. #568 stays open; its head is an ancestor of this branch's.
Gate verdicts and the post-push review state ride the pull-request body, never this file.

## What the first merge round shipped (D-0133)

- The merge target is the stack base, `origin/issue-563`: main's tip `0a5c29e3` is an
  ancestor of the stack head (the D-0132 round merged it), so merging against the
  stack's base collapses #567's two merge rounds and the audit re-take into this
  branch in one move, and the pull request against main is mergeable by construction.
- Git refused two paths: `NEXT.md` (both waves rewrote it whole) and `manifest.json`
  (this branch's D-0130 adjudication against the stack's union re-record). Everything
  else resolved clean, measured: `testing/capture/pages.py` and `testing/capture/cdp.py`
  take this branch's files -- the other sides' only contribution to either is the nav
  re-transcription both already carry -- and `DECISIONS/D-0120.md` takes this branch's
  re-aimed citation. Main's `DECISIONS/D-0129.md` (the #572 re-take route) and the
  stack's `DECISIONS/D-0132.md` arrive as new files: no id collision, this branch's
  D-0130 is unshared.
- `manifest.json` takes the stack's side whole: measured a strict superset of D-0130's
  adjudication -- 19 re-dated lines (the header, seven `photographed` blocks, the audit
  row's `sources_rev` to `c30a3410`, two `carried_from`), zero PNG movement. The re-take
  at `ada723f2` re-dates the audit row on the stack's own line; measured at this merge
  the gate still refuses the audit row -- the merge puts the audit page's newest source
  at `13ee86c6`, this branch's D-0130 merge, above the re-take head -- so the audit row
  needs one more re-record at this head, owed below.
- `NEXT.md` is one page carrying both waves as written -- this branch's #565 round
  (D-0130) below, the stack's #567 rounds (D-0129 renumbered D-0132, the audit re-take)
  below that -- with the stack's corrections applied where the two pages contradict:
  #561 closed 2026-12-14T20:25:19Z, not open; the census wall is #566 closed
  2026-12-16T00:41:30Z and superseded by #572, open; the `/audit` re-record D-0130
  named as owed is spent by the re-take at `ada723f2`.
- The measured gate state at this merge: red on three frames -- `audit.png` (the
  merge re-moves the audit page's newest source to `13ee86c6`, above the stack's re-take
  head) and `lock.png`/`testlock.png`, the census wall. The full verdict rides the
  pull-request body at the pushed head.

## The second merge round (D-0135): the stack's current base -- carrying main's tip -- merges in, and the collided D-0130 refiles here

- Merge target: `origin/issue-563` at `ae01d628` -- the stack's third merge round
  (D-0134), which carries main's tip `5286fb47` (#574's testfarm re-take, merged
  2026-12-16T09:57Z), measured. Same rule as round 1: merge the stack's base, not
  main, and the pull request against main is mergeable by construction.
- Git refused two paths: `DECISIONS/D-0130.md` (add/add -- main's #572 re-take
  record and this branch's first-merge adjudication hold one id) and `NEXT.md`
  (both waves rewrote it whole).
- Main's D-0130 is taken whole -- merged history, cited by PR #574 and its review
  -- and this branch's adjudication refiles as `DECISIONS/D-0135.md` (allocator,
  journalled, REFRESH 0s on the re-read; substance carried, the renumber
  recorded). The base owns the ids merged into it: D-0132's own recorded rule.
  "D-0130" in this branch's commit messages and in the carried issue-565 page
  below names the entry now filed at D-0135; the tree's `DECISIONS/D-0130.md`
  from `5286fb47` names main's.
- `manifest.json` and the two census frames merge clean, measured:
  `docs/screenshots/360/` is byte-identical between the round-1 head `fc4f0798`
  and the merge base `f4fc5026`, so the stack's third-round union re-record
  (D-0134) imports without a fourth derivation of rows measured three times.
  `internal/web/` is byte-identical between `fc4f0798` and `ae01d628`, so no
  row's ordering moves here.
- This page: extended with the second round; the stack's current page (`ae01d628`)
  is carried as written below, replacing the `f4fc5026`-era carry -- the stack
  unit published a successor, and its page carries main's current pages.
- The gate at this merge (measured): `manifest.py check` is red on three frames.
  `lock.png` and `testlock.png` are the two rows D-0134 measured as aged (the
  merged tree's newest source for those pages, the stack's `e2286347`, is not an
  ancestor of main's claim `0a5c29e3`); the repair is the testfarm re-take on a
  tree carrying the merged sources, owed below. `audit.png` is round 1's red, not
  round 2's: `fc4f0798` already carried it (D-0133 measured the same three), and
  the merged history keeps `13ee86c6` -- round 1's merge, which moved the audit
  page's source -- above the imported claim `ada723f2`, so the union's re-date
  does not clear it here; the repair is a pages-fixture re-run and union record at
  this head (headless-capable; the precedent is `ada723f2`), owed below.

## The third merge round (D-0137): main absorbed the stack (#567) and landed the census re-take (D-0136); this round merges main directly

- Merge target: `origin/main` at `247700c5` -- #567 merged the whole stack (`issue-563`
  at `ae01d628`) into main on 2026-12-16, and the census re-take's union record landed
  with it (D-0136, `fa47bd03`: the two census frames re-shot on clone 101 at the merged
  tree, pixels byte-identical to the stack's frames, the manifest gate green on main at
  rc 0). The stack base is now main itself, so rounds 1 and 2's rule -- merge the stack's
  base, not main -- has nothing left to chase: this round merges main directly, and the
  merge result carries main's tip as an ancestor, so the pull request against main is
  mergeable by construction.
- Git refused one path: `NEXT.md` (both waves rewrote it whole). Everything else resolved
  clean, measured: `docs/screenshots/360/manifest.json` imports main's D-0136 union
  record whole -- this branch has not touched the screenshots directory since the merge
  base `ae01d628` -- `DECISIONS/D-0136.md` arrives as a new file, and the #565 delta
  (`testing/capture/cdp.py`, `testing/capture/pages.py`) and this branch's entries
  (D-0123/D-0133/D-0135) are untouched by the merge.
- The gate at this merge (measured): `manifest.py check` is red on exactly one frame --
  `audit.png`, the same row round 1 named and round 2 measured: the merged history keeps
  `13ee86c6` (round 1's merge, which moved the audit page's source) above the imported
  claim `ada723f2`, and the run that took the pixels (`cb1a7b93`) and the claim both sit
  behind it. `lock.png` and `testlock.png` are green at this merge for the first time:
  main's D-0136 re-shoot receipts cover the merged tree's census-page sources. The audit
  row's repair is prescribed and headless-capable at this head; spent within this
  tick (owed item 1 below).
- This page: extended with the third round; main's current page (`247700c5` -- the stack
  page with the census re-take landing, D-0136) is carried as written below, replacing
  the `ae01d628`-era carry.

## What this branch carries (both waves, in brief)

- The #563 stack's substance (D-0121, in main via #567 since 2026-12-16):
  `internal/web/static/app.css` keeps column headings whole (`table.rows thead th { overflow-wrap: normal; }`), pinned by
  `internal/web/narrow_width_test.go`; seven of the nine frames re-taken on the moved
  sources, the census wall's two carried.
- The #565 delta (D-0123): `testing/capture/cdp.py` reads the live browser generation
  off `Browser.getVersion` and lets it choose the drift refusal's tail; the
  `testing/capture/pages.py` self-test carries the two attribution rules.
- The stack's merge rounds (D-0129, renumbered D-0132) and the audit re-take
  (`ada723f2`, union record at `5ed94384`): main merged twice into the stack, the pages
  fixtures re-run headless, all seven receipt-backed frames re-dated from the runs'
  receipts.
- Round 1 (D-0133): the conflict:568 resolution above; round 2 (D-0135): the stack's current base -- carrying main's tip -- merged in, the collided D-0130 refiled as D-0135; round 3 (D-0137): main itself -- stack absorbed via #567, census re-take landed via D-0136 -- merged in, the D-0136 union record imported clean.

## What is still owed (all of it, none silent)

1. ~~The audit row's re-record at this merge~~ (spent 2026-12-16, this tick: the
   pages and pages-noprof fixtures re-run headless at this merge --
   Chrome 159.0.8154.58, the pinned `NAV_BROWSER` generation, measured before the
   run -- all seven receipt-backed frames byte-identical to the committed set, and
   the union record re-dates them at the merge head with both fixtures' receipts;
   `manifest.py check` green, rc 0, "9 photographs current", the follow-up commit
   carrying the re-recorded manifest). The history stands: the row was red at every
   merge round because the merged history keeps `13ee86c6` (round 1's merge, which
   moved the audit page's source) above every imported claim; the re-run is the
   repair #302's own sentence names, and hand-editing the row's rev to the merge
   would have been the invention #301/#294 name. `lock.png`/`testlock.png` stay
   carried -- their farm receipts' evidence is reachable through `carried_from`
   `ae01d628`, and the gate's carried sentence says so.
2. Review of this round's pull request, and the merge. Approvals come from others and a
   human merges; nobody has been re-asked -- requesting the review is the supervisor's
   path, not a tick's. #568's head is an ancestor of this branch's; whether #568 stays
   or closes as superseded once this merges is the human's call, not this tick's.
3. ~~The census wall's two frames, `lock.png` and `testlock.png`~~ (spent 2026-12-16:
   the re-take landed on main as D-0136 -- fresh clone 101, census fixed in-guest, both
   fixtures FIT at 2/2, pixels byte-identical to the stack's frames, union record with
   both receipts, `manifest.py check` green on main at rc 0 -- and this round's merge
   imports those rows, measured green at this merge above). The history stands: #566
   closed 2026-12-16T00:41:30Z, superseded by #572 (open), the route decision merged on
   main at `0a5c29e3`, the re-take delivered on clone 101 with zero residue.
4. Carried forward from the #559 unit's hand-off (its PR #560 merged at f50e2d33); all
   three were owed at that page's push, both source pages below name them, and none has
   been answered since:
   - The login button's contrast, measured in PR #560's body: white on the ticket's
     #a7c7e7 is 1.75:1, below WCAG AA. The ticket's words are the spec until someone
     says otherwise, and nobody has; the darker blue is a one-line change in
     `internal/web/static/login.css`.
   - #555's boot-console observation: a person with PVE web credentials looks at a hung
     fresh clone's boot screen and records why early boot stalls. The issue carries the
     `question` label for exactly this.
   - #529's last acceptance criterion is a manual run: on the Wayland seat that printed
     `INCONCLUSIVE: it locked and confirmed…`, the same run must now print the failure,
     with the `NOT CONFIRMED after 48s` line still present below it.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges. Merging is denied to a tick.
- The pages' styling cannot go inline: the site CSP is `default-src 'self'` with no
  style-src, and the CSP guard forbids 'unsafe-inline' (D-0119). An external stylesheet
  is the only shape.
- The audit hook's shape is (event, detail, actor): a new audit call site must pass the
  acting admin's username or "" -- never a placeholder string like "unknown" or
  "admin". The trail's Actor is evidence.
- The Account column's "nobody" cell is for records that name no account at all; do not
  "fix" it back to Username-always.
- The nav transcription boxes (`_NAV_ROWS`/`NAV_HEADER` in
  `testing/capture/pages.py`) are machine-rendered geometry: Chrome on the capturing
  host measures them, not the tree. Before editing anything on a drift refusal, measure
  which side moved (the refusal's own tie-break): the tree's nav markup/CSS, or the
  browser generation.
- Clone 103 is an asset, not residue: the #572 route decision (D-0129 on main) names it
  the in-progress capture machine. Destroy it only when the re-take lands or is
  abandoned, with `purge=1`, and verify zero residue.
- `testing/farm/runs/` transcripts are secret-class -- they name a host, a vmid, and a
  console ticket's one-shot password: gitignored, never committed (#539).
- The census check refuses a capture whose live count does not equal the frame's
  declared one. Do not stub the census: a stubbed census is the invention #302/#294
  name, forbidden by #572's hard rules.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.
- The capture suite is manual by construction (Chrome, a fixture daemon, a real machine
  account), so a stylesheet change owes a grep pin next to it;
  `internal/web/narrow_width_test.go` is where the page-layout pins live. The fixture
  census refuses a stale trail: re-run the fixture's setup script before every capture
  session.

---

## Carried: issue-565's own unit page (D-0123/D-0130), as written at 13ee86c6

(Renumbered: the adjudication entry this page names as D-0130 is now filed at
`DECISIONS/D-0135.md` -- main merged a different D-0130 via #574 while this branch
sat unmerged; see D-0135.)

### NEXT — issue-565 unit (D-0123), with the conflict:568 merge round (D-0130)

State at push: branch `issue-565`, pull request #568. The branch carries the
#563 stack -- the fix that keeps column headings whole (D-0121, over
checkpoint `7b8791e7`) -- plus this branch's own delta, the nav drift
refusal's attribution (D-0123, over checkpoint `97b7fcd8`); this round
merges origin/main -- #570's audit-actor round, D-0127/D-0128 -- into it so
PR #568 can merge (D-0130, over checkpoint `b7bb4416`). Gate verdicts and
the post-push review state ride the pull-request body, never this file.

### What this unit shipped

The merge round (D-0130):

- origin/main (`8242b125`) merged into `issue-565`. Git refused four paths:
  NEXT.md (this page), `audit.png`, `manifest.json`, and
  `testing/capture/pages.py` -- the last because this branch carries the #565
  delta on top of the nav re-transcription both sides share (`8423a9a7` ==
  `7ae9d9c5`, patch-identical, measured byte-identical). The pages.py
  resolution is this branch's own file: main's only contribution to it is
  that re-transcription, already carried whole, so the merged file equals
  `36207cd7`'s byte for byte and the diff against main's is exactly the #565
  delta. The five shared pages-fixture frames are byte-identical on both
  sides -- the 360 px frames sit below the 40rem threshold where the heading
  rule applies, so main's re-capture of them equals the stack's -- and
  `users-no-profiles.png` takes the stack's re-taken frame, as main's own
  hand-off page directed.
- The manifest adjudicated row by row, the same ordering the parallel merge
  on `issue-563` (PR #567, D-0129) adjudicated -- same two inputs: this
  branch's manifest is byte-identical to the stack head's, and the photo gate
  (#302) orders a photographed claim against the post-merge history -- a row
  passes when the page's newest source commit is an ancestor of the claim's
  capture head -- and exactly one assignment orders everywhere. `audit.png`
  keeps main's row and main's bytes: the merged audit page's newest source is
  main's `6de73d02`, and main's claim `7ae9d9c5` is the only head that
  descends from it. The six re-taken frames keep the stack's rows: every
  other page's newest source on the merged tree is the stack's `e2286347`
  (`app.css` sits in every page's source set), and the stack's claim
  `8423a9a7` is the head that descends from it. `lock.png` and `testlock.png`
  stay carried on both sides -- the census wall is unchanged by this merge.
  The merged manifest's header names the newer capture run (main's,
  `7ae9d9c5` at 2026-12-15T00:31:26Z) so the document stamp does not move
  backwards; every row keeps its own claim.
- `DECISIONS/D-0130.md` -- the row-by-row call, and what lost.
- The gate at this merge commit is red on three frames, and the three are
  this merge's whole honest cost: `/audit` -- this merge is itself the audit
  page's newest source (it takes main's `audit.tmpl` and the stack's
  `app.css`, so it differs from both parents and git cannot simplify past
  it), so no pre-merge claim orders against it, and the gate's instruction
  is a re-run and re-record at this merge, which rides the pull-request body
  as owed unless a follow-up delivers it; and `lock.png`/`testlock.png`, the
  census wall (#566, escalated as D-0125 on PR #569), carried untouched.

The #565 round (D-0123, this branch's own delta):

- `testing/capture/cdp.py` -- the nav drift refusal reads the live browser
  generation off `Browser.getVersion`, compares it with the constant
  `NAV_BROWSER` records the transcription as measured on, and lets the
  comparison choose the tail: a changed generation names the browser as the
  drift's candidate cause and the re-measurement remedy, and says the drift
  is not by itself a finding against the page; a same generation keeps the
  traditional stale tail and closes the browser explanation with the version
  read; an unreadable side refuses to attribute rather than guess. The drift
  facts are unchanged; the attribution sentence follows them.
- `testing/capture/pages.py` -- the self-test gains two rules on the #468
  leg's own break (the attribution tails, with the same-generation arm as the
  control, and the driver carrying the version off the session), and the fake
  session grows the version the driver reads.
- `DECISIONS/D-0123.md` -- the attribution call, and what lost.
  `DECISIONS/D-0120.md` -- its `cdp.py` citation re-aimed at the line the
  docstring moved to.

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
  and the `pages-noprof` frame, dated by their runs' receipts through the
  named `record` step. The remaining two -- `lock.png`, `testlock.png` -- cannot
  be re-taken on this machine at all; the census wall is #566.

### What is still owed (all of it, none silent)

1. Review of this branch's pull request as merged. The merge consumes the
   approval the PR carried at `36207cd7`; approvals come from others, and a
   human merges. The post-push review state is re-read at push and rides the
   pull-request body.
2. The re-run and re-record at this merge for `/audit` (D-0130): the merge is
   itself the audit page's newest source, so no pre-merge claim orders
   against it, and the gate's instruction is a re-run and re-record -- the
   receipt the new run leaves beside its fixture.env is what re-dates the
   row. Hand-editing the row's rev to the merge is the one move this
   folder's own history (#301, #294) names as the invention.
3. #566, the census wall (escalated as D-0125 on PR #569): `lock.png` and
   `testlock.png` pin a two-lockable-session census this box no longer
   holds (measured 2026-12-14: `plock status --json` answers zero sessions,
   no warnings), and every door the fixture contract leaves for re-taking
   them is closed by design on a headless machine: setup refuses a zero
   census, the drivers refuse a page whose rows disagree with the
   declaration, and `record` refuses to date a frame without a receipt. The
   verify leg stays red on exactly those two frames. This merge leaves both
   frames carried and does not settle the wall; the issue names the three
   readings, none is a unit's to settle.
4. #561 stays open: its substance was this fix (#563) and the product call
   #564 records -- the audit Account column rendering "nobody" for every
   admin event. #564's half landed on main via #570 (`8242b125`); this PR
   carries #563's half.
5. Carried forward from the #559 unit's hand-off page (its PR #560 merged
   at f50e2d33); all three were owed at that page's push and none has been
   answered since:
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

### Hard rules for whoever picks this up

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

### Carried: main's issue-564 unit page (D-0127/D-0128), merged at 8242b125

Carried whole, in its own words, as the record of what the merge brings in;
spent items marked spent, still-owed items left standing. The live page
above supersedes it for this branch.

#### NEXT — #564 / issue-564 unit (D-0128)

State at push: branch `issue-564`. The first round shipped the audit page's
Account-column attribution (D-0127, over checkpoint `6d36d790`); this round re-records
the screenshot manifest so the verify leg's gate (#302) is green -- the pages fixture
seeds its audit rows in the writer's new actor shape (D-0128, over checkpoint
`22328353`), and the nav transcription is the sibling's, cherry-picked whole. Gate
verdicts and the post-push review state ride the pull-request body, never this file.

#### What this unit shipped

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

#### What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a human merges.
   (spent: #570 merged at 8242b125.)
2. The full mutation battery (`make check-mutations`, the per-mutant compile) was not
   run to completion before push: the self-test and the anchor match are verified at
   this head, and CI runs the battery as its own job. (spent: #570 merged -- CI runs
   the battery as its own job, and a failing PR cannot merge here.)
4. Carried forward from the #559 unit's hand-off (its PR #560 merged at ebca4d08):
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
   `app.css`. (the merge instruction is spent by the conflict:568 merge, D-0130:
   `manifest.json` and `users-no-profiles.png` resolved in the stack's favour, as
   this page directed; the wall itself stands -- the two frames stay carried, #566.)

#### Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges.
- The audit hook's shape is (event, detail, actor): a new audit call site must pass
  the acting admin's username or "" -- never a placeholder string like "unknown" or
  "admin". The trail's Actor is evidence; a placeholder recorded as the actor would make
  `?user=<placeholder>` a filter over accounts that performed nothing.
- The Account column's "nobody" cell is for records that name no account at all; do
  not "fix" it back to Username-always.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.
- The nav transcription boxes (`_NAV_ROWS`/`NAV_HEADER` in `testing/capture/pages.py`)
  are machine-rendered geometry: Chrome on the capturing host measures them, not the
  tree. A Chrome update re-breaks them on an unchanged page -- #565 files the class.
  Before editing anything on a drift refusal, measure which side moved (the refusal's
  own tie-break): the tree's nav markup/CSS, or the browser generation.
---


## Carried: issue-563 unit page (D-0121, with D-0129/D-0132/D-0134 and the census re-take landing D-0136), as written at 247700c5

### NEXT — issue-563 unit (D-0121), with the conflict:567 merge rounds (D-0129, D-0132, D-0134) and the census re-take landing (D-0136)

State at push: branch `issue-563`, pull request #567. The stack ships the fix that keeps
column headings whole (D-0121, over checkpoint `7b8791e7`); the first merge round merges
origin/main -- #570's audit-actor round, D-0127/D-0128 -- into the stack (D-0129, over
checkpoint `d19cadd7`, landed `c30a3410`); the second merge round merges origin/main's
second advance -- #573, #572's re-take route decision, itself numbered D-0129 (D-0132,
over checkpoint `75e4f329`); the audit re-take the merge rounds owed landed headless
at `ada723f2`, clearing the verify leg's third red (owed item 1, now spent); and the
third merge round merges origin/main's third advance -- #574, #572's testfarm re-take
of the two census frames (D-0130) -- into the stack (D-0134, over checkpoint
`58c6f657`): the union keeps both re-takes, and the merge ages main's two receipt rows
against the stack's `app.css` commit (owed item 3) -- and that re-take landed this
round (D-0136): both census frames re-shot on a fresh testfarm clone at the merged
tree, pixels byte-identical to the committed set, union record restores the manifest
gate to rc 0. Gate verdicts and the post-push review state ride the pull-request
body, never this file.

### What this unit shipped

The census re-take lands (D-0136):

- The two census frames the merge aged -- `lock.png` and `testlock.png`, refused by
  the claim arm because their capture head `0a5c29e3` does not carry the stack's
  `app.css` commit `e2286347` -- re-shot on a fresh testfarm clone (101,
  `plock-cap-567`) at `ae01d628`, the merged-sources tree: census fixed in-guest
  (a `getty@tty2` autologin override; kid holds two lockable sessions, read live
  through `loginctl`), Chrome 159.0.8154.107, plock built in-guest, both fixtures
  FIT as kid at census 2/2. The frames came back byte-identical to the committed
  pixels (the fix is inert at 360 px), so the commit carries the manifest alone.
- Recorded under the union rule: four `--fixture-env` (this host's `pages` and
  `pages-noprof`, the guest's `lock` and `testlock`) plus `--shot` on all nine
  frames, because `record` stamps a receipt only for shot frames and a record over
  the two new envs alone would drop the seven pages receipts (caught and redone).
  The landed manifest is the preceding tick's artifact, restored from the
  supervisor's dispatch-time quarantine and measured rc 0 here: nine photographs
  current against their sources, nine receipt-backed.
- Clone 101 destroyed the same tick: harness destroy, graceful shutdown answered in
  ~5 s, `purge=1`, residue verified twice -- by the harness (config gone, vmid
  absent, no `vm-101*` volumes) and independently (pool `testlab` back to
  100/9000/9001, `cluster/nextid` unmoved at 101, the clone having been
  explicit-vmid). What remains is CI: the rollup at the pushed head is the arbiter
  (#377).

The third merge round (D-0134):

- origin/main (`5286fb47` -- #574's testfarm re-take of the two census frames,
  D-0130) merged into `issue-563`. Git refused two paths:
  `docs/screenshots/360/manifest.json` (both sides re-recorded it: main's run
  re-shot lock/testlock receipt-backed at `0a5c29e3` and re-ground the other
  seven as `carried_from` 7ae9d9c5, because the pages receipts never left the
  old host -- D-0130 names that re-grounding the record's side effect, not a
  verdict on the stack's rows; this branch's run re-dated those seven from
  their receipts at `ada723f2`) and `NEXT.md` (both waves rewrote it whole).
  Everything else merged clean and takes the side that moved it: main's
  re-shot `lock.png`/`testlock.png` pixels and `DECISIONS/D-0130.md` from
  main; the stack's sources, the seven re-dated frames' pixels and
  `DECISIONS/D-0132.md` from the stack.
- The manifest adjudicated row by row, keeping both intents: the seven
  receipt-backed rows stay this branch's -- their receipts are on this host
  (`runs/pages/capture.json`, `runs/pages-noprof/capture.json`, both at
  `ada723f2`), which is the vouching main's record could not do and D-0130
  named a fresh unit's work -- and `lock.png`/`testlock.png` take main's
  re-shot rows whole: receipt-backed at `0a5c29e3`, `png_sha256` measured
  equal to the files on disk at the merge. The header takes main's newer run
  (`6edc29e2` at 2026-12-16T09:34:10Z) -- the document stamp does not move
  backwards, the first merge round's rule. No row's rev was hand-edited: the
  invention #301/#294 name.
- The merge ages main's two receipt rows, measured, not feared: the claim arm
  (#302) dates a photographed row by its capture head and clears it only when
  the page's newest source commit is an ancestor of it, and the merged tree's
  newest source for the lock pages is the stack's `e2286347` (`app.css` sits
  in every page's source set), which is not an ancestor of main's `0a5c29e3`
  -- the two histories diverge, so no row shape orders them.
  `manifest.py check` at the merge reads rc 1 with exactly those two frames
  and the seven page frames green. The repair is the one the gate names --
  re-run the fixtures and re-record -- and the fixtures are the census-walled
  ones, so the re-take must run over the testfarm route (D-0129) on a tree
  carrying the merged sources, as a fresh unit (owed item 3).

The audit re-take (the `checks_failing:567` tick; owed item 1 below, now spent):

- The pages fixture and the pages-noprof fixture re-run headless at `ada723f2`,
  and the manifest re-recorded as a union record -- one `--fixture-env` per
  fixture photographed into the dir, `--shot` on every receipt-backed frame
  (owed item 1's prescription, measured 2026-12-15 on PR #569's branch). The
  Chrome generation was measured first: 159.0.8154.58, the pinned generation
  the transcription expects, so #565's drift class was not triggered.
- All seven receipt-backed frames are re-dated from the run's receipts
  (`runs/pages/capture.json`, `runs/pages-noprof/capture.json`, both at
  `ada723f2`). The pixels are byte-identical to the committed set -- a
  deterministic re-take, `git diff` moves no PNG -- so the commit carries the
  manifest alone. `audit.png`'s row is re-dated from the run's receipt and the
  verify leg's third red clears: the gate's "sources have moved to
  c30a34104ff3" refusal is gone.
- `lock.png` and `testlock.png` stay carried -- the census wall (#566, routed
  to #572's testfarm re-take) is unchanged by a headless re-take, and the
  verify leg stays red on those two frames until #572's re-take lands.

The second merge round (D-0132):

- origin/main (`0a5c29e3`) merged into `issue-563`. Git refused two paths:
  `DECISIONS/D-0129.md` (add/add -- two different decisions holding one id: main's #572
  re-take route, merged via #573, and this branch's first-merge adjudication) and
  `NEXT.md` (both waves rewrote it whole). Against the merge base `8242b125`, `0a5c29e3`
  moves only those two log paths -- no template, no stylesheet, no frame, no manifest
  row -- so the first merge's row-by-row adjudication stands as measured and nothing is
  re-adjudicated here.
- The base owns the ids merged into it: main's `DECISIONS/D-0129.md` is taken whole,
  byte-for-byte -- it is merged history, cited by PR #573 and its review -- and this
  branch's adjudication entry refiles as `DECISIONS/D-0132.md`, substance carried, the
  renumber recorded. "D-0129" in this branch's commit messages (`c30a3410`, `d19cadd7`)
  and in the review comments at `c30a3410` names the entry now filed at D-0132; the
  tree's D-0129 from `0a5c29e3` names main's.
- This page, corrected where the first merge's artifacts overstated (review at `c30a3410`,
  2026-12-16T03:42Z, plus live reads this round): the merged audit page's newest source
  is the merge commit itself, not main's `6de73d02` -- the gate measured "sources have
  moved to c30a34104ff3" -- so the audit row is red; the verify leg stands red on three
  frames (`/audit`, `/lock`, `/testlock`), not two; the audit re-record the first merge's
  entry claimed was supplied by a re-capture is not supplied -- the re-take is owed,
  named below; and #561 is closed (2026-12-14T20:25:19Z, measured), not open.
- The hand-off carries both waves: main's issue-572 page below, carried in its own words,
  its #573-review item marked spent by the merge at `0a5c29e3`.

The first merge round (D-0129, landed `c30a3410`):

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
  descends from it. (Corrected 2026-12-16, review at `c30a3410`: the audit
  page's newest source is the merge commit itself -- the gate measured
  "sources have moved to c30a34104ff3" -- so this row is red at the gate and
  stays red until the scheduled re-take below; the row-and-bytes choice
  stands, the ordering claim above does not.) The six re-taken frames keep
  the stack's rows: every other page's newest source on the merged tree is
  the stack's `e2286347` (`app.css` sits in every page's source set), and
  the stack's claim `8423a9a7` is the head that descends from it.
  `users-no-profiles.png` takes the stack's re-taken frame, as main's own
  hand-off page directed. `lock.png` and `testlock.png` stay carried on both
  sides -- the census wall is unchanged by this merge. The merged manifest's
  header names the newer capture run (main's, `7ae9d9c5` at
  2026-12-15T00:31:26Z) so the document stamp does not move backwards; every
  row keeps its own claim.
- `DECISIONS/D-0129.md` -- the row-by-row call, and what lost. (Renumbered:
  the entry is now filed at `DECISIONS/D-0132.md`; main merged a different
  D-0129 via #573 while this branch sat unmerged -- see D-0132.)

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

### What is still owed (all of it, none silent)

1. ~~The audit frame's re-take -- the verify leg's third red.~~ (spent: the
   re-take landed headless at `ada723f2` -- both page fixtures re-run at that
   head, union record with both fixtures' receipts on every receipt-backed
   frame, Chrome 159.0.8154.58 measured first; the audit row re-dates and the
   leg's reds drop to the two census-walled frames. See "What this unit shipped"
   above.) The original prescription, kept as the record of what was owed:
   The audit row
   carries main's pre-merge claim and the gate refuses it because the merge
   commit is itself the audit page's newest source; nothing in the tree
   supplies the re-record the first merge's entry claimed (measured, review
   at `c30a3410`, 2026-12-16T03:42Z). The re-take is headless-capable -- the
   pages fixture ran headless at `b3a700f5`, and the route decision sends only
   the non-headless work to the testfarm -- so one commit re-runs the pages
   fixture at the post-merge head and re-records `audit.png`'s row from the
   run's receipts, taking the manifest reds from three frames to the two
   routed ones. Record it as a union record, not a single-frame one:
   `record` stamps a receipt only for the frames named in `--shot` and drops
   the unshot frames' prior receipt blocks (measured 2026-12-15 on PR #569's
   branch), so the record carries one `--fixture-env` per fixture photographed
   into the dir and `--shot` on every frame. Measure the Chrome generation
   first: the transcription pins Chrome 159-era metrics and another generation
   refuses per #565's drift class.
2. Review of this branch's pull request as merged. The first merge's push
   spent the approval the PR carried at `b3a700f5` (the row now reads
   DISMISSED, dismissal commit `c30a3410`); the re-review at `c30a3410` is a
   COMMENT over the red gate, and this round's push spends nothing that
   stands. Approvals come from others, and a human merges; nobody has been
   re-asked -- requesting the review is the supervisor's path, not a tick's.
   (Updated at the third merge round: the reviews standing at `f4fc5026` are
   all COMMENTs over the red gate; neither the second nor the third merge
   round's push spends an approval -- there is none standing to spend.)
   (Updated at the census re-take round: same -- no approval stands at the
   pushed head, so this round's push spends nothing.)
3. ~~The two census frames, `lock.png` and `testlock.png`: the re-take lands on
   the merged tree.~~ (spent: the re-take landed -- D-0136, this round: fresh
   clone 101, census fixed in-guest, both fixtures FIT as kid at 2/2 on the
   merged tree `ae01d628`, pixels byte-identical to the committed set, union
   record restores the manifest gate to rc 0, clone destroyed with zero residue
   verified twice. See "What this unit shipped" above.) The original
   prescription, kept as the record of what was owed: the wall had moved, not
   cleared. (Superseded 2026-12-16 by the third merge round: this item
   said the frames stay carried and the wall is #572's to clear; #572's
   re-take landed via #574 -- D-0130: re-shot on clone 103 under the declared
   census, receipt-backed at `0a5c29e3`, clone destroyed with residue
   verified -- and this merge brings it in.) The merged tree ages those rows:
   the gate refuses both on the #302 claim arm because the stack's `app.css`
   commit `e2286347` -- in every page's source set -- is not an ancestor of
   the capture head `0a5c29e3` (measured at the merge: rc 1, exactly these
   two, the seven page frames green). The repair is a re-take on a tree
   carrying the merged sources: the fixtures are the census-walled ones (this
   box holds zero lockable sessions, measured 2026-12-14: `plock status
   --json` answers zero sessions, no warnings), so it runs over the testfarm
   route (D-0129) as a fresh unit, recording under the union rule -- one
   `--fixture-env` per fixture photographed into the dir, `--shot` on every
   frame. Clone 103 is destroyed (D-0130), so the re-take provisions fresh
   and destroys with `purge=1` + zero-residue verification. The verify leg
   stays red on those two frames until that lands.
4. #561's substance: this fix (#563, still open) and the product call #564
   records -- the audit Account column rendering "nobody" for every admin
   event. #564's half landed on main via #570 (`8242b125`); this PR carries
   #563's half. #561 itself is closed (measured 2026-12-16: closed
   2026-12-14T20:25:19Z); the closing reason is not readable from this box.
   (Corrected 2026-12-16: the first merge's page said "#561 stays open".)
5. Carried forward from the #559 unit's hand-off page (its PR #560 merged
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

### Hard rules for whoever picks this up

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
- Clone 103 is destroyed and verified (D-0130); do not look for it. A re-take
  of the census frames provisions fresh under D-0129's route and destroys with
  `purge=1`, verifying zero residue. The census check refuses a capture whose
  live count does not equal the frame's declared one: do not stub the census,
  it is the invention #302/#294 name.
- `testing/farm/runs/` transcripts are secret-class -- they name a host, a
  vmid, and a console ticket's one-shot password: gitignored, never committed
  (#539).

---

### Carried: main's issue-572 unit page (D-0130), merged at 5286fb47

Carried whole, in its own words, as the record of what this merge brings in;
spent items marked spent, still-owed items left standing. It supersedes the
D-0129-version carry this page held at the second merge round. The live page
above supersedes it for this branch.

#### NEXT — #572 / issue-572 unit (D-0130)

State at push: branch `issue-572`, pull request open for this tick. The lane's
first tick landed the route decision (D-0129: the re-take runs over the
guest-agent exec channel) and the provisioning clone 103 needed; the tick after
it staged the tree and ran the fixtures in-guest; THIS tick retrieves the
frames, records them, and closes the unit. The re-take is on this branch:
`docs/screenshots/360/lock.png` and `testlock.png` are re-shot under the
declared census (2 lockable sessions, read live through `/usr/bin/loginctl`),
receipt-backed at 0a5c29e3, and `manifest.json` records all nine frames. No
decision moves except D-0130 (the data plane and the record's side effects);
`Checkpoint: 6edc29e2` preceded it.

#### What this branch ships

- The re-shot `lock.png` (141708 B, sha256 2aa49a33...) and `testlock.png`
  (102266 B), each byte-equal to its in-guest receipt before it was written
  into the tree; `manifest.json` recorded under the union rule with
  `--fixture-env` per re-shot fixture and `--shot` per re-shot frame.
- `DECISIONS/D-0130.md` -- the data plane, the record's side effects (the seven
  pages frames re-ground as `carried_from` 7ae9d9c5 because their receipts never
  left the old host -- synthesizing them would forge #302's evidence chain), and
  the destroy of clone 103.
- Clone 103 destroyed this tick with `purge=1`, residue verified (vmid absent,
  no `vm-103*` volumes, pool restored, `cluster/nextid` back).

#### What is still owed (all of it, none silent)

1. Review of this PR. The gate state at push is quoted in the PR body: the
   manifest leg was run and is green (check sentence above); the full `make
   verify` had not completed when the tick's deadline hit, so the CI rollup at
   the pushed head is the arbiter (#377).
2. The seven pages frames carry no receipt on this host's evidence: the gate's
   sentence says their dates stand on the manifest's arithmetic (#302). A
   pages-fixture run with the receipts present would re-vouch them; that is a
   fresh unit, not this issue's remainder. (spent on this branch's tree: the
   stack holds the pages receipts and re-dated the seven frames from them at
   `ada723f2`; the merge takes those receipt-backed rows -- D-0134.)
3. Carried forward from the #564 unit's page (its PR #570 merged at 8242b125):
   - The login-button contrast finding, with its measurement: white on the
     ticket's #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1. The ticket's words are
     the spec until someone says otherwise, and nobody has; the darker #4a7aa7
     (4.53:1, passes AA) is recorded in D-0119 as the auditable flip. Its
     premise still holds: `internal/web/static/app.css` has not moved since
     a8adf959 (measured at this head).
   - #539's boot-console observation: a person with PVE web credentials looks at
     a hung fresh clone's boot screen and records why early boot stalls. #539
     closed 2026-12-13 (measured); whether the observation was answered on close
     is not readable from this box -- reopen it there if it was not.
   - #529's last acceptance criterion is a manual run: on the Wayland seat that
     printed `INCONCLUSIVE: it locked and confirmed…`, the same run must now
     print the failure, with the `NOT CONFIRMED after 48s` line still present
     below it. (#529's PR #534 merged at 361ed241; the manual run is the open
     half.)

#### Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges. Merging is denied to a tick.
- Clone 103 is destroyed and verified; do not look for it. A re-take of anything
  else provisions fresh under D-0129's route -- the census wall is why this unit
  existed, and stubbing a census is the invention #302/#294 name, forbidden.
- `testing/farm/runs/` transcripts are secret-class -- they name a host, a vmid,
  and a console ticket's one-shot password: gitignored, never committed (#539).
- The census check refuses a capture whose live count does not equal the frame's
  declared one. Do not stub the census.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.

---

### Carried: main's issue-564 unit page (D-0127/D-0128), merged at 8242b125

Carried whole, in its own words, as the record of what the merge brings in;
spent items marked spent, still-owed items left standing. The live page
above supersedes it for this branch.

#### NEXT — #564 / issue-564 unit (D-0128)

State at push: branch `issue-564`. The first round shipped the audit page's
Account-column attribution (D-0127, over checkpoint `6d36d790`); this round re-records
the screenshot manifest so the verify leg's gate (#302) is green -- the pages fixture
seeds its audit rows in the writer's new actor shape (D-0128, over checkpoint
`22328353`), and the nav transcription is the sibling's, cherry-picked whole. Gate
verdicts and the post-push review state ride the pull-request body, never this file.

#### What this unit shipped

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

#### What is still owed (all of it, none silent)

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

#### Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges.
- The audit hook's shape is (event, detail, actor): a new audit call site must pass
  the session's username or "" -- never a placeholder string like "unknown" or
  "admin". The trail's Actor is evidence; a placeholder recorded as the actor would make
  `?user=<placeholder>` a filter over accounts that performed nothing.
- The Account column's "nobody" cell is for records that name no account at all; do
  not "fix" it back to Username-always.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`; `DECISIONS.md`
  is read, never appended.
- The nav transcription boxes (`_NAV_ROWS`/`NAV_HEADER` in `testing/capture/pages.py`)
  are machine-rendered geometry: Chrome on the capturing host measures them, not the
  tree. A Chrome update re-breaks them on an unchanged page -- #565 files the class.
  Before editing anything on a drift refusal, measure which side moved (the refusal's
  own tie-break): the tree's nav markup/CSS, or the browser generation.
