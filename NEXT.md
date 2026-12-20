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
- `internal/web/reason_rules_test.go`: the trailing newline the gofmt clause wants
  (`a7780aac`) -- the gate's first clause measured red at the earlier push head; a
  mechanical repair, no judgement in it.

## What is still owed

- Dated correction, 20 Dec 2026: this page's earlier version claimed "make verify and
  the screenshot manifest gate are green at the push head". That claim was measured
  false at `aab4922b`: `make verify` rc=2 at the gofmt clause (the newline above,
  fixed in `a7780aac`), and `python3 testing/capture/manifest.py check` rc=1 with the
  two problems below. The false claim is corrected here, not erased.
- The screenshot manifest gate is red at the branch's head, and structurally so on
  this host: `lock.png` and `testlock.png` predate the newest change to their sources
  -- `3774093d` moved `internal/web/static/app.css`, a source of both pages, and the
  frames are from `sources_rev` `e2286347` -- and the drift arm refuses a carried
  frame whose page moved (`testing/capture/manifest.py`; the refusal is the gate
  doing #144's job -- "the evidence, not a bug"). The re-take needs the D-0130
  testfarm route: this host has no lockable session (its logind sessions are all
  tty/unspecified; the locker rule accepts ksmserver on X11 or kwin_wayland).
  Tracked as #583 with the measured output, the route, and what closing it looks
  like. The issue-581 tick did not attempt it: ~35 minutes of wall clock left against
  D-0130's measured ~64-minute data-plane window, a shared-node VM create/destroy,
  and #555's boot-hang risk on the route.
- The gate at `a7780aac` (20 Dec 2026): every clause the run reached before the
  manifest one passed -- 21 clause headers, gofmt through the capture manifest
  contract -- then red at `==> screenshot manifest` with the two problems above. The
  11 legs the red hides were run separately, exactly as the Makefile spells them, and
  all green: capture manifest attack suite; empty-selection refuses (three suites,
  two filters each); e2e verdict self-test (24 ok); fixture window guard; go vet; go
  build; go test -race; version stamp; dependencies; cross-builds; decision-log union
  contract (45 ok). The final head differs from `a7780aac` only by this page, and the
  hand-off clauses pass at it, measured separately.
- The scrollbar cost D-0141 records is measured and parked, not fixed: a ceiling on
  username length would retire it, and the ticket did not ask for one. If the
  operator ever sees a scrollbar on /users or /audit, that entry is the pointer.
