# NEXT — issue-598 unit: the password change fields stand in a column at every width, and the confirm label reads "Confirm new password"

State at push: branch `issue-598`, checkpoint `573e3676`, one judgement call, D-0157. The PR this
push opens against `main` carries the delivery; merging and review belong to the supervisor and
the reviewer, not to a tick. The issue's lines: "Keep the password fileds aligned like this for
all screen widths" (with the column screenshot) and "Also change the \"Type the new password
again\" label to \"Confirm new password\"". The premise measured true before the edit: the width
model caps a typed field at 22ch (`internal/web/static/app.css:473`), so on any page wider than
label plus box the label and its box shared one line.

## What this branch shipped

- The column and the rename (`internal/web/templates/settings.tmpl`): each of the three fields
  now stands as a label paragraph above its own box paragraph, so the label sits over the box at
  every screen width, and the confirm label reads "Confirm new password". The column is the
  paragraphs' own block boxes: no rule, no new class, no media query -- the shape #597's
  enforcement pair took under the same tie-break (D-0154, PR #610).
- The decision (D-0157): the template reading touched settings.tmpl alone; the two stylesheet
  readings (a rule keyed on the form, a class plus a rule) touch app.css, which is in every
  page's source set and would age all nine committed frames -- including the census-walled
  lock.png and testlock.png, which cannot be re-shot on this host (#2037) and would hold the
  manifest red until the farm re-take #603 lands. A cost the ticket does not ask for. The
  what-lost arm names both stylesheet readings.
- The re-take at the effect head (`1dbc2a86`): settings.tmpl moved, so the settings frame ages
  with it and the re-take follows per testing/capture/README.md. Both page fixtures re-ran
  headless at the effect head (6/6 and 1/1 pages fit at 360 and 1024 px, Chrome 159);
  settings.png re-shot -- the column and the new label in it -- the other six receipt-backed
  frames came back byte-stable, and the union record re-dated all seven at the effect head with
  both runs' receipts behind them (#1595's measured shape).
- The citation re-aim (`DECISIONS/D-0149.md`): the effect shifts settings.tmpl's lines, so
  D-0149's `internal/web/templates/settings.tmpl:104` citation is re-aimed at `:117` in the same
  commit, quote intact, per the log's pointer rule.
- The gate: `make verify` at `e2a19737` -- `verify: OK`, the run's terminal echo, printed only
  after every leg passes, the screenshot manifest among them (9 photographs current against
  their sources, the census pair stated as carried, as since #589). The final head differs from
  it only by this page's `docs(next)` commit; the hand-off clauses pass at the final head,
  measured separately (`scripts/check-next-md.sh`).

## What is still owed

- The PR's CI rollup on the new head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim. The review verdict and the merge belong to the reviewer and the
  supervisor; the merge is what fires the PR body's closing verb against #598.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is D-0130's
  testfarm path, and #603 is the open issue tracking it. This branch moves no source the census
  pair renders from, so neither ages here -- but the re-take still has to land at a head carrying
  every such move from the open neighbours (#604, #608, #609, #610), or the pair ages again on the
  second merge.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- The width model is `max-width: 22ch` on every typed field and the #202 census groups a page's
  typed controls by their computed max-width and refuses two distinct values: a `width` override
  beside it renders (the `.time-input` shape #593 took) but a max-width override makes the capture
  driver refuse the page outright. This branch adds no width rule at all -- the column is block
  boxes.
- The union record shape: one `--fixture-env` per fixture, `--shot` on every receipt-backed
  frame; receipts live in the gitignored `testing/capture/runs/`, so a re-record without both
  fixtures' envs drops one side's receipt blocks (#1595), and the drift arm refuses a carried
  frame whose page moved (#2037). A receipt is never hand-written -- that is the invention
  #301/#294 refused.
- A template comment between two inline elements must not carry a trailing dash that points at
  the second element: the action deletes the whitespace on the side its dashes point at, and the
  separator between a label and its box is exactly that whitespace (#592's lesson, pinned by the
  byte guards in `internal/web/pages_test.go`). This branch's form no longer has a label and its
  box in one paragraph, so the trim cannot bring them onto one line here -- but the guards still
  pin every other pair on every page.
- The decision id is allocated by the harness allocator (`next-decision-id.sh` in
  delivery-factory, emitted this unit as D-0157 over a fresh REFRESH union); a sibling that pushes
  between allocation and entry renews the union, so re-read the allocator's verdict before
  committing the entry, never the id from an earlier tick's page.