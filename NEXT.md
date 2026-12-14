# NEXT — #563 / issue-563 unit (D-0121)

State at push: branch `issue-563`, this round ships the fix that keeps
column headings whole (D-0121) over checkpoint `7b8791e7`. Gate verdicts
and the post-push review state ride the pull-request body, never this file.

## What this unit shipped

- `internal/web/static/app.css` — `table.rows thead th { overflow-wrap: normal; }`
  (#563): the mechanism (`overflow-wrap: anywhere` on `body` gives every
  cell a min-content width of one character, so the auto table layout can
  squeeze a heading's column below its heading), the measurement before
  and after, and the `white-space: nowrap` variant that lost on a measured
  number (a 660 px document in a 641 px viewport on /users) all live in
  the rule's own comment. Row headers keep their wrapping — usernames are
  bounded nowhere — and the phone pass keeps its wrapping too: below 40rem
  the thead is out of the layout.
- `internal/web/narrow_width_test.go` — `TestTheStylesheetKeepsColumnHeadingsWhole`,
  pinning the rule with its selector. The effect is measured by the #561
  walk's `phase_ui_measurements`, but that is a manual run and CI has no
  Chrome.
- `DECISIONS/D-0121.md` — the route and what lost: nowrap (measured),
  break-word (the stylesheet's own measurement of itself), per-column
  min-width, `table-layout: fixed`, a wider breakpoint, the bare `th`
  selector.

## What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a
   human merges.
2. #561 stays open: its substance is this fix (#563) and the product call
   #564 records — the audit Account column renders "nobody" for every
   admin event; the issue carries the root cause (the web audit writer
   sets no Username) and the two readings. Neither is this unit's to
   settle.
3. Carried forward from the #559 unit's hand-off page (its PR #560 merged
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

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on
  the pull request, a human merges.
- The pages' styling cannot go inline: the site CSP is `default-src
  'self'` with no style-src, and the CSP guard forbids 'unsafe-inline'. An
  external stylesheet is the only shape (D-0119).
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.
- The capture suite is manual by construction (Chrome, a fixture daemon, a
  real machine account), so a stylesheet change owes a grep pin next to
  it; `internal/web/narrow_width_test.go` is where the page-layout pins
  live. The fixture census refuses a stale trail: re-run the fixture's
  setup script before every capture session.