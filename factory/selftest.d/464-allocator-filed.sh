# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034,SC2154,SC2317
# every predicate below is reached only through the dpn_leg calls at the bottom
# (SC2317 is disabled at the top of this file: shellcheck cannot see a sourced caller)
#
# ------------------------------------------------------------------ #464: the allocator answers per-entry paths
#
# #464 is the layout phase the allocator must not be left behind: since phase 1 (#381) a reader
# may file entries as `DECISIONS/<id>.md` beside the monolith, and the shipped allocator refused
# every path that is not named `DECISIONS.md` -- so a filed call died at the name gate, a unit
# told to write `factory/DECISIONS/H-NNNN.md` had no number to write inside it, and a filed
# ceiling was counted by nothing: two units could hold H-0006 and H-0007 and the allocator,
# reading only the monolith's H-0001, happily handed out H-0002 to a third. The legs below pin
# the filed spelling as an addressable log, the pair union (filed entries count against the
# monolith call too -- the collision is across the PAIR, not inside one file), the refusal of a
# concrete entry path (the allocator numbers NEW entries, it never re-answers an existing one),
# the journal's `path=` token, and -- the pair half no allocator test can self-certify -- that the
# shipped provenance reader still parses the journalled line with the token in it.
#
# Every fixture here is a dpn_repo: a bare origin whose `main` carries both monolith logs, plus
# the unit clone. dpn_leg, dpn_mut, dpn_repo and dpn_alloc are the #345/#442 section's primitives
# and are in scope from `factory/selftest.sh`; the runner below is `dpn_alloc_run` with the log
# path promoted to an argument, because every filed leg asks a path the shipped runner cannot name.
af_dir=$work/af
af_err=$af_dir/last-stderr
af_mut=$af_dir/mut-alloc.sh
af_alloc_run() { # <repo> <logdir> <unit|-> <path> [script] -> stdout; stderr at $af_err
	local repo=$1 logdir=$2 unit=$3 path=$4 script=${5:-$dpn_alloc}
	mkdir -p -- "$logdir" || return 1
	if [ "$unit" = '-' ]; then
		( cd -- "$repo" && env -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH \
			FACTORY_LOG="$logdir" bash "$script" "$path" ) 2>"$af_err"
	else
		( cd -- "$repo" && env -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH \
			FACTORY_LOG="$logdir" FACTORY_TICK_UNIT="$unit" \
			FACTORY_TICK_BRANCH=issue-af bash "$script" "$path" ) 2>"$af_err"
	fi
}
# The filed fixture: a dpn_repo whose unit has adopted the filed layout for the harness log --
# one committed entry at `factory/DECISIONS/H-0005.md`, monolith untouched at H-0001. Committed
# on purpose: an allocator that read only the worktree and one that read only HEAD both answer
# here, and the legs below about the PAIR are about what numbers are taken, not about where the
# read looked; the worktree-vs-HEAD split is the provenance file's subject.
af_filed_repo() { # <dir> <branch>
	dpn_repo "$1" "$2" || return 1
	(
		set -eu
		mkdir -p "$1/unit/factory/DECISIONS"
		printf '## H-0005 · a filed entry an earlier unit wrote\nbody\n' \
			>"$1/unit/factory/DECISIONS/H-0005.md"
		git -C "$1/unit" add -A
		git -C "$1/unit" commit -qm 'fixture: one filed entry at H-0005'
	)
}
if ! af_filed_repo "$af_dir" issue-af; then
	pos_say 'fixture af could not be built; the filed allocator legs below read a tree that does not exist'
fi

