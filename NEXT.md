# NEXT — issue-597 unit: the settings page's on and off options stand in a column, one option per paragraph

State at push: branch `issue-597`, checkpoint `13257e8f`, one judgement call, D-0154. The pull
request for #597 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. The issue's line: "Put the on and off options on
the settings page in a column for all screen widths". The premise measured true before the edit:
the enforcement pair stood as two radio labels inside ONE paragraph — a row at every screen width
— while every other control row on the page is a `<p>` holding one control.

## What this branch shipped

- The move (`internal/web/templates/settings.tmpl`, `363d1314`): each option of the enforcement
  pair now stands in its own `<p>`, so the column is the paragraphs' own block boxes — no rule,
  no new class, no media query, and the pair stacks at every screen width. Each label keeps the
  atomic inline-flex box the shared `label:has()` rule draws, so the #202 census measures the
  pair as before: the re-shoot run holds `/settings` at `groups=5`, `states=1 drawn=1` at both
  viewports, and the pages fixture passed 6/6 at 360 and 1024 px.
- The decision (D-0154): the one-`<p>`-per-option reading, chosen on tie-break 4 (fewest files and
  packages): settings.tmpl alone, where the class reading (a new class plus a `flex-direction:
  column` rule) and the stylesheet-only reading (keyed on a hook the paragraph does not carry)
  would touch app.css — in every page's source set, so all nine committed frames age with it,
  including the census pair that cannot be re-shot on this host (#2037). The unscoped
  `p:has(label)` form would also stand the TLS trio up, the page's only other radio group, which
  the ticket does not name. The what-lost arm names both refusals and the row shape itself.
- The citation re-aim: D-0149's `internal/web/templates/settings.tmpl:104` pointer moved to `:111`
  in the effect commit, quote intact, per the log's pointer rule.
- The re-take (`cfeb0f8c`): settings.tmpl moved, so settings.png ages with it. Both page fixtures
  re-ran headless at `363d1314` (6/6 and 1/1 pages fit at 360 and 1024 px, Chrome 159.0.8154.58);
  settings.png re-shot (343620 to 344488 bytes), the other six receipt-backed frames byte-stable,
  and the union record re-dated all seven at `363d1314` with both runs' receipts (#1595's measured
  shape). lock.png and testlock.png stay carried on the census wall: neither template moved, so
  neither frame ages, and the manifest check states both as carried.
- The gate: `make verify` at `cfeb0f8c` -- `verify: OK`, the run's terminal echo, printed only
  after every leg passes. The final head differs from it only by this page's `docs(next)` commit;
  the hand-off clauses pass at the final head, measured separately (`scripts/check-next-md.sh`).

## What is still owed

- The PR's CI rollup on the new head is the pending measurement; the rollup's verdict is the run's,
  not this page's claim. The review verdict and the merge belong to the reviewer and the
  supervisor; the merge is what fires the PR body's closing verb against #597.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is D-0130's
  testfarm path (clone template 9001 on bottestfarm, run the lock fixtures in-guest under the
  real loginctl census, retrieve byte-exact, purge=1 with residue verified), and #603 is the open
  issue tracking it. Neither the move nor the re-take here moves a source the census pair renders
  from, so neither ages them.
- Carried from the issue-595 page, corrected and extended here by measurement: the supervisor's
  quarantine stashes. `stash@{0}` ("On issue-597: supervisor quarantine unclaimed:597
  2026-12-24T10:31:49Z") holds the PREVIOUS tick's uncommitted re-shoot of this same unit,
  quarantined when that tick died. Measured 24 Dec: its settings.png is byte-identical to the
  committed one (sha256 dc1c074c...), and its manifest differs from the committed one only in the
  runs' timestamps and in the census pair's `carried_from` (363d1314 there, 69362b81 here -- the
  head of the manifest each record read as prior). It is superseded by `cfeb0f8c`, which is gated;
  it is not this unit's to clean up or to adopt -- a person reads it with `git stash show -p
  stash@{0}` and decides. `stash@{1}` ("On issue-592: supervisor quarantine address_review:602")
  and `stash@{2}` ("On issue-593: supervisor quarantine unclaimed:593") sit under it and are
  likewise not a tick's to touch.
- Open neighbours, measured 24 Dec against the fetched refs: #604/#609 move the shell and the
  sign-out control (page.tmpl, app.css, state_vocabulary_test.go, cdp.py, pages.py), #605 the
  profiles time boxes (app.css, profiles.tmpl), #608 the sticky header (app.css,
  state_vocabulary_test.go). None of them touches settings.tmpl; the merge order is the
  supervisor's.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- A re-run of a page fixture without `--out` stages only: it refreshes `testing/capture/runs/`
  (the receipt re-dated at the current HEAD) and leaves `docs/screenshots/360/` untouched. The
  committed set moves only through the union record: one `--fixture-env` per fixture, `--shot` on
  every receipt-backed frame, with the moved bytes published into `docs/screenshots/360/` first
  (#1595's measured shape, re-measured on this branch: only settings.png's bytes moved, the other
  six came back byte-stable -- and a second tick's independent run of the same fixtures produced
  byte-identical settings.png, so the page renders deterministically at the same head).
- Receipts live in the gitignored `testing/capture/runs/`; a re-record without the fixture-envs
  drops receipt blocks, and a receipt is never hand-written -- that is the invention #301/#294
  refused. The drift arm refuses a carried frame whose page moved (#2037).
- A `<p>` is a block box: the column needs no rule, and a new class the templates write must be
  drawn in the stylesheet or declared a hook (`internal/web/state_vocabulary_test.go`,
  `TestEveryClassTheTemplatesWriteIsDrawnOrADeclaredHook`) -- the class reading's toll, recorded
  in D-0154's why.
- The decision allocator left this repository with the harness (D-0103): the next D-number is
  computed by hand as the first free id above the union of the working tree, HEAD and every ref,
  and the entry names the measurement. D-0154's entry carries it; D-0155 and D-0156 sit on
  `issue-593`'s refs, disjoint from this branch's D-0154.
