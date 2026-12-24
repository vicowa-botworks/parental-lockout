# NEXT — issue-603 unit: the census re-take is deferred by the tick window; the landing point is stacked at the #591 head, and the re-take is the next unit's named work

State at push: branch `issue-603`, stacked on `90b6426` -- the head of `issue-591-merge-main` (the
branch behind PR #609), the only live head carrying #591's masthead move (f0c56779 is not an
ancestor of origin/main, measured with git merge-base --is-ancestor). The census pair (lock.png,
testlock.png) is this issue's subject and this tick did NOT re-shoot it: the farm route measures a
~64-minute data-plane window (D-0130 08:41-09:45; #586) and this tick's claim deadline was
14:36:25 UTC -- about 31 minutes remained at the call -- under the window #2412 forbids starting
mid-budget, because a force-kill leaves a running clone on a shared node. D-0161 records the
deferral and the landing point; the re-take is the next unit's work, blocked on a dispatch that
carries the window.

## What this branch shipped

- The stack: `issue-603` reset from main (`f93d084f`, no unique commits of its own) onto `90b6426`,
  so the branch stands at the head the re-take must land on. `90b6426` also carries main `f93d084f`
  as an ancestor, so the stack loses no history and the eventual merge to main is clean.
- The manifest at this head is red on exactly the census pair (`manifest.py check`: 2 problems,
  `lock.png` and `testlock.png`, each "predates the newest change to" the shared shell) -- the
  disclosed state carried over from #609 and named by #604's review ("make verify stays red on main
  until #603's farm re-take lands"). This branch reds on nothing new.
- D-0161 (`374bdeee`): the deferral decision, with the measured window, the landing-point evidence
  (f0c56779 not on main; the issue-591-merge-main head the only live head carrying it), the
  checkpoint, and what lost.

## What is still owed

- #603's farm re-take -- the census pair, re-shot on a D-0130 farm clone at a head carrying the
  masthead move, union-recorded (all nine frames: a two-frame record demotes the seven
  receipt-backed page frames to carried, #1595), retrieved byte-exact over the agent file-read
  channel, and destroyed with `purge=1` plus residue verification (#1068). The recipe is memory
  #2528 (D-0156, measured twice): clone template 9001, `chmod 644 /etc/gitconfig`, deliver the
  plock binary as base64-xz chunks over `agent/exec`, the capture hook in kid's `.profile` gated on
  the tty2 `getty@tty2` autologin override (#1771), the SETUP and DRIVER scripts run as separate
  commands, Chrome from the guest's own apt. The window is ~64 minutes.
- The window mismatch -- the ~64-minute farm window does not fit a 45-minute tick (`FACTORY_TICK_TIMEOUT=2700`;
  #609's hand-off names this too). The next dispatch must budget the window, or split staging across
  ticks the way D-0130 did ("staged in-guest ... by the prior tick"), keeping the clone alive and
  destroying it with `purge=1`. This is a dispatch-budget fact for the supervisor, not a question
  for a reviewer.
- The merge order #604's review stated carries over verbatim: "merge #603's re-take with this PR
  (or onto `main` first), in the order #603 states." Until the re-take lands, `make verify` is red
  on this branch and on main (once the #591 merge is in) at `==> screenshot manifest` with exactly
  the two census-pair problems.

## Constraints a stranger would break

- Do NOT start the farm re-take in a tick whose remaining window is under ~64 minutes (#2412): the
  force-kill orphans a running clone on the shared bottestfarm node. Budget the window or split the
  run first.
- Do NOT hand-edit a manifest row or synthesize a receipt (#301/#294; #1716 names it). Only new PNG
  bytes from a real run clear the drift arm.
- The landing head must carry f0c56779 (the masthead move). Re-verify it at action time -- the
  #591 stack head may move, and a receipt at a stale head ages again (#2497: no history rewrite
  after a record; refine in a follow-up commit).
- The union record is the only honest multi-fixture record (#1595): one `--fixture-env` per fixture
  photographed into the same `--dir`, `--shot` on every receipt-backed frame, all nine named.