# issue-620 -- the seven re-shootable frames re-shot; the census pair stays carried

Written by the `checks_failing:621` unit at head `4a78411b`, executing PR #621's
`checks_failing` dispatch. The previous wave's hand-off is this file's revision at
`4fa09a6e`; the ones before it are in git history.

## What this wave did

- **The dispatch's red was 9 manifest problems; 7 of the 9 re-shoot on this host.**
  Ran the page fixtures against the head's own sources (`testing/capture/README.md`:
  `pages-setup.sh && pages.py`, then `pages-noprof-setup.sh && pages.py --fixture
  pages-noprof`; both green, 6/6 and 1/1 pages fit at 360 and 1024 px), then ONE
  `testing/capture/manifest.py record` union-recording both fixtures' receipts with
  all seven `--shot` names -- the #2549 shape, not two single-fixture records.
- **The re-shoot is byte-identical to the committed frames.** The capture runs with
  page scripts off, so the `app.js` fix moved no pixels: all seven digests matched
  the committed PNGs (measured, seven times `IDENTICAL`). The record re-dates the
  seven to `fbfcc6b6` with fresh receipts and not one pixel moved.
- **The census pair stays carried, per #2818 and #2412.** `lock.png` and
  `testlock.png` keep `carried_from`, their capture blocks and their pinned bytes;
  the record's carry arm drops their `photographed` block, so
  `testing/capture/manifest.py check` now refuses exactly those two on the drift
  arm -- the disclosed census wall, nine problems down to two.
- **The gate at this head**: `manifest.py check` prints 2 problems, `lock.png` and
  `testlock.png` only; `make verify` halts at `==> screenshot manifest` with that
  red, every clause before it green. No decision entry: this wave executed standing
  rulings (#2818's re-shoot, #2412's carried pair), it judged nothing.

## What is still owed

- **The census-pair re-take, the farm route.** `lock.png` and `testlock.png` need a
  real lockable session: clone template 9001 on bottestfarm, run the fixtures
  in-guest (D-0130's recipe, the #1771 census), retrieve over the agent file-read
  channel, record with real receipts. The ~64-minute data-plane window does not fit
  a 45-minute tick and #2412's hard stop forbids starting it near the ceiling: a
  force-kill mid-operation leaves a running clone on a shared node. Named as the
  follow-up on PR #621; the `question` label marks the row until it lands.
- **The supervisor's merge decision.** The PR's red is now exactly the census wall;
  the PR body's "9 problems" disclosure is superseded by the tick's pr-comment (a
  PR body has no edit verb from this box). Merge on review, not on a green
  manifest -- the standing disposition.
- **The cell with the parenthetical is still not on film.** The re-shoot changed no
  bytes, so the frames show the server-rendered cell, not the script's
  `05:30 (wait ...)` output; a scripts-on capture would be needed and the fixtures
  decline scripts. Carried from the previous hand-off, unchanged.

## Constraints a stranger would break

- Do not re-shoot the census pair inside a tick with under ~64 minutes of budget
  left (#2412). Do not synthesize receipts for frames no run shot (#301/#294's
  invention rule).
- `internal/web/static/app.js` is a source of every manifest entry: any move of it
  re-ages all nine frames at once. Plan the re-take around that, not frame by
  frame.
- The record's carry arm does not preserve a carried frame's `photographed` block:
  a re-record drops it, and the check's drift arm is what refuses the stale frame.
  Do not read a missing block as permission to re-date a frame by hand.