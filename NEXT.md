# NEXT — issue-578 unit (D-0140): the release-doc guard asks git to render describe at the page's own abbreviation length

State at push: branch `issue-578`, cut from `origin/main` at `f6d0f97b` (the merge of
#579). One judgement call, D-0140: the guard in
`TestReleaseDocAttributesItsVersionInstanceToACommit` derives the abbreviation length
from the sha the page's own describe-shaped string carries and asks `git describe` to
render at that length, instead of inheriting core.abbrev's auto length from whichever
object database happens to run the gate. The gate verdict and the red/green evidence
ride the pull-request body, not this file.

## What this branch shipped

- `cmd/plock/docs_pinned_test.go`: the guard reads the abbreviation length off the
  page's own string and passes `--abbrev=<that length>` to `git describe`, so the
  comparison means the same thing on every object database. Measured 19 Dec 2026 on
  git 2.53.0: unpinned describe answers `v0.1.0-10-geecf24a0` (eight characters) on
  this host's grown odb (21599 packed, 3 packs) and `v0.1.0-10-geecf24a` (seven) on a
  fresh clone (12902 packed, 1 pack), while `docs/releases.md:53` claims the
  seven-character string -- the red on full local checkouts and the green on CI's
  fresh checkouts, both from one unpinned call. Verified three ways: green on the
  grown odb that was red, green on a fresh-clone fixture at origin/main carrying the
  fixed test, and the ambiguity answer measured in D-0140 (describe extends to the
  shortest unique length and exits 0, so an ambiguous prefix goes red honestly, with
  the re-runnable command in the message).
- `DECISIONS/D-0140.md`: the choice, the three losers, the tie-break, and the owed
  ambiguity answer with its measurement.
- The branch does not touch `docs/releases.md` or `scripts/package-lib.sh`: the
  page's seven-character claim is correct for the length the guard now asks about,
  and rewriting the page to the eight-character string was measured to re-arm the
  same defect against CI's fresh checkouts.

## What is still owed

- The gate is red on `origin/main` until this branch merges: the fix lives only here.
  Every branch cut from main before the merge inherits the one red line
  (`TestReleaseDocAttributesItsVersionInstanceToACommit` on the grown odb); treat any
  other `cmd/plock` failure as real.
- #555 (OPEN, `question` label, re-measured 19 Dec 2026): a fresh clone's intermittent
  boot hang needs someone with PVE web credentials to look at the hung boot console
  and record why early boot stalls. An access blocker, not a repo task.
- The login button's contrast, measured 1.75:1 (white on #a7c7e7, below WCAG AA) in
  PR #560's body: the pairing is still in `internal/web/static/login.css` (the
  #a7c7e7 background / #ffffff color pair, lines 66-67 as of 2026-12-19), and #559
  closed 2026-12-13 under its own spec -- the ticket asked for a pastel blue
  background and white login text, so the implementation delivered what it was told.
  No open ticket owns the finding; whether WCAG AA overrides the ticket's words is a
  human design call, and the one-line change is the darker blue in that file.
- Carried from the issue-577 hand-off, still true at 19 Dec 2026: the live machine
  from #577 runs the old unit until the operator reinstalls and restarts (the fix is
  on main since #579 merged at `f6d0f97b`); `plock doctor`'s `config.writable` check
  still cannot see inside the unit's mount namespace, so the repo test is the durable
  pin; and the e2e suite still runs the bare binary on the host with no systemd
  route. None of the three has a ticket of its own.

## Constraints a stranger would break

- The guard takes its abbreviation length from the page's string, on purpose (D-0140):
  do not re-pin `--abbrev=7` in the test, and do not hardcode any length -- the page
  is the source of the claim, and a pin in the guard goes stale on the first instance
  that moves to a different-length abbreviation.
- `docs/releases.md` and `scripts/package-lib.sh` carry two prose copies of the same
  measured fact, and `TestPackagingCommentAttributesItsInstanceToACommit` fails when
  they drift apart: change the page's instance and the helper's comment in the same
  commit, or neither.
- If the page's named commit's prefix ever becomes ambiguous at the page's length,
  the guard goes red with describe's extended answer -- that red is honest (D-0140):
  the repair is to re-attribute the instance to a commit whose prefix is unique at the
  page's length, never to widen the page's string by hand.