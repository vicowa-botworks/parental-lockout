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
  lines (`app.css` 496, 497, 492, 626, 627). `check-decisions.py` is green at this head: 147
  entries, 308 citations, 191 owing an anchor (the ratchet, unchanged), 0 refused outright.
  (Corrected 25 Dec, this dispatch's second tick: this line first read 146 -- the count written
  before D-0179's entry file landed; the measured value at this same head is 147.)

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

## The push and the stacked pull request -- this dispatch's second tick, 25 Dec 2026

The dispatch's first session measured the red, wrote D-0179 and committed the repair, and stopped
before the push: the branch `issue-591-gate-repair` existed only in this worktree. This session
finished the delivery. What is on the remote now:

- Branch `issue-591-gate-repair` pushed at this page's head, stacked on `issue-591` at `3768f8eb`,
  with its pull request opened against that base. Three commits above the dispatched head: the
  checkpoint `797d5e9c`, the docs-only repair `16e8cd4a` (D-0179), and this page's update. Nothing
  was pushed to `issue-591`: its head `3768f8eb` is human-APPROVED and #1518 refuses the burn. The
  cost is named on the pull request and in D-0179: merging the stacked PR moves #604's head and
  spends that approval (#2729) -- a call for the reviewer and the supervisor at merge time, not
  this tick's.
- A record comment on #604 names the repair and the measurement, so the review thread and this
  page agree.

The measured gate at the pushed head. `python3 scripts/check-decisions.py`: green -- 147 entries
across 69 logs, 308 `path:line` citations, 191 owing an anchor, 0 refused outright. `make verify`
runs every clause green through the capture manifest contract -- gofmt, the shape and encoding
guards, the mutation and mutation-gate self-tests, the closing-keyword and commit-message
contracts, the decision log, the hand-off clauses, the label names, shellcheck, the deny list (23
rules, 34 commands witnessed), the self-test attack suite (81 attacks, 0 problems), the capture
refusal contract and its attack suite, the manifest contract (56 rules) -- and halts at
`==> screenshot manifest` with exactly 11 problems: the census pair (#603; `lock.png` and
`testlock.png`, two rows each -- the merged tree's on-disk bytes are main's farm re-take while the
manifest records issue-591's side, and both photographs predate the merge's source move) plus the
seven receipt-backed frames the merge aged (`audit`, `dashboard`, `profiles`, `profiles-refused`,
`settings`, `users`, `users-no-profiles` -- each photographed at `f0c56779`, sources moved to
`3768f8eb`). The clauses after the manifest were run individually at `16e8cd4a` and are green:
the e2e verdict self-test (24 ok, 0 failed), the fixture window guard, `go vet`, `go build`,
`go test -race`, the version stamp (probe and real: `plock v0.1.0-1624-g16e8cd4a (commit
16e8cd4a, built 2026-12-25T19:17:50Z)`), the dependency check, the cross-builds, and the
decision-log union contract (45 ok, 0 failed). The pushed head differs from the measured one only
by this page's docs-only update; the hand-off and decision-log clauses were re-run at the pushed
head and pass.

The CI run's own log is not reachable from this box: the broker's `run-logs` and `run-view` verbs
refuse the 11-digit run id as not a number (audits 52ba6d35817c and 6e6564b7c9fb, measured 25
Dec), and the `gh` shim carries no run verbs. The tree-level reproduction is the measurement: at
`3768f8eb` `check-decisions.py` reports the 10 problems and `make verify` dies at `==> decision
log` (rc=2); at the repaired head the decision-log clause is green and the gate dies one clause
later, at the manifest. The 11-second duration CI reports for #604's verify run stays unexplained
-- the comparable stacked PRs' verify runs (#609, #614, #615) each die at ~70 s, at the manifest;
whatever killed #604's run at 11 s, the tree-level red is measured and the repair addresses it.

What is still owed is unchanged: the nine-frame re-take (the census pair on the farm route
#2037/#603, the seven web frames in the same pass -- named above), the review of the stacked ref,
and the merge-ordering decision the reviewer holds. The re-take does not fit a tick's budget
(#2412) and is not this tick's to start.