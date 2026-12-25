# NEXT — issue-598-merge-main unit: PR #611's conflict with main resolved as a stacked ref on the approved head, and the merged tree re-shot at the merge head

State at push: branch `issue-598-merge-main`, stacked on issue-598's human-approved head `2b34d620`
(memory #1518's rule: an approval is unrecoverable by any unit verb, so the conflict resolution does
not spend it). One judgement on the record -- D-0170, the stack and the merge resolution --
checkpoint `1760d8e9`, merge `ebad2468`, re-shoot `65818bc5`. The replacement pull request for #598
is open against main from this branch; #611 is left APPROVED/CONFLICTING untouched, with a comment
pointing here. Which ref merges is the reviewer's, and the merge itself is the supervisor's.

## What this branch shipped

- The stack and the merge (`ebad2468`, D-0170): `origin/main` (#610's merge, `4be09ba8`) merged into
  a ref stacked on `2b34d620`. Four conflicts resolved by the precedent every conflict merge on this
  branch family took: `settings.tmpl` auto-merged into the union of both columns -- main's enforcement
  pair at `internal/web/templates/settings.tmpl:48-57` meeting the password fields' column at
  `:116-140` -- D-0149's citation re-aimed at the merged template's measured line `:124`
  "New password</label>", and `NEXT.md`, `docs/screenshots/360/manifest.json` and
  `docs/screenshots/360/settings.png` taking main's side on the measured mechanical reason: the
  on-disk bytes after the merge are main's for all nine frames, and `record` refuses a frame whose
  bytes moved and that the run does not name. settings.png stood provisional until the re-shoot named
  the merged page's pixels.
- The re-shoot at the merge head (`65818bc5`): both page fixtures re-ran headless at `ebad2468`
  (6/6 and 1/1 pages fit at 360 and 1024 px); settings.png re-shot -- the IDAT-decoded diff against
  the merge's frame measures rows 0..1436 byte-identical, the enforcement pair's column included,
  and the frame grows 3938 to 3986 rows (+48, the paragraph splits' own height: settings.tmpl is the
  only page source that differs from main's tree) -- the other six page frames came back
  sha256-stable, measured per frame; the union record re-dated all seven at `ebad2468` with both
  runs' receipts behind them (#1595's measured shape). `manifest.py check` answers rc 0: nine
  photographs current, the census pair carried.
- The replacement PR and the comment on #611: the PR body names the trade-off (#611 stays
  APPROVED/CONFLICTING forever -- a conflicting branch admits no other move: no rebase, no
  force-push, `AGENTS.md:20`), and #611 gets a comment pointing here, the etiquette PR #609
  (stacked on #604's approved head) settled.

## What is still owed

- The reviewer's choice of ref: #611 (APPROVED at `2b34d620`, CONFLICTING against every future main)
  against this branch's replacement PR. Both deliver #598; the reviewer decides which ref merges, and
  no verb of this unit re-requests, restores or spends either approval.
- The replacement PR's own review: opened at this push, graded by nobody yet.
- Carried, named here so the next tick does not re-derive it: the census wall. `lock.png` and
  `testlock.png` are carried, not photographed, and any commit that moves a screenshot source ages
  them again; the only re-take route is D-0130's testfarm path (clone template 9001 on bottestfarm,
  run the lock fixtures in-guest under the real loginctl census, retrieve byte-exact, purge=1 with
  residue verified), and #603 is the open issue tracking it -- #614 is its open pull request (measured
  25 Dec at this push: UNSTABLE, no review). At this head the manifest check answers rc 0 and neither
  frame is flagged.
- Carried: the supervisor's quarantine stashes on the main worktree
  (`/home/aibot/prj/parental-lockout`). Measured 25 Dec at this push they are twenty deep, every one
  a `supervisor quarantine` stash (`stash@{0}` issue-598/pr:611 newest, `stash@{19}` issue-530
  oldest). None is a tick's to clean up or to adopt.
- Open neighbours, measured 25 Dec at this push: #615 (issue-601) APPROVED/DIRTY; #614 (issue-603)
  UNSTABLE; #612 (issue-599) APPROVED/DIRTY; #609 (issue-591-merge-main) APPROVED/DIRTY; #608
  (issue-596) CHANGES_REQUESTED/BLOCKED -- the re-review landed since issue-597's page measured it
  APPROVED/MERGEABLE; #604 (issue-591) APPROVED/DIRTY. #605 and #613 merged (both in this branch's
  history via main). None blocks this branch's replacement PR; the merge order is the supervisor's.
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
  as the first free id above the union of the working tree, HEAD and every ref. Measured 25 Dec at
  this push the union tops out at D-0170 (this branch's entry); D-0169 is claimed in-flight on
  `issue-596`'s ref, and whoever merges second re-points their entry, which is the collision rule
  working as written.
- Before pushing to a ref that an open pull request already has as its head, read that pull request
  at the instant you choose, not when a hand-off page was written: a hand-off's "safe to add to this
  ref" is a hint to check, never a permission, and the spend a stale sentence causes is not
  recoverable by any unit verb (#1518; the window is measured, not hypothetical -- #30 records a ref
  that turned APPROVED 38 s after the tick that wrote "no standing approval" ended).