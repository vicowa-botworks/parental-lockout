# NEXT — #572 / issue-572 unit (D-0129)

State at push: branch `issue-572`, pull request #573. The lane's first tick landed
the route decision (D-0129: the re-take runs over the guest-agent exec channel,
measured reachable with the opencode@pve token) plus the provisioning it needs.
This tick answers hermesvicowa's review of that entry (PRR_kwDOVGEN4c8AAAABe1a8IQ
at d93e08b): the dangling `#1070` citation re-points at `#539` -- the reference
the gitignore rule's own comment names ("Farm harness runs (#539)") -- the
orphaned `CAPTURE_TARGET` parenthetical merges into one clause, and the entry
file gains its end-of-file newline. No decision moves; `Checkpoint: 8242b125`
stands. Gate verdicts and the post-push review state ride the pull-request body
and the tick's hand-off, never this file.

## What this branch ships

- `DECISIONS/D-0129.md` -- the route decision for #572's re-take with its
  measurements (the exec channel is reachable, root, bidirectional; ~85KB/s
  effective) and what lost, plus this tick's review fixes (77e2574a).
- Clone 103 of template plock-kde-tmpl, provisioned to the declared census: user
  kid holds two lockable sessions (wayland/tty1 + tty2 through a `getty@tty2`
  autologin override), the count both carried manifest entries declare
  (`sessions: "2"`). Measured alive this tick -- GET
  `/nodes/bottestfarm/qemu/103/status/current` answers status running, guest
  agent up, tag `farm-harness`. Clones 101 and 102 -- earlier ticks' residue --
  are destroyed with `purge=1`, zero residue verified by the harness.
- The re-take itself is not on this branch yet: the frames are not re-shot. The
  PR carries the decision and the provisioning, as its body says.

## What is still owed (all of it, none silent)

1. The re-take, which continues on this branch: transfer this host's Chrome over
   the exec channel (serial ~1.9s per 60KB round trip; retry the intermittent
   `permission.rejected` windows), run `testing/capture/fixture.sh` as kid so
   `CAPTURE_TARGET` resolves to the session's user, retrieve the PNGs, and
   re-record the manifest under the union-record rule -- `manifest.py record`
   takes one `--fixture-env` per fixture photographed into the dir, so a
   multi-fixture committed set dates every frame from both fixtures' receipts.
   Then destroy clone 103: the entry's destroy condition is the tick that lands
   or abandons the re-take, and the entry is the only durable thing marking 103
   an asset, so keep this branch and 103's life coupled.
2. Re-review of PR #573: the review stands `CHANGES_REQUESTED` at d93e08b until
   hermesvicowa re-reviews the pushed fix (77e2574a). Nobody has been re-asked
   -- requesting the review is the supervisor's path, not a tick's.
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
- Clone 103 is an asset, not residue: D-0129 names it the in-progress capture
  machine. Destroy it only when the re-take lands or is abandoned; destroy with
  `purge=1` and verify zero residue (vmid absent from resources, no `vm-<id>*`
  volumes on local-lvm, pool membership restored, `cluster/nextid` back where it
  was).
- `testing/farm/runs/` transcripts are secret-class -- they name a host, a vmid,
  and a console ticket's one-shot password: gitignored, never committed (#539).
- The census check refuses a capture whose live count does not equal the frame's
  declared one. Do not stub the census: a stubbed census is the invention
  #302/#294 name, forbidden by #572's hard rules and recorded as lost in
  D-0129.
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.