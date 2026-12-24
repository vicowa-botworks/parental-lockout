# NEXT — issue-592 unit: the separator between label and box returns — the trim comment's trailing dash goes, and a byte guard covers every page that carries a pair

State at push: branch `issue-592`, checkpoint `6fc5b10b`, one judgement call, D-0149. The pull
request for #592 opens against `main` immediately after this push; merging and review belong to
the supervisor and the reviewer, not to a tick. The issue's line: "There should be padding
between 'Rename this profile' and the edit box." The padding was never missing from the
stylesheet: the #138 comment between the rename label and its input carried a trim dash on the
side pointing at the input, and a Go template action deletes the whitespace its dashes point at,
so the rendered bytes put the closing label against the input — #108's failure arriving through
a form instead of the masthead.

## What this branch shipped

- The separator, restored in the two places measured to carry the trim: the rename form
  (`internal/web/templates/profiles.tmpl`) and the new-password form
  (`internal/web/templates/settings.tmpl`). The second instance was caught by the guard's own
  first run over the rendered bytes, not by the issue's letter, and both fixes drop the one
  trailing dash and say why in the comment.
- The byte guard: `TestLabelsAndTheBoxesTheyNameAreSeparatedInTheRenderedBytes`
  (`internal/web/pages_test.go`), the masthead guard's idiom — a closing label immediately
  followed by its control is refused in the rendered bytes — over the four shell pages plus
  `/audit`, which carries a pair of its own. The guard's first run caught the settings instance,
  which is the evidence it reads bytes and not templates.
- The re-take: no stylesheet source moved, so the two page fixtures re-ran headless at the fixed
  head (6/6 and 1/1 pages fit at 360 and 1024 px) and the manifest was re-recorded as a union
  record — one `--fixture-env` per fixture, `--shot` on every receipt-backed frame (#1595's
  measured shape). At the artifact width the label-and-box pair wraps, so the restored space
  collapses away and all seven frames came back byte-stable; `lock.png` and `testlock.png` stay
  carried, as since #569 — census-walled on this host.
- The gate: `make verify` at `e1394c1a` (the effect head, clean tree), measured 23 Dec 2026 —
  `verify: OK`, the run's terminal echo printed only after every leg passes: the race leg green at
  every package (`internal/web` 128.7 s, zero race reports), the three attack suites at 0 problems
  (40, 81 and 33 attacks), the screenshot manifest at 9 current and 2 carried, and the decision-log
  union contract 45 ok / 0 failed. The final head differs from it only by this page's `docs(next)`
  commit; the hand-off clauses pass at the final head, measured separately
  (`scripts/check-next-md.sh`).

## What is still owed

- Nothing from #592 itself: the reported padding is restored at both measured instances, the
  class is pinned by the guard, and the receipts vouch for the re-take at this head. The PR's CI
  rollup on the new head is the pending measurement; the rollup's verdict is the run's, not this
  page's claim.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is
  D-0130's testfarm path (clone template 9001, run the lock fixtures in-guest under the real
  loginctl census, retrieve byte-exact, purge=1 with residue verified).

## Constraints a stranger would break

- A template comment between two inline elements must not carry a trailing dash that points at
  the second element: the action deletes the whitespace on the side its dashes point at, and the
  separator between a label and its box -- or between two masthead links -- is exactly that
  whitespace. The byte guards (`internal/web/pages_test.go`, both of them) are what catch the next
  comment that falls into it; the template still reads fine when it happens.
- The guard's page list must grow with the pages: a new page carrying a label-and-control pair
  that is not in the list is a pair the guard cannot see. `/audit` was added for exactly that
  reason on this branch.
- A manifest receipt must come from a real capture run (union record per #1595), never a
  hand-edited row — that is the invention #301/#294 refused, and D-0149's what-lost arm keeps
  it. A re-run without `--out` stages only (`testing/capture/manifest.py`).
- The two frames `lock.png` and `testlock.png` are carried on the census wall, not on this
  run's receipts: receipts live in the gitignored `testing/capture/runs/`, so a re-record
  without their fixture-envs drops their receipt blocks (#1595), and the drift arm refuses a
  carried frame whose page moved.