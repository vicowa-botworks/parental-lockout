# NEXT — issue-600 unit: the accounts page's "Why not" column goes -- the markup drops it, and the two /users frames re-shoot without it

State at push: branch `issue-600`, checkpoint `7af9dd5a`, one judgement call, D-0159. The PR this
push opens against `main` carries the delivery; merging and review belong to the supervisor and
the reviewer, not to a tick. The issue's line: "The \"Why not\" column can be removed from this
table" -- over a screenshot of the accounts table. The premise measured true before the edit: the
accounts table's fourth column is headed "Why not" and renders, per row, why the account is not
managed (`internal/web/templates/users.tmpl`).

## What this branch shipped

- The removal (`5ddbfab0`, D-0159): the column's `<th>` and its per-row `<td>` go from users.tmpl,
  and the empty-list row's colspan narrows from five to four. The Go side is untouched and must
  stay so: `Stale` still drives the row's `stale` class and the Assign column's "Stop managing"
  form (`internal/users/managed.go`).
- The decision (D-0159): drop the markup, against a stylesheet rule that would hide the column and
  an emptied column. The issue says removed, and a hidden column is still a column in the DOM and
  the accessibility tree; the census-wall cost was measured against
  `docs/screenshots/360/manifest.json` -- users.tmpl is named in the `sources` of exactly two
  frames while app.css is named in all nine, so the stylesheet reading would age the carried census
  pair too, behind a farm re-take the issue does not ask for.
- The re-take (`10e3e077`): the removal moved users.tmpl, so the drift arm owed the two /users
  frames a receipt from a commit at or after `5ddbfab0`, and only a real re-run can give it. Both
  page fixtures re-ran headless at the effect head (6/6 and 1/1 pages fit at 360 and 1024 px,
  Chrome 159.0.8154.58 measured on this host), and the union record re-dated all seven
  receipt-backed frames at `5ddbfab0` with both runs' receipts (#1595's measured shape).
- The pixel truth, measured by decoding the IDAT rows of the old and new frames, not by eye:
  users.png is 360x1317 to 360x1135 -- 182 px shorter, the table reflowing without the column --
  and its rows 0..480 are identical at the same y, everything above the table unchanged; below row
  481 the reflow is not a uniform shift (under the 182 px shift 428 of the 654 rows below differ,
  each row losing its own height). users-no-profiles.png keeps its 360x900 geometry and differs in
  exactly 20456 pixels, all inside the band x 23..335, y 481..639 -- the table's own band; every
  pixel outside it is identical after decode. The other five receipt-backed frames came back
  byte-stable, sha256 unchanged across the run. The re-shoot reproduces: the killed previous
  pass's run and this one returned sha256-identical bytes for both frames.
- lock.png and testlock.png stay carried: the removal moves no source they render from, and their
  bytes did not move.

## What is still owed

- The PR's CI rollup on the new head is the pending measurement; the rollup's verdict is the run's,
  not this page's claim. The review verdict and the merge belong to the reviewer and the
  supervisor; the merge is what fires the PR body's closing verb against #600.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is D-0130's
  testfarm path (clone template 9001 on bottestfarm, run the lock fixtures in-guest under the real
  loginctl census, retrieve byte-exact, purge=1 with residue verified), and #603 is the open issue
  tracking it. This branch's removal moves no source the census pair renders from, so nothing here
  ages them.
- Carried from earlier pages, re-measured 24 Dec: the supervisor's quarantine stashes. `stash@{0}`
  is this unit's -- the killed previous pass's own re-take attempt (three files: the manifest and
  both /users frames), quarantined at 12:48:46Z; its bytes are sha256-identical to the committed
  re-take, so nothing in it is owed that the commit does not carry, and it is not this unit's to
  clean up. `stash@{2}` is the #602 quarantine (`address_review:602`, moved down from `stash@{0}`
  by two newer stashes since that page was written); a person reads it with
  `git stash show -p stash@{2}` and decides.
- Pre-existing drift, measured and named rather than carried silently: the prose comments in
  `internal/web/state_vocabulary_test.go` cite `users.tmpl:43` for the stale/unmanaged row pair.
  That row was line 38 on main before this branch and is line 37 after the drop; the citation was
  accurate when written (2088043c) and drifted before issue-600. No gate reads the comment's
  coordinate -- the test's own strings are inline literals -- but a future unit that touches
  users.tmpl should re-aim them in the same commit, per the log's pointer rule.

## Constraints a stranger would break

- After `manifest.py record` has run at a head, no history rewrite (amend or rebase) -- it orphans
  the receipt chain (#2497); refine in a separate commit on top. The receipt's head (`5ddbfab0`)
  must stay reachable in the final history.
- The union record shape: one `--fixture-env` per fixture, `--shot` on every receipt-backed frame;
  receipts live in the gitignored `testing/capture/runs/`, so a re-record without the census pair's
  fixture-envs drops their receipt blocks (#1595), and the drift arm refuses a carried frame whose
  page moved (#2037). A receipt is never hand-written -- that is the invention #301/#294 refused.
- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/`
  (the receipts re-dated at the current HEAD) and leaves `docs/screenshots/360/` untouched. The
  committed set moves only through the driver's publish
  (`--out docs/screenshots/360 --overwrite`).
- The `plock` binary at the tree root is gitignored, and the fixtures require it built from current
  sources (templates are go:embed): `go build -o plock ./cmd/plock` before every re-take -- a
  stale binary serves the page it was built from, and the browser photographs what the daemon said.
- Anchored citations in the decision log re-aim when a file moves (AGENTS.md); the gate refuses the
  shifted head until the re-aim lands. D-0151's users.tmpl citation was re-aimed from :44 to :43
  in the effect commit itself, the quote intact.
- A template comment between two inline elements must not carry a trailing dash that points at the
  second element: the action deletes the whitespace on the side its dashes point at (#592's
  lesson, pinned by the two byte guards in `internal/web/pages_test.go`).
- The decision allocator left this repository with the harness (D-0103): the next D-number is
  computed by hand as the first free id above the union of the working tree, HEAD and every ref,
  and the entry names the measurement. D-0159's entry carries it.