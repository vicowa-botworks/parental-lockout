# NEXT — issue-599 unit: the transport form's entry fields stack as a column, one entry per line with the label above its box, and the settings frame re-shoots with it

State at push: branch `issue-599`, checkpoint `515f33e1`, one judgement call, D-0158. PR #612 is
open against `main` at head `2674ee65` (opened 24 Dec 2026); merging and review belong to the
supervisor and the reviewer, not to a tick. The reviewer list is empty at opening -- the supervisor
fills it on its own schedule. The issue's line: "Change the entry fields in the "How
this page is reached" section to a column layout", with the note that the label text should stay on
a single line unless the space available is too small.

## What this branch shipped

- The reflow (`internal/web/templates/settings.tmpl`): the transport fieldset's five entry fields
  stack as a column — one `<p>` per entry, the label line above its box. The three radios
  (auto / custom / off) and the two path boxes (certificate file, private key file) each get their
  own block; the labels keep one line wherever the viewport allows it and wrap inside the label box
  only when the space is too small, which is the issue's own note. No new class names and no
  stylesheet change: the rewrap adds no name `internal/web/state_vocabulary_test.go` has to know
  about, and `internal/web/static/app.css` is left untouched.
- The decision (D-0158): the markup rewrap over the stylesheet readings. app.css is a source of all
  nine photographed frames, so a rule there ages the census pair too, and only the farm re-take
  re-dates those (#2037); the markup reading ages settings.png alone, and the re-shoot travels in
  this branch.
- The re-take of the settings frame: the pages fixture re-ran headless with the new template in the
  tree (6/6 pages fit at 360 and 1024 px, Chrome 159), settings.png re-shot (343620 to 344137
  bytes), the union record re-dated it; the other five receipt-backed frames came back
  byte-identical -- the capture commit's diff touches settings.png and manifest.json alone -- and
  the three carried frames (lock, testlock, users-no-profiles) stayed carried.
- The gate: `make verify` on the branch -- verify: OK.

## What is still owed

- The merge and the review: neither is a tick's move. The reviewer list is the supervisor's to fill;
  the PR body quotes the gate and names the decision.
- Nothing else. The three carried frames (lock, testlock, users-no-profiles) stay carried and
  unchanged by this branch; no farm re-take is owed by it, and the manifest's drift arm is green at
  the branch head.