# NEXT — issue-599 unit: the transport column, the two conflict merges against main, the three-column re-shoot, and the review's citation repair

State at push: branch `issue-599`; the substantive head is the repair commit `43b14cd3`,
carried by this hand-off's own docs-only commit. PR #612 is open against `main` (opened
24 Dec 2026). Merging and review belong to the supervisor and the reviewer, not to a tick. The issue's line: "Change the entry fields in the "How this page is reached"
section to a column layout", with the note that the label text should stay on a single line
unless the space available is too small.

## What this branch shipped

- The reflow (`internal/web/templates/settings.tmpl`): the transport fieldset's five entry
  fields stack as a column — one `<p>` per entry, the label line above its box; the three
  radios (auto / custom / off) and the two path boxes each get their own block. Markup-only:
  no new class names, and `internal/web/static/app.css` untouched — D-0158 weighed the
  markup rewrap over the stylesheet readings, because an app.css rule would age all nine
  photographed frames.
- Two in-place conflict merges against main, D-0171 (at `735f2f4d`) and D-0172 (at
  `f30ff7ee`): #597's enforcement-pair column and #598's password column meet #599's
  transport column, and each merge re-shot the merged tree's settings frame and
  union-recorded it from fresh receipts. The human approval of `86f55990` was consumed by
  those pushes; D-0172's what-lost discloses it and the pull request carries the
  disclosure.
- The review's repair at `43b14cd3`: D-0172's five unanchored citations now carry the
  fragments the reviewer named, each read at its cited line and measured unique in its
  file; the decision-log debt measures 191, the recorded number. No new judgement was
  taken, so no new entry and no checkpoint -- the genre precedent is 74215518 and the four
  repairs before it, each recording its measurement in the message.
- The gate: `make verify` at the repair head -- verify: OK.

## What is still owed

- Re-review: hermesvicowa's REQUEST_CHANGES was filed at `bad19706`; the head now carries
  the repair, and whether the five anchors answer it is the reviewer's to repeat. The ask
  is the supervisor's to place.
- The merge: the supervisor's move, not a tick's.
- The PR body is the stale half of the round: it still quotes `make verify` OK at
  `2674ee65`, the first re-shoot's byte counts (343620 -> 344137; the delivered frame is
  344672), and "3 carried, 3 dated" (the head's manifest check reads 2 carried and 2 dated
  on the file's arithmetic). No body-edit verb exists on the dispatch box, so the
  correcting comment posted with this push supersedes it; a body rewrite is a web-UI act.
- Constraints a stranger would break: no commit on this branch may move
  `internal/web/static/app.css` or the page templates without aging the carried frames
  (lock, testlock) again -- the next re-take is the farm route (~64-minute data-plane
  window). And `testing/capture/manifest.py record` has run at `bad19706`: no history
  rewrite on this branch from here, entries refine in follow-up commits only.
