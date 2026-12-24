# NEXT — issue-594 unit: the #594 info texts land as written — six strings over three templates, the banner's two counts one subtraction apart, five frames re-shot

State at push: branch `issue-594`, checkpoint `227d6d50`, one judgement
call, D-0151. The pull request for #594 opens against `main` immediately
after this push; merging and review belong to the supervisor and the
reviewer, not to a tick. The issue's six replacement strings land as it
wrote them, punctuation included; three readings the issue left open are
recorded in D-0151 with what lost beside each.

## What this branch shipped

- The six strings, each verified against the issue body re-read live at
  the edit site, not from the ticket's summary: the dashboard caption
  ("Every managed account"), the accounts caption ("All accounts on this
  machine"), the accounts banner's gap arm ("This machine has x managed
  and y unmanaged accounts" — the all-managed arm stands; the issue
  names one string), the profiles banner ("A profile is a set of
  lock-out windows. Several accounts can share a single profile"), and
  the create and copy paragraphs' clock clauses dropped. The four
  period-less strings land period-less: the issue keeps the terminal
  period where one was wanted (changes 5 and 6) and omits it where it
  was not (changes 1-4).
- The managed count: D-0151's call. `handleUsers` computes it as the
  complement of `users.Unmanaged` (`internal/web/pages.go`), the
  package's one answer to coverage (`internal/users/managed.go`), and
  the same set the table's own Managed column renders
  (`internal/web/templates/users.tmpl`) — so the banner and the column
  cannot disagree. `Unmanaged` itself is untouched.
- The copy-sentence test's four needles move with the text
  (`internal/web/profile_create_test.go`); its assertions — count
  stated, plural right, no bare zero, nobody implied covered — are the
  ones the new sentence still makes.
- The re-take: five frames moved pixels. Both page fixtures re-ran
  headless at `aea82701` (6/6 and 1/1 pages fit) and the union record
  re-dated all seven receipt-backed frames (#1595's measured shape);
  audit and settings re-shot byte-identical. Then origin/main joined
  (PR #602: comment-only trims in `profiles.tmpl` and `settings.tmpl`,
  rendered bytes unchanged), and the merge moved those two sources, so
  both fixtures re-ran again at the merge head and the union record
  re-dated all seven once more — not one PNG byte moved in the
  post-merge re-shoot. `lock.png` and `testlock.png` stay carried:
  nothing on this branch or in the merge moves a source they render
  from.
- The record: D-0151 filed one-per-file under `DECISIONS/`; D-0147's
  dashboard-caption cite — whose quote this branch moved — is
  revision-qualified at the checkpoint `227d6d50` in the effect commit;
  the merge shifted two anchored citations in `profiles.tmpl` (D-0149's
  label line, D-0151's copy conditional) and both re-aim in `52e98f2d`
  after the gate's decision leg refused the merge head on exactly
  those two.
- The gate: `make verify` at `52e98f2d` -- `verify: OK`, the run's
  terminal echo, printed only after every leg passes (internal/web's
  race leg 125.8 s green, the decision-log union contract 45 ok / 0
  failed, the screenshot manifest 9 photographs current). The final
  head differs from it only by this page's `docs(next)` commit; the
  hand-off clauses pass at the final head, measured separately
  (`scripts/check-next-md.sh`).

## What is still owed

- The PR's CI rollup on the new head is the pending measurement; the
  rollup's verdict is the run's, not this page's claim. Merging and
  re-review belong to the supervisor and the reviewer.
- Carried, named here so the next tick does not re-derive it: the
  census wall. Any commit that moves a screenshot source
  (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the
  only re-take route is D-0130's testfarm path (clone template 9001,
  run the lock fixtures in-guest under the real loginctl census,
  retrieve byte-exact, purge=1 with residue verified). #603 tracks it.
- Carried: the supervisor's quarantine stash `stash@{0}` ("On
  issue-592: supervisor quarantine address_review:602 ...") holds a
  previous unshipped attempt at the #602 review answer. It is not this
  unit's to clean up or to adopt; a person reads it with
  `git stash show -p stash@{0}` and decides.

## Constraints a stranger would break

- The six strings are the issue's, verbatim: a later sweep that "tidies"
  the punctuation — adding the missing periods, or "fixing" the
  period-less four — re-opens what D-0151 measured and chose. The copy
  sentence's count conditional stands for the same reason: a static
  count renders "the same 0 windows" over a windowless profile, the
  sentence the copy test's own zero arm refuses.
- A template comment between two inline elements must not carry a
  trailing dash that points at the second element: the action deletes
  the whitespace on the side its dashes point at, and the separator
  between a label and its box is exactly that whitespace (#592's
  lesson, pinned by the two byte guards in `internal/web/pages_test.go`
  that this branch's merge absorbed). The template still reads fine
  when it happens; the guards are what catch it.
- A manifest receipt must come from a real capture run (union record
  per #1595), never a hand-edited row — that is the invention
  #301/#294 refused, and D-0151's what-lost arm keeps it. A re-run
  without `--out` stages only (`testing/capture/manifest.py`).
- Anchored citations in the decision log re-aim when a merge shifts
  their files (AGENTS.md); the gate refuses the shifted head until the
  re-aim lands — measured on this branch's own merge, where the red run
  named exactly the two citations `52e98f2d` repairs.