# issue-596 -- the settings re-shoot D-0177 named is done, and the census pair is the only red left

Written by the `checks_failing:608` unit at head `6c601b45`, on top of the
`8af1f65` merge, executing the re-shoot D-0177's Chose deferred. The previous
wave's hand-offs are in git history (`bf43293b`, `808fe745`).

## What this wave did

- **The settings re-shoot, measured at this merge head.** Both page fixtures ran
  from the tree as it stands here, `go build -o plock ./cmd/plock` first.
  `/settings` renders all three columns the merged page carries -- the
  enforcement pair, the password column, the transport column -- under this
  branch's sticky masthead: the driver's needle reads `forms=4 fields=15
  groups=5`, FITS at 360 px and at 1024 px, and the frame is 360x4050. The old
  committed frame was 360x3922: a different document, so no "only these pixels
  changed" claim is made about it.
- **One union record re-dates the seven receipt-backed frames.** The other six
  came back byte-identical -- git reports only `docs/screenshots/360/settings.png`
  and `docs/screenshots/360/manifest.json` changed -- and each keeps its honest
  `sources_rev` while gaining this run's `photographed` block. The schema stays
  `capture-manifest/2`, and the record ran at head `8af1f65` with no history
  rewrite after it (#2497).
- **`manifest.py check` now reports exactly 2 problems** -- `lock.png` and
  `testlock.png`, the census pair (#2037). The settings drift D-0169 disclosed
  is gone, so the count drops from the 3 PR #608's body quoted at `8af1f65`;
  the pr-comment on #608 supersedes that stale body, which cannot be rewritten
  from this box (#383).

## What is still owed

- **The census pair cannot be re-shot on this host.** No lockable session
  exists here (#2037); the re-take is #603's farm route (D-0130): clone 9001 on
  bottestfarm, run the lock/testlock drivers in-guest as kid, retrieve over the
  agent channel, record with real receipts, purge=1. Until it lands,
  `manifest.py check` stays red on exactly those two rows and `make verify`
  halts at `==> screenshot manifest` with those two problems -- every clause
  before it is green.
- **Review of #608.** The reviewer's CHANGES_REQUESTED, filed against `8af1f65`
  and naming the unexecuted settings re-shoot as the only blocker, is addressed
  by this wave's push. The review row reads DISMISSED after the push and
  `mergeStateStatus` reads BLOCKED until a reviewer is asked again; that re-poke
  is the supervisor's path, not a unit's.
- **Merge order of the open neighbours** (#604 and the rest) is the
  supervisor's call, not this branch's.

## Constraints a stranger would break

- **Do not rewrite history after the record.** The receipts' head `8af1f65`
  must stay reachable: an amend or rebase over it orphans the receipt chain and
  the drift arm refuses the very frames this record re-dated (#2497, measured on
  #605). Refine anything in a separate commit on top.
- **Never hand-edit a manifest row's rev.** A rev without a real receipt is the
  invention (#301/#294, #1716); the only honest date is a re-capture and a
  re-record.
- **The run receipts live in gitignored `testing/capture/runs/`** -- they are
  evidence for this host's record and are never committed (#1595).
