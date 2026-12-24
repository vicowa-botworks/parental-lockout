# NEXT — issue-595 unit: the settings tab's "Back to the dashboard" link goes — the nav's Dashboard entry is the way back

State at push: branch `issue-595`, checkpoint `aa1ccc5a`, one judgement call, D-0152. The pull
request for #595 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. The issue's line: "We don't need this link as we
can just click the dashboard tab". The premise measured true before the edit: every page renders
inside the shell that holds the Dashboard nav entry on every page, and the settings body's last
element was the link's own paragraph.

## What this branch shipped

- The removal (`internal/web/templates/settings.tmpl`): the trailing "Back to the dashboard"
  paragraph and the blank line above it go, and the page now ends on the muted note about the
  listening address. The way back stands as the shell's nav, which renders the Dashboard entry on
  every page and which `internal/web/nav_test.go` pins as five hand-written hrefs.
- The decision (D-0152): settings only, by the ticket's letter. The identical paragraph stands on
  /lock and /testlock too, and those two templates stay untouched: their committed frames are
  census-walled rather than receipt-backed (#2037), the manifest's drift arm refuses a carried
  frame whose page moved, and editing either template would force the farm re-take #603 tracks —
  a cost the issue does not ask for. The what-lost arm names the all-three and the stylesheet
  readings.
- The re-take: the effect commit moved settings.tmpl, so the settings frame ages with it and the
  re-take follows per testing/capture/README.md. Both page fixtures re-ran headless at the effect
  head (6/6 and 1/1 pages fit at 360 and 1024 px, Chrome 159); settings.png re-shot (347110 to
  343620 bytes — the page lost its last paragraph), the other six receipt-backed frames came back
  byte-stable, and the union record re-dated all seven at the effect head with the runs' receipts
  behind them (#1595's measured shape). `manifest.py check`: 9 photographs current against their
  sources, and lock.png and testlock.png stated as carried, as since #589.

## What is still owed

- The reviewer's verdict and the supervisor's merge: the PR opens against #595 with the closing
  verb in plain text beside the number, and the gate's last line is quoted in the PR body and in
  the tick's report.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is D-0130's
  testfarm path (clone template 9001 on bottestfarm, run the lock fixtures in-guest under the
  real loginctl census, retrieve byte-exact, purge=1 with residue verified), and #603 is the open
  issue tracking it. This branch moves neither template, so neither frame ages here.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/`
  (the receipt re-dated at the current HEAD) and leaves `docs/screenshots/360/` untouched. The
  committed set moves only through the driver's publish (`--out docs/screenshots/360 --overwrite`),
  and `record` matches each receipt against the bytes in the directory — measured 24 Dec on this
  branch: record refused the staged run with "the file has changed since the photograph" until the
  publish landed, then recorded 9 pages clean.
- The union record shape: one `--fixture-env` per fixture, `--shot` on every receipt-backed frame;
  receipts live in the gitignored `testing/capture/runs/`, so a re-record without the census
  pair's fixture-envs drops their receipt blocks (#1595), and the drift arm refuses a carried
  frame whose page moved (#2037). A receipt is never hand-written — that is the invention
  #301/#294 refused, and D-0152's what-lost arm keeps it.
- The decision allocator left this repository with the harness (D-0103): the next D-number is
  computed by hand as the first free id above the union of the working tree, HEAD and every ref,
  and the entry names the measurement. D-0152's entry carries it.
- The nav is five hand-written hrefs pinned by `internal/web/nav_test.go`, and the page shell
  (`internal/web/templates/page.tmpl`) is the one place it lives: removing a body link does not
  touch it, but adding or reordering a nav entry is a nav change with its own pin.