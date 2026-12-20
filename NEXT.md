# NEXT — issue-583 unit: the census-walled two frames re-shot on the test-farm route

State at push: branch `issue-583`, cut from `origin/main`-stacked head `9c7197f9` —
the issue-581 head PR #584 carries (human-approved, unmerged). This unit is
stacked on it: merge #584 first, then this one; until then this PR's diff also
shows #584's commits, which is the stack, not new work. The re-take needed
#584's head because `3774093d` (on that stack) moved `internal/web/static/app.css`,
a source of both pages — the red #583 measured is the red this unit clears.

## What this unit shipped

- The D-0130 route, end to end, on bottestfarm: clone of template 9001 as vmid
  101 (`capture-583`, pool `testlab`, tag `farm-harness`), healthy boot with the
  agent answering in 13 s (#555's hang did not strike). The tree cloned in-guest
  from the public repo at `issue-583` (`9c7197f9`); the host-built static binary
  (`CGO_ENABLED=0`, sha256 `d38cfdc3…`) staged in 75 × 60 KB `input-data` chunks
  over the agent exec channel — D-0129's measured transport, since binary payloads
  over `input-data` corrupt (#1773); Chrome 159 apt-installed in-guest from
  dl.google.com (the guest has outbound network); decoded bytes sha256-verified
  against the host build before anything ran.
- The session side per #1653/#1771: `getty@tty2` autologin override written as a
  quoted heredoc (the `%I` unit spec must survive verbatim), and a one-shot hook
  in kid's login profile that ran both POST fixtures as `kid` under the real
  loginctl census: 2 lockable sessions (tty1 wayland + tty2 getty), both drivers
  FITS at 360 px (`lock.png` 141813 bytes, `testlock.png` 102376 bytes), receipts
  and fixture envs written beside them in-guest. The hook script and its
  `.session-done` marker are guest-local throwaway state; nothing of them is
  committed.
- Retrieval over `agent/file-read`, byte-exact: all six artifacts sha256-verified
  against the guest's own `capture-sha256.txt` before leaving the VM.
- `docs/screenshots/360/`: the two stale frames replaced; the union record (#1595
  shape) ran all four fixture envs — pages, pages-noprof, lock, testlock — over
  all nine shots, so every frame in the directory now carries a receipt-backed
  `photographed` block and the manifest is `capture-manifest/2` throughout;
  `python3 testing/capture/manifest.py check` green at this head (9 photographs
  current, 9 of 9 stating conditions). The two `carried_from` sentences on
  lock/testlock are gone with the carry.
- Teardown per the farm harness rule: the clone destroyed with `purge=1`, residue
  verified — vmid absent from cluster resources, no `vm-101*` volumes on
  local-lvm, pool membership back to {100, 9000, 9001}, `cluster/nextid` unmoved
  at 101.

## What is still owed

- Merge order: #584 (approved) first, then this PR. Merging this one first is
  also sound — GitHub recomputes the diff against the new main and #584 becomes
  empty — but #584 carries the review history, so it should be the one that lands.
- The scrollbar cost D-0141 records is measured and parked, not fixed: a ceiling
  on username length would retire it, and the ticket did not ask for one. If the
  operator ever sees a scrollbar on /users or /audit, that entry is the pointer.
- The factory host still cannot shoot these two frames itself (its logind
  sessions are all tty/unspecified; the locker rule accepts ksmserver on X11 or
  kwin_wayland — `internal/platform/locker.go`), so any future re-take of the
  census-walled pair goes through the same route this unit ran. The run's shape
  is in this page above; nothing about it is host-local.