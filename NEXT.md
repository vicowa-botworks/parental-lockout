# NEXT — issue-593 unit: the profiles time boxes render at 70 px, PR #605's conflict with main is resolved, the merged page is re-shot, and the census pair re-takes on the D-0130 farm

State at push: branch `issue-593`, checkpoints `46f0554b` and `8ea658ca`, two judgement calls,
D-0155 and D-0156. The first dispatch named PR #605 CONFLICTING/DIRTY against `main` and ordered it
resolved in place, keeping both intents; the follow-on ordered the red `verify` cleared. A
conflicting branch admits no other move for a unit -- no rebase, no force-push available -- and a
replacement stacked branch would leave #605 dirty forever, which is the defect named, so the
resolution rides here: the merge of origin/main (`f93d084f`) landed as `141e2440`, the post-merge
re-shoot as `ed7e11a2`, and the entry's cost record as `37f8c72d`. The census pair's re-take --
the branch's last red -- landed as this push's effect commit (D-0156): both frames re-shot on a
D-0130 farm clone at the pushed head `3f81d9a6`, the union record naming all nine. PR #605's head
was human-APPROVED when the first dispatch arrived, and the conflict-resolution push burned that
approval -- unrecoverable by any verb the unit has, the review now reads DISMISSED -- so the pull
request waits on review behind both resolutions (D-0155 names the cost). Merging and review belong
to the supervisor and the reviewer, not to a tick.

## What this branch shipped

- The width (`fde4296c`): the two inputs carry a `time-input` class and a `width: 70px` rule
  beside the shared width model (`internal/web/static/app.css`), the file's own shape for a
  control sized by a rule beside the model. The override is `width`, not `max-width`, because the
  #202 census refuses a page whose typed controls resolve to two different computed max-widths;
  the model's `max-width: 22ch` stays standing so the census's one-value rule holds.
