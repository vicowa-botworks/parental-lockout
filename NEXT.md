# NEXT — issue-601 unit: the dashboard's bonus dropdown applies on change, and the Lockout column answers with the household's clock

State at push: branch `issue-601`, checkpoint `61b46cb8`, one judgement call, D-0160. Effect
`7de7af11`, re-shoot `4de10a63`, and the hand-off after them; the PR opened from that head against
`main`. That head (`44fe6f0e`) went human-`APPROVED` (hermesvicowa, 24 Dec) and then conflicted
against `main`: this tick resolved it in place (D-0176) -- the merge `c2b8d243` carries `origin/main`
(`d877473b`, #612's merge) into the branch, the re-shoot `f0ef89b3` re-vouches the merged tree's
frames, and this hand-off sits after them. The approval on `44fe6f0e` is consumed by the push, as
the reviewer's own review named the merge seam it would have to cross; re-review and merge belong to
the reviewer and the supervisor, not to a tick. The issue's four items: "Change \"Let <name> out
for ...\" to \"Bonus time\"", the duration applying "automatically when selecting a bonus time from
the drop down box" with "none" as the initial selection, "Until the window ends" becoming "Unlock",
and the Lockout column answering "Locked out until <unlock time>" when held and "Will lock at
<lock time>" when not, with an active bonus's next lock "initially ... now + bonus time".

## What this branch shipped

- The four items (`internal/web/templates/dashboard.tmpl`, `internal/web/static/app.js`,
  `internal/dashboard/dashboard.go`): the dropdown lost its submit button and a change listener in
  app.js posts the form through the same hidden-field CSRF path every other control uses --
  choosing a duration IS the grant, and "none", the initial option, posts nothing because the
  absence of a choice is not a grant. The lockout cell answers a bonus row's end ahead of the
  "scheduled, not enforced" gap, because the row switch marks an in-window bonus row
  ScheduledButNotEnforcing itself (`internal/dashboard/dashboard.go`'s `case r.OverrideActive`);
  the other order would render the gap on exactly the rows the ticket's last item asks the bonus
  end of. The bonus end renders in the machine's zone: the stored deadline is normalized to UTC
  (`internal/config/config.go`'s `instant`), so the row carries `OverrideUntilClock` formatted in
  Go through `wallClock(o.Until.Local())` -- formatting the stored instant as-is would print UTC
  wall time, measured as the eight-hour skew the first test run caught. The two states the ticket
  does not redefine -- "scheduled, not enforced" and "nothing scheduled" -- keep their labels and
  classes. README.md's `/` row moves with the page, because the doc tests read it.
- The decision (D-0160, `DECISIONS/D-0160.md`): the four readings -- the listener posts the form,
  the bonus end answers ahead of the gap, the end renders in the machine's zone, the ticket's
  strings land literally -- and what lost: keeping a submit button, the fetch() reading, the
  gap-first column, and lowercasing the ticket's capitals. The no-JS grant path goes with the
  button, by the ticket's own design; the page still unlocks without script, because the window
  button is a plain form post.
- The re-take at the effect head (`4de10a63`): app.js is in the manifest's shared sources
  (`testing/capture/manifest.py`'s `SHARED_SOURCES`), so the one script change ages all nine
  frames. Both page fixtures re-ran headless at the effect head (6/6 and 1/1 pages fit at 360 and
  1024 px, Chrome 159); dashboard.png is the only file whose bytes moved and the other six came
  back byte-stable, and the union record re-dated all seven at `7de7af11` with the runs' receipts
  behind them. The declared needle followed the copy (`Locked out until 00:00` in
  `testing/capture/pages.py`) and the self-test's three fake documents with it, so the
  discrimination the self-test exists for is unchanged; the branch-name comments over
  `testing/capture/` and the two citations the effect shifted are re-aimed in the same commit.
- The census pair stays carried and red, measured not assumed: `testing/capture/lock-setup.sh`
  and `testing/capture/testlock-setup.sh` both refuse on this host -- "aibot holds no lockable
  session on this machine right now", measured 24 and again 25 Dec -- so lock.png and testlock.png
  age with the app.js move and the merge's own source moves, and `manifest.py check` refuses them
  by name. That is the disclosed red, and the re-take is the farm route #603 tracks.
- The in-place conflict resolution (D-0176, `DECISIONS/D-0176.md`): the merge `c2b8d243` takes
  `NEXT.md` to this branch's side and `docs/screenshots/360/manifest.json` to `main`'s -- the six
  frames `main` re-shot carry `main`'s bytes after the merge, and the recorder refuses a frame
  whose bytes moved and that this run does not name. The re-shoot `f0ef89b3` re-ran both page
  fixtures at the merge head: all nine frames came back byte-identical (measured, sha256 before
  and after the run), and the union record re-dated the seven receipt-backed frames at `c2b8d243`,
  so `dashboard.png`'s drift red at the merge head is retired and both sides' records are
  superseded by one record whose receipts stand in the merged tree. The census pair stayed red
  through the merge: this merge moves their shared sources on both sides (app.js here, app.css on
  `main`), and the lock drivers refused again today, so the re-take is #603's farm route, not this
  tick's budget.
- The approval's consumption: hermesvicowa's approval of `44fe6f0e` did not survive the push this
  resolution landed under -- no verb of a unit can restore it, and the PR carries the disclosure.

## What is still owed

- The PR's CI rollup on this head is the pending measurement; the re-review and the merge belong to
  the reviewer and the supervisor, and the merge is what fires the PR body's closing verb against
  #601.
- The census pair's re-take is D-0130's testfarm route -- clone template 9001 on bottestfarm, run
  the lock fixtures in-guest under the real loginctl census, retrieve byte-exact, purge=1 with
  residue verified -- and #603 is the open issue tracking it. It was not started from this tick:
  the ~64-minute data-plane window does not fit a conflict tick that has already spent its budget
  on the merge and the seven-frame re-take, and a force-kill mid-operation leaves a running clone
  on a shared node.
- Blocked on a person: none from this tick.

## Constraints a stranger would break

- The needle is the declared state: `testing/capture/pages.py`'s `Page("/").state` pins the held
  branch's copy verbatim, and a copy change that does not move the needle gets the frame refused
  -- measured 24 Dec, the first re-shoot run refused the dashboard on exactly this (#207's shape),
  and nothing was published until the needle said what the page says.
- app.js is a shared source: any move of it ages all nine frames. The seven receipt-backed ones
  re-take headless at the effect head; the census pair cannot re-take on this host and stays
  carried, red and disclosed, until the farm route runs.
- No history rewrite once `manifest.py record` has run: the receipts are stamped at `c2b8d243`,
  and the re-shoot and this hand-off move no screenshot source, so the revs stay valid -- an amend
  would orphan the receipt chain and turn the green frames red (#2497's measured shape).
- The decision allocator left this repository with the harness (D-0103): the next D-number is
  computed by hand as the first free id above the union of the working tree, HEAD and every ref,
  and the entry names the measurement. D-0176's entry carries the conflict call; the ceiling
  measured 25 Dec after a fresh fetch was D-0175 (siblings D-0173/D-0174/D-0175 on the
  issue-591/issue-596 refs), and D-0160's entry carries this unit's own call.
- The bonus's clock is formatted in Go, not in the template: the column speaks one clock
  (`wallClock`), and a template that formatted the stored instant itself would print UTC.