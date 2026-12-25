# NEXT — issue-597 unit: the settings page's on and off options stand in a column, one option per paragraph

State at push: branch `issue-597`, two judgements on the record -- D-0154 (the move) and D-0164
(the conflict merge) -- and the review's decision-log repairs at `74215518`. The pull request for
#597 is open (#610); the re-review verdict and the merge belong to the reviewer and the supervisor,
not to a tick. The issue's line: "Put the on and off options on the settings page in a column for
all screen widths".

## What this branch shipped

- The move (`internal/web/templates/settings.tmpl`, `363d1314`, D-0154): each option of the
  enforcement pair stands in its own `<p>`, so the column is the paragraphs' own block boxes at
  every screen width -- no rule, no new class, no media query. The #202 census still measures the
  pair as before: `/settings` at `groups=5`, `states=1 drawn=1` at both viewports, and the pages
  fixture passed 6/6 at 360 and 1024 px on the re-shoot that followed.
- The conflict merge (`22b617b5`, D-0164): `origin/main` merged in place. `NEXT.md` took this
  branch's side; `docs/screenshots/360/manifest.json` took main's, by the measured mechanical
  reason D-0162 names -- the cleanly merged frames carry main's bytes after the merge, and `record`
  refuses a frame whose bytes moved and that the run does not name. The human approval on
  `478a92d7` was consumed by the push, as D-0164's what-lost arm names; the pull request returns
  to review, and the disclosure is on the PR.
- The re-shoot at the merge head (`a6a34a56`): the merged tree's seven page frames re-shot and
  union-recorded from fresh receipts, so the manifest's identity arm is satisfied at the head the
  review graded. `manifest.py check` at `74215518` answers rc 0: nine photographs current, the
  census pair carried (`carried_from baf023bec`), two frames dated by the file's arithmetic rather
  than a receipt (#302's shape).
- The decision-log repairs (`74215518`): the review's eight gate problems at `a6a34a56` --
  D-0164's heading shape (`## D-NNNN · `, the parser's ENTRY), its Options pipe-split, its
  verbatim `Chose:`, its bare-sha `Checkpoint:` (`68ff721ad844eb983ac748bd740b66ccf5b44e88`, the
  branch's own pre-merge checkpoint), D-0154's `app.css` pointer re-aimed at `:605` where the merge
  shifted the line, the ambiguous `README.md` citation re-pathed to
  `testing/capture/README.md:671`, and the two `manifest.py` citations re-anchored in the form
  D-0155, D-0156 and D-0162 already use. The debt returns to the recorded 191 and the ratchet
  judges again. No new judgement was taken, so no new entry and no checkpoint: the four repairs
  before these (a4775c3b, 0a61c1de, cf056cf7, 52e98f2d) set the shape.
- The gate at `74215518`: `make verify` runs every clause to the terminal `verify: OK` echo. The
  final head differs from it only by this page's `docs(next)` commit; the hand-off clauses pass at
  the final head, measured separately (`scripts/check-next-md.sh`).

## What is still owed

- The re-review: hermesvicowa graded `a6a34a56` CHANGES_REQUESTED with the layout and the re-shoot
  sound and the decision-log gate the only red; the repairs are at `74215518`. The verdict belongs
  to the reviewer -- no verb of this unit re-requests or restores an approval.
- The merge belongs to the supervisor. #610 measures MERGEABLE against main (25 Dec); the review
  state after this push is GitHub's dismissal setting's answer, read back at the push.
- Carried, named here so the next tick does not re-derive it: the census wall. `lock.png` and
  `testlock.png` are carried, not photographed, and any commit that moves a screenshot source ages
  them again; the only re-take route is D-0130's testfarm path (clone template 9001 on bottestfarm,
  run the lock fixtures in-guest under the real loginctl census, retrieve byte-exact, purge=1 with
  residue verified), and #603 is the open issue tracking it. At `74215518` the manifest check
  answers rc 0 and neither frame is flagged.
- Carried: the supervisor's quarantine stashes on the main worktree
  (`/home/aibot/prj/parental-lockout`). Measured 25 Dec they are five deep: `stash@{0}` (issue-598,
  pr:611, 25 Dec), `stash@{1}` (issue-599, pr:612), `stash@{2}` (issue-600), `stash@{3}` (the
  issue-597 re-shoot this page's previous wave described, superseded by `cfeb0f8c`), `stash@{4}`
  (issue-592). None is a tick's to clean up or to adopt.
- Open neighbours, measured 25 Dec: #608 (issue-596, sticky header) APPROVED and MERGEABLE; #609
  (issue-591, sign-out onto main) APPROVED and CONFLICTING; #604 (issue-591) APPROVED and
  CONFLICTING; #603 open (the census re-take). #605 and #613 merged. None blocks #610; the merge
  order is the supervisor's.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/` and
  leaves `docs/screenshots/360/` untouched. The committed set moves only through the union record:
  one `--fixture-env` per fixture, `--shot` on every receipt-backed frame, with the moved bytes
  published into `docs/screenshots/360/` first (#1595's measured shape).
- Receipts live in the gitignored `testing/capture/runs/`; a receipt is never hand-written -- that
  is the invention #301/#294 refused -- and once `manifest.py record` has run, the history does not
  move: an amend or rebase orphans the receipt chain and the drift arm then refuses the very frames
  the record re-dated (#2497, measured on issue-593). Entry refinements land as follow-up commits
  on top.
- The drift arm refuses a carried frame whose page moved
  (`testing/capture/manifest.py:1236`); the census pair's repair is the farm route (#603), never a
  hand-edited rev (#1716).
- A `<p>` is a block box: the column needs no rule, and a new class the templates write must be
  drawn in the stylesheet or declared a hook
  (`internal/web/state_vocabulary_test.go`, `TestEveryClassTheTemplatesWriteIsDrawnOrADeclaredHook`).
- Decision entries: one per file under `DECISIONS/`, `## D-NNNN · ` heading, Options pipe-
  delimited, `Chose:` verbatim among them, `Checkpoint:` a bare reachable sha;
  `scripts/check-decisions.py` measures all of it and the citation debt ratchets down only. The
  allocator left this repository with the harness (D-0103): the next D-number is computed by hand
  as the first free id above the union of the working tree, HEAD and every ref. Measured 25 Dec the
  union tops out at D-0165 (on `issue-598`'s ref); D-0163 (issue-596) and D-0164 (this branch) are
  both claimed in-flight, and whoever merges second re-points their entry, which is the collision
  rule working as written.