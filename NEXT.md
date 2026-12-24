# NEXT — issue-595 unit: the settings tab's "Back to the dashboard" link goes — the nav's Dashboard entry is the way back, and the merge of #606 lands under it

State at push: branch `issue-595`, checkpoint `aa1ccc5a`, one judgement call, D-0152. PR #607 is
open against `main` at head `a738801b` (opened 24 Dec 2026); this push advances it through the
merge of origin/main (#606) and the post-merge re-shoot. Merging and review belong to the
supervisor and the reviewer, not to a tick. The issue's line: "We don't need this link as we can
just click the dashboard tab". The premise measured true before the edit: every page renders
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
- The re-take at the effect head (`2637d229`): the removal moved settings.tmpl, so the settings
  frame ages with it and the re-take follows per testing/capture/README.md. Both page fixtures
  re-ran headless at the effect head (6/6 and 1/1 pages fit at 360 and 1024 px, Chrome 159);
  settings.png re-shot (347110 to 343620 bytes — the page lost its last paragraph), the other six
  receipt-backed frames came back byte-stable, and the union record re-dated all seven at the
  effect head with the runs' receipts behind them (#1595's measured shape).
- The merge (`69362b81`): origin/main advanced with PR #606 (issue-594) while this branch worked —
  the six info-text strings over the dashboard/profiles/users templates and pages.go, five
  re-shot frames, a re-dated manifest, and their hand-off. The two conflicts (NEXT.md,
  manifest.json) resolve to this branch's side, per the #602-merge precedent `bebeb179`, and the
  manifest is re-recorded after the merge in the next commit. settings.tmpl moved on this side
  alone, so the settings frame stays this branch's re-shoot; the census pair's sources move on
  neither side.
- The post-merge re-shoot (`22a85c48`): the merge moved the five frames' sources, so the drift arm
  owed every frame a receipt from a commit at or after the merge, and only a real re-run can give
  it. Both fixtures re-ran at the merge head (6/6 and 1/1 pages fit at 360 and 1024 px); every
  receipt sha matched the committed bytes exactly — the five merged frames byte-stable against
  #606's versions, settings byte-stable against this branch's re-shoot — and not one PNG byte
  moved. The union record re-dated all seven at the merge head. `manifest.py check`: 9
  photographs current against their sources, the census pair stated as carried, as since #589.
- The gate: `make verify` at `22a85c48` -- `verify: OK`, the run's terminal echo, printed only
  after every leg passes. The final head differs from it only by this page's `docs(next)` commit;
  the hand-off clauses pass at the final head, measured separately (`scripts/check-next-md.sh`).

## What is still owed

- The PR's CI rollup on the new head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim. The review verdict and the merge belong to the reviewer and the
  supervisor; the merge is what fires the PR body's closing verb against #595.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is D-0130's
  testfarm path (clone template 9001 on bottestfarm, run the lock fixtures in-guest under the
  real loginctl census, retrieve byte-exact, purge=1 with residue verified), and #603 is the open
  issue tracking it. Neither the removal nor the merge moves a source the census pair renders
  from, so neither ages them here.
- Carried from the issue-594 page, named here so the merge does not drop it: the supervisor's
  quarantine stash `stash@{0}` ("On issue-592: supervisor quarantine address_review:602 ...")
  holds a previous unshipped attempt at the #602 review answer. It is not this unit's to clean up
  or to adopt; a person reads it with `git stash show -p stash@{0}` and decides.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/`
  (the receipt re-dated at the current HEAD) and leaves `docs/screenshots/360/` untouched. The
  committed set moves only through the driver's publish (`--out docs/screenshots/360 --overwrite`),
  and a single-fixture publish refuses another fixture's frame once the merged bytes and the
  manifest disagree about it — measured 24 Dec on this branch's merge: the pages publish refused
  `users-no-profiles.png` (#207's shape) with docs/ untouched, and the honest repair was the
  staged re-run of both fixtures plus the union record, which matched every receipt to the disk
  bytes.
- The union record shape: one `--fixture-env` per fixture, `--shot` on every receipt-backed frame;
  receipts live in the gitignored `testing/capture/runs/`, so a re-record without the census
  pair's fixture-envs drops their receipt blocks (#1595), and the drift arm refuses a carried
  frame whose page moved (#2037). A receipt is never hand-written — that is the invention
  #301/#294 refused, and D-0152's what-lost arm keeps it.
- Anchored citations in the decision log re-aim when a merge shifts their files (AGENTS.md); the
  gate refuses the shifted head until the re-aim lands — measured on #606's own merge, where the
  red run named exactly the two citations `52e98f2d` repairs. This branch's merge shifted none of
  D-0152's cited files, and the gate ran green at the merge head.
- A template comment between two inline elements must not carry a trailing dash that points at
  the second element: the action deletes the whitespace on the side its dashes point at, and the
  separator between a label and its box is exactly that whitespace (#592's lesson, pinned by the
  two byte guards in `internal/web/pages_test.go`). The template still reads fine when it
  happens; the guards are what catch it.
- The decision allocator left this repository with the harness (D-0103): the next D-number is
  computed by hand as the first free id above the union of the working tree, HEAD and every ref,
  and the entry names the measurement. D-0152's entry carries it.
- The nav is five hand-written hrefs pinned by `internal/web/nav_test.go`, and the page shell
  (`internal/web/templates/page.tmpl`) is the one place it lives: removing a body link does not
  touch it, but adding or reordering a nav entry is a nav change with its own pin.