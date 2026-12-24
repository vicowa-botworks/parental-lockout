# NEXT — issue-592 unit: the review answer — the guard's /audit arm goes live, and the status and existence assertions ship with it

State at push: branch `issue-592` -- the review answer on top of `d2c4e3a`, the head PR #602's
REQUEST_CHANGES was filed against (review PRR_kwDOVGEN4c8AAAABgtqKdg, hermesvicowa, 24 Dec 2026
03:18:19Z). The review measured the two template fixes sound and the guard shipped with them
defective: its fifth arm was dead and it carried no anti-vacuity assertion. No new judgement call
arose -- every change implements a named ask -- so no new decision entry was filed, and D-0149's
record is corrected in place (the entry is this branch's own, unmerged). Merging and re-review
belong to the supervisor and the reviewer, not to a tick.

## What this branch shipped

- The separator, restored in the two places measured to carry the trim: the rename form
  (`internal/web/templates/profiles.tmpl`) and the new-password form
  (`internal/web/templates/settings.tmpl`). The second instance was caught by the guard's own
  first run over the rendered bytes, not by the issue's letter, and both fixes drop the one
  trailing dash and say why in the comment.
- The re-take: no stylesheet source moved, so the two page fixtures re-ran headless at the fixed
  head (6/6 and 1/1 pages fit at 360 and 1024 px) and the manifest was re-recorded as a union
  record — one `--fixture-env` per fixture, `--shot` on every receipt-backed frame (#1595's
  measured shape). At the artifact width the label-and-box pair wraps, so the restored space
  collapses away and all seven frames came back byte-stable; `lock.png` and `testlock.png` stay
  carried, as since #569 — census-walled on this host.
- The guard, after the review: `/audit` is fetched through `pageWithTrail`, the heading guard's
  wiring, because the handler answers 503 on a server with no trail seam wired -- measured: 503
  and 34 bytes unwired, 200 and 3011 bytes wired with the Account pair present and separated. The
  masthead idiom's anti-vacuity halves ship with it: every page asserts 200 before its bytes are
  read, and a page that claims a pair fails loudly when the body holds no `</label>` at all. The
  claim is a row in the list: `/users` is the one page that claims no pair under this package's
  standard fixture (measured: zero `</label>` on the empty account listing), and its row says so
  rather than faking coverage.
- The probes that prove the arms are live: glue the Account pair in `audit.tmpl` and the guard
  FAILs naming `/audit` -- the arm that was green over a dead page now catches the defect; restore
  the trim dash in `profiles.tmpl` and it FAILs naming `/profiles` -- the original pin holds;
  fetch `/audit` from the unwired server and it FAILs "answered 503 instead of a page" -- the
  dead-arm shape can no longer pass green.
- The record: D-0149's allocator sentence names the commit that holds D-0148 (f0c56779 on
  issue-591 -- origin carries the branch and PR #604 is open against it, measured 24 Dec 2026;
  the review's 03:18Z read found neither), the entry's own `pages_test.go` citation re-aims with
  the file it points into, and the entry's trailing newline lands.

## What is still owed

- The reviewer's re-review: the push moves the head past the commit the review was filed against,
  and the changes-requested is answered, not cleared -- the verdict is the reviewer's. The PR's CI
  rollup on the new head is the pending measurement; the rollup's verdict is the run's, not this
  page's claim.
- Carried, named here so the next tick does not re-derive it: the census wall. Any commit that
  moves a screenshot source (`internal/web/static/app.css`, `internal/web/templates/page.tmpl`,
  or a page template) ages `lock.png` and `testlock.png` again; the only re-take route is
  D-0130's testfarm path (clone template 9001, run the lock fixtures in-guest under the real
  loginctl census, retrieve byte-exact, purge=1 with residue verified).
- Carried: the supervisor's quarantine stash `stash@{0}` ("On issue-592: supervisor quarantine
  address_review:602 2026-12-24T04:58:08Z") holds a previous unshipped attempt at this same review
  answer -- a guard rewrite that wires an account into the fixture so `/users` renders labels,
  instead of the standard fixture this branch keeps. It is not the unit's to clean up or to adopt;
  a person reads it with `git stash show -p stash@{0}` and decides.

## Constraints a stranger would break

- A template comment between two inline elements must not carry a trailing dash that points at
  the second element: the action deletes the whitespace on the side its dashes point at, and the
  separator between a label and its box -- or between two masthead links -- is exactly that
  whitespace. The byte guards (`internal/web/pages_test.go`, both of them) are what catch the next
  comment that falls into it; the template still reads fine when it happens.
- The guard's page list must grow with the pages, and each row carries its claim: a new page
  joining the list states whether it renders a label-and-control pair under this package's
  standard fixture (the empty account listing renders no label on `/users` -- measured 24 Dec
  2026). Wiring accounts into the fixture or dropping a page from the list are both fixture
  changes that need saying out loud, not a silent widening of the claim.
- A manifest receipt must come from a real capture run (union record per #1595), never a
  hand-edited row — that is the invention #301/#294 refused, and D-0149's what-lost arm keeps
  it. A re-run without `--out` stages only (`testing/capture/manifest.py`).
- The two frames `lock.png` and `testlock.png` are carried on the census wall, not on this
  run's receipts: receipts live in the gitignored `testing/capture/runs/`, so a re-record
  without their fixture-envs drops their receipt blocks (#1595), and the drift arm refuses a
  carried frame whose page moved.
