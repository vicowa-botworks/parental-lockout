# NEXT — issue-581 unit (D-0141): the dashboard's narrow-width rework, with the ticket's button widths landed as floors

State at push: branch `issue-581`, cut from `origin/main` at `99f9175e` (the merge of
#580). One judgement call, D-0141: two of the ticket's seven directives are measured
to defeat the ticket's own title, and land as the mechanism that delivers it -- the
button widths as `min-width` floors (the literals render two-line buttons in this
repository's capture environment: 61.2 px against the 37.2 px one-line height) and
the row headers at `overflow-wrap: normal` (the literal `nowrap` refuses /profiles
at 360 px twice, deterministically). The measurements and the losers ride
`DECISIONS/D-0141.md` and the pull-request body, not this file.

## What this branch shipped

- `internal/web/static/app.css`: `main`'s `max-width: 46rem` removed -- the ticket's
  first directive, every page now takes the whole width; `table.rows tbody th` gets
  `overflow-wrap: normal` -- the ticket's literal `white-space: nowrap` was measured
  and lost: it refuses /profiles at 360 px twice, deterministically (the fixture's
  multi-word profile names set a 424 px table minimum, the viewport guard refuses
  the frame), while `normal` kills the same mid-word break the ticket names and
  keeps the page fitting; the cost whole words buy is recorded beside it (a 300-rune
  username buys a scrollbar: 3308 px document in a 500 px viewport, under either
  property); the two action buttons carry `.lock-now-btn` / `.check-backends-btn` at
  the ticket's numbers as `min-width` floors.
- `internal/web/templates/dashboard.tmpl`: the reason field gone; the three duration
  buttons replaced by one dropdown of fifteen-minute steps, 15 min to 480 min (32
  options), plus an unnamed "Let out" submit -- without it the dropdown had no way to
  be sent, the form's only button being the window one; "until the window ends"
  stays, the handler resolving it from the schedule as before.
- `internal/web/override.go`: `overrideMinutes` is now the ladder 15..480 step 15
  (`overrideMinuteSteps`); the handler reads no reason and stores none; the audit
  line names account, instant and grantor without a trailing sentence; an
  out-of-set duration is refused with the range's endpoints and step. `plock unlock`'s
  `--reason` discipline is untouched -- the reason lives on in the CLI, judged there,
  where the web form no longer asks.
- Tests: `reason_rules_test.go` inverted to the new contract (no-reason grant, a
  crafted reason ignored, window scope needs no reason);
  `dashboard_override_form_test.go` ties the rendered dropdown's options to
  `overrideMinutes` one-for-one and posts the grant the way the page posts it;
  `override_test.go`'s reason assertions inverted with the handler.
- `testing/capture/workflow.py`: the reasonless-refusal walk replaced by the dropdown
  grant (`selects={"minutes": "15 min"}`); `S_OVERRIDE_REASON` deleted with it.
- `docs/screenshots/360/`: the seven receipt-backed frames re-taken at this branch's
  head under the union rule, the two census frames carried; the capture commit carries
  the re-record.

## What is still owed

- Nothing owed by this branch. `make verify` and the screenshot manifest gate are
  green at the push head; the gate verdicts ride the pull-request body.
- The scrollbar cost D-0141 records is measured and parked, not fixed: a ceiling on
  username length would retire it, and the ticket did not ask for one. If the
  operator ever sees a scrollbar on /users or /audit, that entry is the pointer.