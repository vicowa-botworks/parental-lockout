# issue-596 -- the re-shoot D-0182 promised is in the tree, and the census pair is the only red left

Written by the `checks_failing:608` unit at head `44affacd`, on top of the `ccaa0ebe`
merge, executing the re-shoot D-0182's What lost arm named and repairing the Chose
transcription the reviewer at `ccaa0eb` refused. The previous wave's hand-off is this
file's revision at `6c601b45`; the ones before it are in git history.

## What this wave did

- **The re-shoot at the merge head, measured.** Both page fixtures ran from this tree
  after `go build -o plock ./cmd/plock`: pages 6/6 and pages-noprof 1/1, every page
  fitting at 360 px and at 1024 px; the settings needle reads `forms=4 fields=15
  groups=5` at 360x4027 under the sticky masthead. One union record at head `ccaa0eb`
  re-dates the seven receipt-backed frames with `photographed.head` = the merge head
  (#2497: no history rewrite after the record, so the receipt chain stays reachable).
- **Pixel truth per frame, dimensions unchanged on every one.** Six moved under the
  shell's composite layer -- audit `be4d04eb`->`5501d167`, dashboard `fdfca62a`->`3b957b90`,
  profiles `086f6526`->`4988b8b8`, profiles-refused `6450a4f5`->`d852a926`, settings
  `57bfac32`->`f17c25f6`, users `09e809f8`->`51b481a0` -- and `users-no-profiles` came
  back byte-identical (`1a82b349`) with this run's receipt re-dating it anyway. The
  census pair keeps its bytes (`lock.png` `b8a35f80`, `testlock.png` `936f6c1b`) and
  the carried row shape: unnamed, `sources_rev` `9e5f77fc`, `carried_from` this head.
  That is the record code's carry arm, not a dropped receipt -- the #614 farm receipt
  vouched for a head this merge superseded.
- **`manifest.py check` reports exactly 2 problems** -- the census pair, and nothing
  else. The reviewer's second blocker (nine stale frames) is gone: the seven
  receipt-backed frames are up to date at this commit, so the PR body's "red on
  exactly those two rows" is true again.
- **D-0182's Chose re-aimed at the recorded option verbatim.** The reviewer's first
  blocker: the line carried an expansion of the third option, which
  `scripts/check-decisions.py` refuses ("not among the recorded options"). Options are
  the record of what was considered and are not edited to match the choice; the
  expansion lives in Why. `python3 scripts/check-decisions.py` now exits 0 (157
  entries), and `--citations` reads 353 citations with 0 unopenable, 0 moved-or-gone,
  POINTER_DEBT holding at 191.
- **The gate, measured at this head.** `make verify` runs green through every clause
  before `==> screenshot manifest` and halts there with exactly the two census
  problems; the post-manifest clauses -- capture manifest attack suite, empty-selection
  refusals across all three attack suites, e2e verdict self-test, fixture window guard,
  go vet, go build, go test -race, version stamp, dependencies, cross-builds,
  decision-log union contract -- were measured green separately, all eleven of them.

## What is still owed

- **The census pair cannot be re-shot on this host.** The locker rule accepts ksmserver
  on X11 or kwin_wayland and the host's logind sessions are all tty/unspecified
  (#2037). The re-take is #603's farm route (D-0130): clone 9001 on bottestfarm, run
  the lock/testlock drivers in-guest as kid under the real loginctl census, retrieve
  over the agent channel byte-exact, record with real receipts, purge=1 and
  residue-verified destroy. Until it lands, `manifest.py check` stays red on exactly
  those two rows and `make verify` halts at `==> screenshot manifest`.
- **Review of #608.** Both blockers the reviewer filed at `ccaa0eb` are addressed by
  this wave's two commits (`a6669dca` the re-shoot, `44affacd` the Chose re-aim). The
  reviewDecision reads CHANGES_REQUESTED until a human reviews again; dismissing a
  review or re-poking the reviewer is the supervisor's path, not a unit's.
- **Merge order of the open neighbours** (#604 and the rest) is the supervisor's call,
  not this branch's.

## Constraints a stranger would break

- **Do not rewrite history after the record.** The receipts' head `ccaa0eb` must stay
  reachable: an amend or rebase over it orphans the receipt chain and the drift arm
  refuses the very frames this record re-dated (#2497, measured on #605). Refine
  anything in a separate commit on top.
- **Never hand-edit a manifest row's rev.** A rev without a real receipt is the
  invention (#301/#294, #1716); the only honest date is a re-capture and a re-record.
- **The run receipts live in gitignored `testing/capture/runs/`** -- they are evidence
  for this host's record and are never committed (#1595).