- The first re-take (`0bdd35c0`): the width rule moved pixels on the two frames that render the
  Add-a-window form, so the pages and pages-noprof fixtures re-ran headless at `fde4296c` and the
  manifest was re-recorded as a union record -- one `--fixture-env` per fixture photographed into
  the dir, `--shot` on every receipt-backed frame, so both fixtures' receipts date all seven frames
  (#1595's measured shape).
- The merge (`141e2440`, D-0155): the four conflicts divide by kind -- `NEXT.md` and the manifest
  are text both sides rewrote, and the two profiles frames are binaries both sides moved bytes on
  (this branch for the 70 px, main for #592's separator and #594's texts). The frames resolve
  provisional to this branch's side and the manifest to main's: the cleanly merged sibling frames
  carry main's bytes after the merge, and the capture driver's self-record refuses a frame whose
  on-disk bytes contradict the manifest with no receipt of the run to cover it -- issue-595's own
  merge measured exactly that refusal on `users-no-profiles.png`. `internal/web/templates/profiles.tmpl`
  auto-merges with both intents standing, and the three citations the merge could have shifted hold
  where they were (`internal/web/templates/profiles.tmpl:59`, `:170`,
  `internal/web/static/app.css:477` -- measured at the merge). The re-shoot that follows is what
  makes the provisional side safe: the drift arm owes every frame a receipt from a commit at or
  after the merge, and only a real run can give it.
- The post-merge re-shoot (`ed7e11a2`): both page fixtures re-ran headless at the merge head
  (6/6 and 1/1 pages fit at 360 and 1024 px, the #202 census holding -- the override is width and
  the model's `max-width: 22ch` stays standing, the typed controls keeping one computed
  max-width). Only `profiles.png` and `profiles-refused.png` moved bytes; the five merged frames
  came back byte-identical to main's versions. The union record re-dated all seven receipt-backed
  frames with both fixtures' receipts behind them (#1595's measured shape), and the 70 px was
  measured off the merged PNG itself: the two time boxes' border cores sit at x 70-137 and
  x 187-254 of `docs/screenshots/360/profiles.png`, outer extents x 69-138 and x 186-255 --
  70 px each, the ticket's number.
- The census-pair re-take (D-0156): the two POST frames -- the branch's last red -- re-shot through
  the D-0130 farm route #586 measured. Clone 101 on bottestfarm, delivered with the dedicated
  network config and the `kid` cloud-init user; the `plock` binary delivered over the agent channel
  in 90 base64 chunks and sha256-verified at the far end; Google Chrome from the guest's own apt
  (159.0.8154.112, the #565 generation); the capture run inside `kid`'s tty2 login session under
  the `getty@tty2` autologin override (#1771's recipe), the fixture's census declaring 2 lockable
  sessions as the frames do, both drivers fitting at 360 px (`lock.requested` and `lock.probed`
  the real trails their pages check for). Artifacts retrieved over `agent/file-read` byte-exact
  (`26babd2e…` and `4f42b9cb…`, guest-side digests equal), clone destroyed with `purge=1` and
  zero residue verified against the pre-build baseline -- qemu, pool, volumes and `nextid` all
  back where they were. The seven page frames re-shot on the host in the same sitting came back
  byte-identical (`audit.png` `10135e14` before and after), and the union record names all nine --
  every block in the committed manifest receipt-backed, which is the only shape that keeps them so
  (a two-frame record measured on this branch demoted the seven to carried, D-0156's what-lost).
- The gate: `make verify` measured at the effect commit's tree -- every clause green including the
  screenshot manifest (9 photographs current, all nine receipt-backed) and the decision-log
  contract (the D-0156 entry's three citations anchored and checked); the CI rollup on the new
  head is the pending measurement.

## What is still owed

- PR #605 waits on review: the approval was burned by the conflict-resolution push (D-0155), and
  the review now reads DISMISSED. Reviewer assignment is the supervisor's path, not a tick's.
- #603 tracks the farm re-take; this branch's instance landed at `3f81d9a6`. The #591 stack still
  needs the pair at its own head, or inherits it by merge order with the re-take branch last --
  until then #603 stays open behind that fact.
- The issue stays open behind `Refs #593` until the whole delivery lands; the CI rollup on the new
  head is the pending measurement.

## Constraints a stranger would break

- The width override must stay `width: 70px`, never `max-width: 70px`: a max-width override makes
  the two time boxes resolve to a second computed max-width on the page, and the #202 census arm
  in `testing/capture/pages.py` refuses `/profiles` outright -- the frame could not be re-taken
  at all (D-0150's what-lost arm, measured not preferred).
- The re-take route is the only honest one: a manifest receipt must come from a real capture run
  (union record per #1595, `--out` publish then `record` in the same sitting), never a hand-edited
  row -- that is the invention #301/#294 refused. A re-run without `--out` stages only; the
  record refuses a `--shot` name whose on-disk bytes are not the run's receipt's bytes. And the
  receipt's head must stay reachable: a history rewrite after the record orphans the receipt chain
  and the drift arm then refuses the frames it re-dated -- measured 24 Dec 2026, an amend of the
  merge commit after the union record turned four green frames red, and the record was restored by
  resetting the stack, not by re-running.
- The census pair ages again on ANY commit that moves a screenshot source (`app.css`,
  `page.tmpl`, the page templates): the drift arm refuses a carried frame whose page moved
  (`testing/capture/manifest.py`), and no unit verb re-shoots those two frames on this host --
  every logind session here is tty/unspecified while the locker rule accepts ksmserver on X11 or
  kwin_wayland (#2037, mirrored in `testing/e2e/lib.sh`). The next re-take needs the farm route
  again (D-0156, D-0130).
- `plock` at the repo root and everything under `testing/capture/runs/` and `bin/` are gitignored;
  a stray untracked directory inside this tree halts the whole queue (#415), so throwaway probes
  go in `$FACTORY_SCRATCH` and nowhere in the tree.