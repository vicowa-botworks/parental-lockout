# NEXT — issue-591-gate-repair unit: the #604 decision-log gate is repaired docs-only on a stacked branch; the nine-frame re-take stays owed

State at push: branch `issue-591-gate-repair`, stacked on `3768f8eb` -- the in-place merge of
`origin/main` (`d877473b`) into `issue-591` that resolves PR #604's CONFLICTING/DIRTY state.
This wave is a docs-only repair of the decision-log gate: the dispatch's failing check is not
only the disclosed census wall, and `make verify` at `3768f8eb` died at `==> decision log`
before the manifest ever ran. One judgement call, D-0179, checkpoint `797d5e9c`. The dispatch's
head is human-APPROVED, so per #1518 the repair does not push to `issue-591` -- it stacks on
that head and opens its own pull request. Merging and review belong to the supervisor and the
reviewer, not to a tick. #591 asked for the logout button to move to the right top; D-0148
chose the masthead's name row — the form leaves `<nav>` for a new `.masthead__top` flex row,
right of the product's name, and the nav keeps its five entries.

## What this branch shipped

- The move itself (`f0c56779`): the logout form moves whole into `.masthead__top` beside the
  name (`internal/web/templates/page.tmpl`, `internal/web/static/app.css`); the nav's five
  entries stay; `internal/web/state_vocabulary_test.go` follows the shell's new shape.
- The re-take (`d03ffde7`): the move ages all nine recorded frames — the stylesheet and
  `page.tmpl` moved, so every frame's recorded page moved. The seven receipt-backed frames were
  re-shot on this host's Chrome 159.0.8154.58: the pages fixture green 6/6 at both viewports,
  then the pages-noprof fixture, then one union record over both `--fixture-env`s and all seven
  `--shot` frames, so both fixtures' receipts date every frame (#1595's measured shape — the
  second auto-record alone would have dropped the first fixture's receipt blocks).
- The census pair stays carried (`lock.png`, `testlock.png`): both pages need a real lockable
  session and the host's logind census is all tty/unspecified while the locker rule accepts
  ksmserver on X11 or kwin_wayland (`internal/platform/locker.go`). Filed as #603 with the
  D-0130 farm route and the #586 precedent.
- The transcription follow-through (`48b3a1b3`): the re-transcribed `_NAV_ROWS`/`NAV_HEADER`
  left three hard-coded transcription-side fragments in the refusal-contract rules; the needles
  now quote the tree they were re-measured on, 91/91 hold.
- The in-place merge against main (`3768f8eb`, D-0175): `origin/main` (`d877473b`) merges into
  `issue-591`. Eight paths conflicted — `NEXT.md`, `docs/screenshots/360/manifest.json` and the
  six page PNGs (`dashboard`, `profiles-refused`, `profiles`, `settings`, `users-no-profiles`,
  `users`); `internal/web/static/app.css` auto-merged with both intents (the masthead's
  `.masthead__top` row and main's column work coexist). The capture lane takes issue-591's side
  for the conflicted manifest and the six PNGs, so the merged tree carries this branch's
  masthead-era bytes; `audit.png`, `lock.png` and `testlock.png` were one-sided and the merge
  resolved them. The census pair's on-disk bytes are main's farm re-take.
- The gate repair (this head, D-0179): the merge left the decision-log clause red with an
  undisclosed, merge-introduced defect -- D-0175's Options block was malformed (one option blob,
  so the checker saw a single option, and its Chose matched none of the recorded options) and six
  anchored `app.css` citations drifted when the merge moved the stylesheet. The repair reshapes
  D-0175 into the pipe-separated form `check-decisions.py` parses -- substance unchanged, the
  Chose now quotes recorded option (a) verbatim -- and re-aims the six citations to their measured
  lines (`app.css` 496, 497, 492, 626, 627). `check-decisions.py` is green at this head: 146
  entries, 308 citations, 191 owing an anchor (the ratchet, unchanged), 0 refused outright.

## What is still owed

- The capture-lane re-take. The merge moves `app.css` and the shared shell, so at this head all
  nine recorded frames are stale: the seven receipt-backed ones photograph the page before the
  merge's stylesheet move, and the census pair's photograph predates the merge too. This head
  ships with `make verify` red only at `==> screenshot manifest` -- the decision-log clause is
  repaired (D-0179) -- and the manifest red is the disclosed census wall (#603) plus the drift
  the merge introduces; the re-take is the follow-up that clears it. It is not this tick's to
  run: the census pair needs the farm route's ~64-minute data-plane window (#2037/#586/#2412),
  which does not fit a tick's 2700 s ceiling, and the web frames need the same re-take pass to
  stay honest together.
- #603: the census pair's farm re-take. Until it lands, `make verify` is red on this branch at
  `==> screenshot manifest`, and the same will red on `main` once the masthead move is in. The
  re-take route, the budget and the precedent are in #603's body.
- The PR's CI rollup on the pushed head is the pending measurement; the rollup's verdict is the
  run's, not this page's claim.

## Constraints a stranger would break

- The census pair's receipts are gone on purpose: #589's union re-record dropped them per #1595
  (receipts live in gitignored `testing/capture/runs/`, so a re-record without their fixture-envs
  cannot carry them forward). Do not "repair" the pair by hand-editing a row or synthesizing a
  receipt — that is the invention #301/#294 refused, and only new PNG bytes from a real run clear
  the drift arm.
- `testing/capture/manifest.py record` must run before the drift arm is satisfied, and once it
  has run no history rewrite may orphan the receipt chain (#2497): refine entries in follow-up
  commits only.
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per
  fixture photographed into the same `--dir`, `--shot` on every receipt-backed frame. A single
  fixture's auto-record over a committed set drops the other fixture's receipts.
- The farm re-take's budget is real: the ~64-minute data-plane window measured on #2037/#586 does
  not fit a tick's 2700 s ceiling. A tick that attempts it mid-budget leaves the farm in an
  unknown state; #603's re-take belongs to a unit with the window, purge=1 and residue
  verification included.
- The decision-log entry shape is load-bearing: `check-decisions.py` splits an entry's `Options:`
  field on `|` and requires the `Chose:` field to quote one recorded option verbatim. A decision
  written as one prose blob with a paraphrased Chose fails the gate ("lists one option"), which is
  the defect D-0179 repairs in D-0175. Write options pipe-separated from the start.