# (1) the filed directory IS an addressable log: it answers the id past the PAIR's ceiling, not
# past its own -- H-0001 sits in the monolith, so a union that skipped the monolith would answer
# H-0006 here too by accident; leg (2) is the polarity that keeps the pair honest in both halves.
af_filed_dir_answers() {
	local got
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/log1" - factory/DECISIONS) || {
		printf '            the allocator refused a filed directory; its stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	[ "$got" = H-0006 ] || {
		printf '            it answered %s, not H-0006: the pair ceiling is H-0005 (filed) over\n' "$got" >&2
		printf '            H-0001 (monolith), and the answer must be the first id neither holds.\n' >&2
		return 1
	}
	grep -qF -- 'CREATE factory/DECISIONS/H-0006.md' "$af_err" || {
		printf '            it answered the id but never said WHERE the entry goes; the whole\n' >&2
		printf '            point of a filed answer is that the number arrives with its path.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'filed directory answers across the pair' 'H-0006 and a CREATE line naming factory/DECISIONS/H-0006.md' \
	af_filed_dir_answers

# (2) the monolith call counts the filed half: the collision #381 was written about is two units
# appending one file, but a filed H-0005 is the same claim under a different name, and a unit
# told to append to `factory/DECISIONS.md` who is handed H-0002 walks into a duplicate heading
# the phase-1 rename exists to prevent.
af_mono_sees_filed() {
	local got
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/log2" - factory/DECISIONS.md) || {
		printf '            the allocator refused its shipped spelling; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	[ "$got" = H-0006 ] || {
		printf '            the monolith call answered %s while a filed H-0005 sat beside it.\n' "$got" >&2
		printf '            An id is one namespace shared by two spellings; a union that reads\n' >&2
		printf '            only the monolith re-issues filed claims as free numbers.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'the monolith call counts filed entries' 'H-0006, because the filed H-0005 is the same claim spelled elsewhere' \
	af_mono_sees_filed

# (3) the template spelling -- `factory/DECISIONS/<id>.md` with the literal `<id>`, the shape a
# person pastes out of a page design -- is the directory's alias: same union, same answer.
af_template_matches() {
	local got
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/log3" - "factory/DECISIONS/<id>.md") || {
		printf '            the allocator refused the template spelling; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	[ "$got" = H-0006 ] || {
		printf '            the template spelling answered %s where the directory answered H-0006;\n' "$got" >&2
		printf '            two spellings of one log must never split into two numbers.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'the template path is the directory'\''s alias' 'the same H-0006 as the directory call' \
	af_template_matches

# (4) a CONCRETE entry path is a refusal, not a re-answer: the allocator numbers new entries, and
# `factory/DECISIONS/H-0005.md` names one that exists. Silence here is how a unit ends up
# rewriting a committed entry it mistook for its own draft.
af_concrete_refused() {
	local rc=0
	af_alloc_run "$af_dir/unit" "$af_dir/log4" - factory/DECISIONS/H-0005.md >"$af_dir/out4" 2>"$af_err" || rc=$?
	[ "$rc" -ne 0 ] || {
		printf '            it EXITED 0 on a path naming an existing entry and said:\n' >&2
		sed 's/^/              /' "$af_dir/out4" >&2
		return 1
	}
	grep -qF -- 'FILED entry' "$af_err" && grep -qF -- 'ask for the directory' "$af_err" || {
		printf '            it refused without guidance; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		printf '            the unit that typed the concrete path needs to be told the directory\n' >&2
		printf '            is the log; a bare refusal re-creates the dead end this leg replaced.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'a concrete entry path is refused, with the way back' 'non-zero exit naming FILED entry and the directory spelling' \
	af_concrete_refused

# (5) a filed directory nobody has created is a refusal, not a free log: the empty-union guard
# (#320) measured what happens when a wrong path answers H-0001 -- every log in the repository
# already used it. Adoption happens by `git mv`, and the refusal has to say so.
af_absent_dir_refused() {
	local rc=0
	af_alloc_run "$af_dir/unit" "$af_dir/log5" - DECISIONS >/dev/null 2>"$af_err" || rc=$?
	[ "$rc" -ne 0 ] || {
		printf '            it answered for DECISIONS, a directory the fixture never made.\n' >&2
		printf '            A wrong path that answers is the #320 shape: H-0001, already spent.\n' >&2
		return 1
	}
	grep -qF -- 'git mv' "$af_err" || {
		printf '            it refused without naming how the directory arrives; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	return 0
}
dpn_leg 'an unadopted filed directory is refused' 'non-zero exit naming git mv as the adoption that creates it' \
	af_absent_dir_refused

# (6) a filed sibling ref takes its id out of the pool -- the #442 claim rule, filed edition: the
# sibling pushed `factory/DECISIONS/H-0009.md` and pushed the ref, the merge has not landed, and
# the number is already somebody's.
af_sibling_filed() {
	local rc=0
	(
		set -eu
		git -C "$af_dir/unit" push -q -b issue-af origin 2>/dev/null ||
			git -C "$af_dir/unit" push -q origin HEAD:refs/heads/issue-af-sib
	) >"$af_dir/push.out" 2>&1 || {
		printf '            the sibling ref could not be pushed; see %s\n' "$af_dir/push.out" >&2
		return 1
	}
	(
		set -eu
		git -C "$af_dir/main" fetch -q origin
		git -C "$af_dir/main" checkout -qb af-sib origin/main
		mkdir -p "$af_dir/main/factory/DECISIONS"
		printf '## H-0009 · a filed entry on a sibling branch\nbody\n' \
			>"$af_dir/main/factory/DECISIONS/H-0009.md"
		git -C "$af_dir/main" add -A
		git -C "$af_dir/main" commit -qm 'fixture: filed H-0009 on the sibling'
		git -C "$af_dir/main" push -q origin af-sib
		git -C "$af_dir/main" checkout -q main
	) >"$af_dir/sib.out" 2>&1 || {
		printf '            the sibling fixture could not be built; see %s\n' "$af_dir/sib.out" >&2
		return 1
	}
	local got
	# The claim read walks the refs THIS clone holds; a push to origin is invisible here until
	# the clone fetches it, and the allocator is forbidden from fetching (its own leg pins that).
	# The leg is about a ref the unit can see, so the fixture delivers it the way a live tick's
	# periodic fetch would.
	git -C "$af_dir/unit" fetch -q origin || true
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/log6" - factory/DECISIONS.md) || rc=$?
	[ -n "${got:-}" ] || {
		printf '            the allocator refused with the sibling ref live; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	[ "$got" = H-0010 ] || {
		printf '            with a filed H-0009 on a live sibling ref it answered %s.\n' "${got:-?}" >&2
		printf '            The claim read walks every ref; a filed ceiling it skips is an id\n' >&2
		printf '            two units will write, one merge away from each other.\n' >&2
		git -C "$af_dir/main" push -q origin --delete af-sib >/dev/null 2>&1 || true
		return 1
	}
	git -C "$af_dir/main" push -q origin --delete af-sib >/dev/null 2>&1 || true
	# (7) the journalled line for the sibling answer carries `path=` -- the unit's own trail must
	# say which file the entry this id reserves lands in, or the end-of-tick pass can only name
	# the drawer. A unit answer, so the fixture answers it as one.
	local got2
	got2=$(af_alloc_run "$af_dir/unit" "$af_dir/log7" unclaimed:af7 factory/DECISIONS.md) || {
		printf '            the unit call refused; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	grep -qF -- "DECISION-ID $got2 unit=unclaimed:af7" "$af_dir/log7/supervisor.log" &&
		grep -qF -- "path=factory/DECISIONS.md" "$af_dir/log7/supervisor.log" || {
		printf '            the journal line for %s does not name the created path; it says:\n' "$got2" >&2
		sed 's/^/              /' "$af_dir/log7/supervisor.log" >&2
		return 1
	}
	return 0
}
dpn_leg 'a filed sibling ref is spent; its journal names the path' 'H-0010 from the monolith call and a path= token on the DECISION-ID line' \
	af_sibling_filed

# (8) the pair half an allocator test cannot certify by itself: the line this command writes must
# stay parsable by the reader that decides whether a heading was earned. That reader is the awk
# below, copied from `factory_decision_provenance` at this commit -- the leg pins the PAIR, so a
# token inserted before the positional fields would redden here, at the writer, instead of
# turning every earned heading unearned three files away.
af_pair_lockstep() {
	mkdir -p -- "$af_dir/log8" || return 1
	local got
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/log8" unclaimed:af8 factory/DECISIONS.md) || {
		printf '            the journalling run refused; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	local earned
	earned=$(awk -v b=issue-af '$2 == "DECISION-ID" && $5 == "branch=" b {print $3}' \
		"$af_dir/log8/supervisor.log" 2>/dev/null | sort -u | tr '\n' ' ')
	[ "$earned" = "$got " ] || {
		printf '            the shipped earned-set read answers [%s] for a journal whose only\n' "${earned:-empty}" >&2
		printf '            answer was %s; the reader keys $2/$3/$5 positionally and the writer\n' "$got" >&2
		printf '            just changed that line shape -- writer and reader moved apart.\n' >&2
		sed 's/^/              /' "$af_dir/log8/supervisor.log" >&2
		return 1
	}
	return 0
}
dpn_leg 'the path= token keeps the reader parse' 'the earned-set awk of common.sh finds the id in the line the allocator wrote' \
	af_pair_lockstep

# (control) dark filed pair: one line makes `$filed_pair` name nothing, and the filed arms of the
# path gate and the existence check still pass -- only the UNION goes blind. The answer collapses
# from H-0006 to H-0002: the collision #381 exists to prevent, reproduced on command. Every ok
# above about pair counting is decided by this arm; without this control those oks could be
# counting the monolith alone and never saying so.
af_pair_control() {
	local got
	dpn_mut "$dpn_alloc" 'filed_pair=$filed_rel' \
		'	filed_pair=af-no-such-pair' "$af_mut" || return 1
	got=$(af_alloc_run "$af_dir/unit" "$af_dir/logc1" - factory/DECISIONS "$af_mut") || {
		printf '            the mutant refused; stderr:\n' >&2
		sed 's/^/              /' "$af_err" >&2
		return 1
	}
	[ "$got" = H-0002 ] || {
		printf '            with the filed pair dark it answered %s, not H-0002; the ok above\n' "$got" >&2
		printf '            would not move with the arm this control plants dark, so the control\n' >&2
		printf '            measures nothing and the claim it guards is uncertified.\n' >&2
		return 1
	}
	return 0
}
dpn_leg '(control) the filed pair arm is what answers' 'the same fixture collapses to H-0002 with the union read dark' \
	af_pair_control

# (control) the root-pair slip, shipped once during this very repair: `${filed_rel%/DECISIONS}`
# strips a SUFFIX only after a `/`, so `DECISIONS` answered `DECISIONS/DECISIONS.md`, a path that
# exists nowhere, and the monolith half of the root pair read empty while every existence test
# stayed satisfied. The polarity that catches it needs the monolith to hold the PAIR CEILING:
# with the slip the answer drops from D-0008 to D-0003. Reproduced dark here so the root pairing
# shipped in the same commit as the control that pins it.
af_root_control() {
	local d=$work/af-root rc=0
	dpn_repo "$d" issue-root || {
		printf '            the root fixture could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		printf '## D-0007 · the pair ceiling lives in the root monolith\nbody\n' >>"$d/unit/DECISIONS.md"
		mkdir -p "$d/unit/DECISIONS"
		printf '## D-0002 · a filed entry under the root pair\nbody\n' >"$d/unit/DECISIONS/D-0002.md"
		git -C "$d/unit" add -A
		git -C "$d/unit" commit -qm 'fixture: root pair, ceiling in the monolith'
	) || {
		printf '            the root fixture entries could not be committed.\n' >&2
		return 1
	}
	local got
	got=$(af_alloc_run "$d/unit" "$d/log" - DECISIONS) || rc=$?
	[ "${got:-}" = D-0008 ] || {
		printf '            the SHIPPED allocator answered %s for the root pair whose monolith\n' "${got:-refused}" >&2
		printf '            carries D-0007; the shipped answer is the claim, not the mutant.\n' >&2
		return 1
	}
	dpn_mut "$dpn_alloc" '*) mono_pair=${filed_rel%/DECISIONS}/DECISIONS.md ;;' \
		'	*) mono_pair=$filed_rel/DECISIONS.md ;;' "$af_mut" || return 1
	got=$(af_alloc_run "$d/unit" "$d/logm" - DECISIONS "$af_mut") || rc=$?
	[ "${got:-}" = D-0003 ] || {
		printf '            with the root pairing slipped it answered %s, not D-0003; the leg\n' "${got:-?}" >&2
		printf '            above would not move with the slip, so it certifies nothing about it.\n' >&2
		return 1
	}
	return 0
}
dpn_leg '(control) the root pair is joined by the case, not the suffix' 'shipped answers D-0008; the shipped-once slip answers D-0003' \
	af_root_control
