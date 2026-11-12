# Next work for the factory on this branch

- Nothing queued by this unit. `#310` is answered by pull request #312, and the ask on #307 is
  already held by the queue's own poke, so the only action left on this branch is the supervisor's:
  read `reviewDecision`, mergeability and every check from the API and merge if they all still say
  yes. Nothing here merges it, and no reviewer request was filed from this branch.
- One finding is left for a separate unit and is named on both artifacts rather than widened into
  this one: the comment on the review denial in `.opencode/opencode.jsonc` cites `D-0013` for the
  keying of the deny table, where the entry that keys it under `bash` is `H-0013`
  (`factory/DECISIONS.md:274`), and `DECISIONS.md`'s own head records that `D-0013` was minted
  twice -- so that citation points at two candidates and neither is the one meant. A citation pass
  over the `D-`/`H-` references in that file is its own unit's work; this branch corrected only the
  citation it could prove wrong today (`D-0010` to `H-0010`, in `.opencode/skills/factory/SKILL.md`).
- **`main` is red, and it is not this branch's doing.** CI push run `43140612253` on `5be86e5` -- the
  merge of #314, still the tip -- failed its `verify` job at 02:32:40Z while `shellcheck`,
  `mutation sets` and both `packages` jobs passed, and #314's own branch run was green: the red is in
  the merge result, a tree no run checked before it landed. This branch's run `43147284060` on
  `e41ce80` is green on all five checks on top of that same base, and `make verify` here ended
  `verify: OK` twice, which leaves runner host state or something this diff carries. The failing
  leg's log is unreadable from a tick (`gh run view --log-failed` answers zero bytes, `gh api` is
  denied), so it is filed as #319 with the reproduction. Read that before merging anything onto
  `main`, #312 included -- every other queue row still reads green over a broken trunk.
  - Re-read 12 Nov at the merge carrying `H-0144`, and the sentence above is the one that moved:
    `main`'s tip is now `131b180` (the merge of #316) and `gh run list --branch main` answers `success`
    for its push run `43152169732`, completed 04:02:45Z. So the trunk is green and `5be86e5` was the tip
    when the red was written. What #319 is still owed is the half a green run cannot answer -- why a
    merge result reached `main` with no run over it before it landed -- and the ticket stays open on that
    argument, not on a red tick. Quote the run id either way; this line has now been true twice.
- The line-number hazard this branch's own merge created is filed as #318 with its census (272
  citations across the two logs, the two this merge moved, one that has pointed past end-of-file for
  months). Fixing the class changes what a governing document requires of an entry, so it is a unit's
  work with a chosen option, not something to slip in beside a conflict resolution.
  - Grown by this branch's second merge on 12 Nov, by the same read: the six entries that merge joins
    carry 36 `path:NNN` coordinates between them, 23 still hold on the merged tree and 13 do not. Eleven
    of the thirteen are inside `H-0139`'s dated bullet and six of those quote the literal `needs-human`
    that `H-0140` retired out of five files, so there is no successor line to re-point them at -- which
    is the case a checker has to survive and a rewrite cannot. The full table is in `H-0144` and in the
    two dated bullets it appended, entry by entry, with the cause named per entry.
- This branch's third merge on 12 Nov (`H-0147`) hit a conflict this file has not recorded before: not
  the log's append anchor but `factory/next-decision-id.sh` itself, because `H-0146` (this branch) and
  `H-0134`/`H-0137` (`main`) both rewrote what the allocator prints after the union read. Resolved as
  both verdicts on the one two-maxima read, with the log spliced in id order and nothing renumbered;
  all seven of the suite's plants against that script still fire, which is the proof the merge writes
  into its entry. Nothing about the resolution is queued -- it is delivered with the merge.
  - One finding is left for a separate unit and is named here rather than widened into that merge: no
    leg pins the two stderr markers COEXISTING on one fixture. The attribution legs grep
    `^next-decision-id: PENDING ` and the reach legs grep `REFRESH`, each against its own fixture, so
    an edit that let one note suppress the other would leave every leg today green -- and `H-0147`'s
    tree is the first where both can fire in one run. A control that plants one marker killing the
    other belongs in `factory/selftest.sh`, and a behaviour change buried inside a conflict resolution
    is unreadable in review, which is the reason `H-0145` gives for the same refusal. No issue covers
    it: `#318` is the citation checker, a different unit and a different file.
  - The census `#318`'s row grows again, same read as `H-0144`'s nested bullet and attributed per
    parent: 297 citations across the 191 entries in both logs, 56 no longer landing on the line their
    own parent had -- 39 uniquely re-pointable, 14 whose text now occurs 4, 8, 13 or 465 times, 3 on a
    parent line that is blank in the merged file. The six entries this merge brings contribute 12 of
    the 56, and two of those are `H-0146`'s pointers qualified "at `131b180`", which the throwaway
    instrument charged as drift: reading a commit qualifier is a rule a shipped checker has to get
    right and a `/tmp` script does not. The full table is in `H-0147`.
