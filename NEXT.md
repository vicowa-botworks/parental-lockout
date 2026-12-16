# NEXT — #572 / issue-572 unit (D-0130)

State at push: branch `issue-572`, pull request open for this tick. The lane's
first tick landed the route decision (D-0129: the re-take runs over the
guest-agent exec channel) and the provisioning clone 103 needed; the tick after
it staged the tree and ran the fixtures in-guest; THIS tick retrieves the
frames, records them, and closes the unit. The re-take is on this branch:
`docs/screenshots/360/lock.png` and `testlock.png` are re-shot under the
declared census (2 lockable sessions, read live through `/usr/bin/loginctl`),
receipt-backed at 0a5c29e3, and `manifest.json` records all nine frames. No
decision moves except D-0130 (the data plane and the record's side effects);
`Checkpoint: 6edc29e2` preceded it.

## What this branch ships

- The re-shot `lock.png` (141708 B, sha256 2aa49a33...) and `testlock.png`
  (102266 B), each byte-equal to its in-guest receipt before it was written
  into the tree; `manifest.json` recorded under the union rule with
  `--fixture-env` per re-shot fixture and `--shot` per re-shot frame.
- `DECISIONS/D-0130.md` -- the data plane, the record's side effects (the seven
  pages frames re-ground as `carried_from` 7ae9d9c5 because their receipts never
  left the old host -- synthesizing them would forge #302's evidence chain), and
  the destroy of clone 103.
- Clone 103 destroyed this tick with `purge=1`, residue verified (vmid absent,
  no `vm-103*` volumes, pool restored, `cluster/nextid` back).

## What is still owed (all of it, none silent)

1. Review of this PR. The gate state at push is quoted in the PR body: the
   manifest leg was run and is green (check sentence above); the full `make
   verify` had not completed when the tick's deadline hit, so the CI rollup at
   the pushed head is the arbiter (#377).
2. The seven pages frames carry no receipt on this host's evidence: the gate's
   sentence says their dates stand on the manifest's arithmetic (#302). A
   pages-fixture run with the receipts present would re-vouch them; that is a
   fresh unit, not this issue's remainder.
3. Carried forward from the #564 unit's page (its PR #570 merged at 8242b125):
   - The login-button contrast finding, with its measurement: white on the
     ticket's #a7c7e7 is 1.75:1, below WCAG AA's 4.5:1. The ticket's words are
     the spec until someone says otherwise, and nobody has; the darker #4a7aa7
     (4.53:1, passes AA) is recorded in D-0119 as the auditable flip. Its
     premise still holds: `internal/web/static/app.css` has not moved since
     a8adf959 (measured at this head).
   - #539's boot-console observation: a person with PVE web credentials looks at
     a hung fresh clone's boot screen and records why early boot stalls. #539
     closed 2026-12-13 (measured); whether the observation was answered on close
     is not readable from this box -- reopen it there if it was not.
   - #529's last acceptance criterion is a manual run: on the Wayland seat that
     printed `INCONCLUSIVE: it locked and confirmed…`, the same run must now
     print the failure, with the `NOT CONFIRMED after 48s` line still present
     below it. (#529's PR #534 merged at 361ed241; the manual run is the open
     half.)

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on the pull
  request, a human merges. Merging is denied to a tick.
- Clone 103 is destroyed and verified; do not look for it. A re-take of anything
  else provisions fresh under D-0129's route -- the census wall is why this unit
  existed, and stubbing a census is the invention #302/#294 name, forbidden.
- `testing/farm/runs/` transcripts are secret-class -- they name a host, a vmid,
  and a console ticket's one-shot password: gitignored, never committed (#539).
- The census check refuses a capture whose live count does not equal the frame's
  declared one. Do not stub the census.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.