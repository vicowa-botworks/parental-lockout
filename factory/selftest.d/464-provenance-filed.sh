# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034,SC2154,SC2317
# every predicate below is reached only through the dpn_leg calls at the bottom
# (SC2317 is disabled at the top of this file: shellcheck cannot see a sourced caller)
#
# ------------------------------------------------------------------ #464: the provenance journal answers per-entry paths
#
# The end-of-tick pass numbers provenance per LOG, and since #381 a log is a pair: the monolith
# and its filed directory. Before #464 the pass read only the monolith, so a filed entry with no
# journalled allocation -- the exact shape #345 made `DECISION-ID-UNEARNED` to catch -- walked
# past the comparison unseen: the silent half of the collision #381 was traded for a loud one,
# caught by nothing. These legs pin the pass over the pair: a hand-numbered filed entry is called
# UNEARNED and its verdict names the FILE (`log=DECISIONS/D-0009.md`, not the drawer); a journalled
# answer that carries the `path=` token earns the filed entry it allocated; trunk's filed entries
# are nobody's claim; an entry written but not committed is still held; the #427 baseline exempts
# inherited FILED ids through the snapshot's `DECISIONS` key; and a legacy journal line without
# the token still earns, because journals are append-only history written by older code.
#
# dpn_leg, dpn_mut, dpn_repo, dpn_prove come from `factory/selftest.sh`; the snapshot wrapper
# below is `dpn_prove`'s env contract, aimed at the function the dispatch runs at TICK-START.
pf_err() { sed 's/^/              /' "$1" >&2; }
pf_snap() { # <common.sh> <unit> <tree> <logdir> <statedir>
	local common=$1 unit=$2 tree=$3 logdir=$4 statedir=$5
	(
		set -eu
		# shellcheck source=./common.sh
		# shellcheck disable=SC1090,SC1091
		. "$common"
		FACTORY_DIR=$statedir FACTORY_LOG=$logdir FACTORY_LEDGER=$statedir/ledger \
			FACTORY_RUN=$statedir/run DRY_RUN=0 \
			FACTORY_REPO=example/repo FACTORY_OWNER=example FACTORY_NAME=repo \
			factory_decision_provenance_snapshot "$unit" "$tree"
	)
}

# The unearned-filed fixture, once for the verdict legs that read only the journal:
# a committed filed entry at `DECISIONS/D-0009.md`, journalled nowhere.
pf_e_dir=$work/pf-e
if ! dpn_repo "$pf_e_dir" issue-pf; then
	pos_say 'fixture pf-e could not be built; the filed verdict legs read a tree that does not exist'
fi
if ! (
	set -eu
	mkdir -p "$pf_e_dir/unit/DECISIONS"
	printf '## D-0009 · a filed entry taken by eye\nbody\n' >"$pf_e_dir/unit/DECISIONS/D-0009.md"
	git -C "$pf_e_dir/unit" add -A
	git -C "$pf_e_dir/unit" commit -qm 'fixture: one filed entry nobody allocated'
); then
	pos_say "fixture pf-e's filed entry could not be committed; the legs read nothing"
fi
mkdir -p -- "$pf_e_dir/log"
dpn_prove "$HERE/common.sh" unclaimed:pf-e issue-pf "$pf_e_dir/unit" "$pf_e_dir/log" "$pf_e_dir/state" \
	>"$work/pf-e.out" 2>&1 ||
	pos_say 'the shipped comparison exited non-zero over a filed entry (it returns 0 by contract); see '"$work"'/pf-e.out'

pf_unearned_filed() {
	local j=$pf_e_dir/log/supervisor.log
	grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$j" || {
		printf '            a filed entry with no journalled allocation went UNSEEN: that is the\n' >&2
		printf '            silent half of the #381 collision -- two units hand-number\n' >&2
		printf '            `DECISIONS/D-0009.md`, both merge, and the pass whose whole job is\n' >&2
		printf '            failing that shape read only the monolith and said nothing.\n' >&2
		pf_err "$j"
		return 1
	}
	grep -qF -- 'log=DECISIONS/D-0009.md' "$j" || {
		printf '            it called D-0009 unearned but named the wrong place; the line says:\n' >&2
		pf_err "$j"
		printf '            #464 is provenance per ENTRY: an operator reading `log=DECISIONS.md`\n' >&2
		printf '            for a heading that lives in a filed file goes looking in the wrong\n' >&2
		printf '            file and finds nothing wrong there.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'a hand-numbered filed entry is UNEARNED, naming its file' 'log=DECISIONS/D-0009.md on the verdict line' \
	pf_unearned_filed

# (control) one line replaces `dir_of` with a path that exists nowhere: both filed arms go dark
# while every monolith read stands. The ok above must collapse with this plant, or it was
# measuring the monolith all along.
pf_dark_control() {
	local m=$work/pf-mut-common.sh j=$work/pf-dark
	rm -rf "$j"
	dpn_mut "$HERE/common.sh" 'dir_of=$(decision_dir_of "$rel")' \
		'	dir_of=pf-no-such-dir' "$m" || return 1
	mkdir -p "$j/log"
	dpn_prove "$m" unclaimed:pfd issue-pf "$pf_e_dir/unit" "$j/log" "$j/state" \
		>"$j/prove.out" 2>&1 || {
		printf '            the mutant pass exited non-zero; see %s\n' "$j/prove.out" >&2
		return 1
	}
	if grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$j/log/supervisor.log" 2>/dev/null; then
		printf '            the UNEARNED verdict survived the filed arms being dark -- so the ok\n' >&2
		printf '            about filed provenance above is not decided by them, and this whole\n' >&2
		printf '            file is certifying a read that does not exist.\n' >&2
		pf_err "$j/log/supervisor.log"
		return 1
	fi
	return 0
}
dpn_leg '(control) the verdict dies with the filed arm' 'planting dir_of dark removes the UNEARNED line entirely' \
	pf_dark_control

# (control) the slip this repair shipped and caught mid-build: `decision_dir_of` root arm aiming
# at `DECISIONS.md/DECISIONS`, a path that exists nowhere, every existence test failing quietly,
# the filed half silently never read. Same fixture, same demand as above, planted one function
# away -- because the two slips have the same symptom and only separate legs keep both honest.
pf_root_slip_control() {
	local m=$work/pf-mut-root.sh j=$work/pf-slip
	rm -rf "$j"
	dpn_mut "$HERE/common.sh" "	DECISIONS.md) printf 'DECISIONS\\n' ;;" \
		"	DECISIONS.md) printf 'DECISIONS.md/DECISIONS\\n' ;;" "$m" || return 1
	mkdir -p "$j/log"
	dpn_prove "$m" unclaimed:pfs issue-pf "$pf_e_dir/unit" "$j/log" "$j/state" \
		>"$j/prove.out" 2>&1 || {
		printf '            the mutant pass exited non-zero; see %s\n' "$j/prove.out" >&2
		return 1
	}
	if grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$j/log/supervisor.log" 2>/dev/null; then
		printf '            the verdict survived the root pairing being slipped, so the ok\n' >&2
		printf '            above does not depend on the root half pairing at all -- and the\n' >&2
		printf '            slip it plants is one this repair shipped and caught by hand.\n' >&2
		return 1
	fi
	return 0
}
dpn_leg '(control) the root pairing is what carries the verdict' 'the mid-build slip spelling removes the UNEARNED line' \
	pf_root_slip_control

# A journalled answer with the allocator's `path=` token earns the filed entry it reserved.
pf_earned_filed() {
	local d=$work/pf-got j
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-got could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		mkdir -p "$d/unit/DECISIONS"
		printf '## D-0009 · a filed entry the allocator handed out\nbody\n' >"$d/unit/DECISIONS/D-0009.md"
		git -C "$d/unit" add -A
		git -C "$d/unit" commit -qm 'fixture: filed entry with a journalled allocation'
	) || {
		printf '            fixture entries could not be committed.\n' >&2
		return 1
	}
	mkdir -p "$d/log"
	printf '2026-11-21T00:00:00Z DECISION-ID D-0009 unit=unclaimed:pf-got branch=issue-pf (allocator, DECISIONS, path=DECISIONS/D-0009.md, REFRESH 1s union)\n' \
		>>"$d/log/supervisor.log" || return 1
	dpn_prove "$HERE/common.sh" unclaimed:pf-got issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	j=$d/log/supervisor.log
	grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$j" && {
		printf '            a filed entry with a journalled allocation was called UNEARNED;\n' >&2
		printf '            the pass and the writer disagree about the line shape again, and this\n' >&2
		printf '            time the false alarm burns the unit that did everything right:\n' >&2
		pf_err "$j"
		return 1
	}
	return 0
}
dpn_leg 'a journalled path= line earns its filed entry' 'no UNEARNED line for an allocation the journal carries' \
	pf_earned_filed

# Back-compat: the token arrived with #464; every journal written before it lacks `path=`, and an
# append-only journal is history another build authored. Positional fields are what both readers
# key on, and a legacy line still earns -- otherwise the upgrade re-alarms every earned filed
# entry a long-lived branch accumulated.
pf_legacy_line() {
	local d=$work/pf-leg j
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-leg could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		mkdir -p "$d/unit/DECISIONS"
		printf '## D-0009 · a filed entry allocated by pre-#464 code\nbody\n' >"$d/unit/DECISIONS/D-0009.md"
		git -C "$d/unit" add -A
		git -C "$d/unit" commit -qm 'fixture: filed entry, legacy journal line'
	) || {
		printf '            fixture entries could not be committed.\n' >&2
		return 1
	}
	mkdir -p "$d/log"
	printf '2026-11-20T00:00:00Z DECISION-ID D-0009 unit=unclaimed:pf-leg branch=issue-pf (allocator, DECISIONS.md, REFRESH 1s union)\n' \
		>>"$d/log/supervisor.log" || return 1
	dpn_prove "$HERE/common.sh" unclaimed:pf-leg issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$d/log/supervisor.log" && {
		printf '            the pass refused to honour a journal line without the new token.\n' >&2
		printf '            Journals outlive code: the shape they were written in stays valid.\n' >&2
		pf_err "$d/log/supervisor.log"
		return 1
	}
	return 0
}
dpn_leg 'a pre-#464 journal line still earns' 'the positional fields alone certify the filed entry' \
	pf_legacy_line

# Trunk's filed entries are not the unit's claims: an entry the branch MERGED in must not surface
# as unearned the way a trunk monolith heading does not.
pf_trunk_filed() {
	local d=$work/pf-trunk
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-trunk could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		mkdir -p "$d/main/DECISIONS"
		printf '## D-0005 · a filed entry that reached trunk\nbody\n' >"$d/main/DECISIONS/D-0005.md"
		git -C "$d/main" add -A
		git -C "$d/main" commit -qm 'fixture: filed entry on trunk'
		git -C "$d/main" push -q origin main
		git -C "$d/unit" fetch -q origin
		git -C "$d/unit" merge -q -m 'fixture: sync' origin/main
	) || {
		printf '            the trunk filed fixture could not be built.\n' >&2
		return 1
	}
	mkdir -p "$d/log"
	dpn_prove "$HERE/common.sh" unclaimed:pf-t issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	grep -qF -- 'D-0005' "$d/log/supervisor.log" && {
		printf '            the pass reported an id trunk itself carries (it said so above);\n' >&2
		printf '            the trunk read grew a filed half and this verdict did not notice.\n' >&2
		pf_err "$d/log/supervisor.log"
		return 1
	}
	return 0
}
dpn_leg "trunk's filed entries are nobody's claim" 'nothing reported for a filed heading merged from main' \
	pf_trunk_filed

# The killed-before-commit shape (#345's own reason for reading the worktree), filed edition: the
# entry exists on disk and nowhere in HEAD, and it is exactly the shape whose provenance nobody
# will ever be asked about if the filed inventory reads commits only.
pf_uncommitted() {
	local d=$work/pf-uncom
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-uncom could not be built.\n' >&2
		return 1
	}
	mkdir -p "$d/unit/DECISIONS" || return 1
	printf '## D-0008 · filed and never committed\nbody\n' >"$d/unit/DECISIONS/D-0008.md" || return 1
	mkdir -p "$d/log"
	dpn_prove "$HERE/common.sh" unclaimed:pf-u issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	grep -qF -- 'DECISION-ID-UNEARNED D-0008' "$d/log/supervisor.log" &&
		grep -qF -- 'log=DECISIONS/D-0008.md' "$d/log/supervisor.log" || {
		printf '            the uncommitted filed entry was not reported with its path; journal:\n' >&2
		pf_err "$d/log/supervisor.log"
		return 1
	}
	return 0
}
dpn_leg 'a filed entry not yet committed is still held' 'UNEARNED D-0008 with log=DECISIONS/D-0008.md' \
	pf_uncommitted

# The #427 baseline, filed edition: an inherited filed entry is on the branch at TICK-START, no
# allocation line could exist for it, and the snapshot's `DECISIONS` key is what says so. Without
# it every long branch re-alarms its filed backlog each tick -- the #427 wave, one file at a time.
pf_baseline() {
	local d=$work/pf-base j
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-base could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		mkdir -p "$d/unit/DECISIONS"
		printf '## D-0007 · a filed entry predating this tick\nbody\n' >"$d/unit/DECISIONS/D-0007.md"
		git -C "$d/unit" add -A
		git -C "$d/unit" commit -qm 'fixture: filed entry inherited at TICK-START'
	) || {
		printf '            fixture entries could not be committed.\n' >&2
		return 1
	}
	mkdir -p "$d/log" "$d/state"
	pf_snap "$HERE/common.sh" unclaimed:pf-b "$d/unit" "$d/log" "$d/state" \
		>"$d/snap.out" 2>&1 || {
		printf '            the shipped snapshot exited non-zero; see %s\n' "$d/snap.out" >&2
		return 1
	}
	# the inventory itself, not just the verdict: the snapshot must have SEEN the filed key, or
	# the exemption below passes by the accident of an empty baseline matching nothing.
	grep -qF -- 'DECISIONS D-0007' "$d/state/run/provenance/unclaimed:pf-b.headings" || {
		printf '            the TICK-START inventory holds no `DECISIONS D-0007` row: the filed\n' >&2
		printf '            half of the pair is missing from the baseline, so the exemption\n' >&2
		printf '            below could only pass by accident and the next tick re-alarms.\n' >&2
		pf_err "$d/state/run/provenance/unclaimed:pf-b.headings"
		return 1
	}
	dpn_prove "$HERE/common.sh" unclaimed:pf-b issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	j=$d/log/supervisor.log
	grep -qF -- 'DECISION-ID-UNEARNED D-0007' "$j" && {
		printf '            a filed heading present at TICK-START was called UNEARNED: that is\n' >&2
		printf '            the #427 wave re-authored one file per entry.\n' >&2
		pf_err "$j"
		return 1
	}
	grep -qF -- 'DECISION-ID-UNJOURNALABLE 1 ' "$j" && grep -qF -- 'log=DECISIONS ' "$j" || {
		printf '            the inherited filed entry was not reported once as UNJOURNALABLE\n' >&2
		printf '            naming the directory; the journal says:\n' >&2
		pf_err "$j"
		return 1
	}
	return 0
}
dpn_leg 'the baseline exempts inherited filed ids' 'UNJOURNALABLE naming log=DECISIONS, never UNEARNED' \
	pf_baseline

# The phase-3 tripwire, planted deliberately: today a monolith `origin/main` cannot read is the
# UNCHECKED refusal, filed half included -- the monolith is the pair's existence anchor. When
# trunk ever files the last entry away and deletes the monolith, this leg goes red on a leg named
# for exactly that question, and the day the layout ends gets asked instead of a pass reading
# every filed id as branch-new. The assertion is of TODAY'S verdict; change it with the layout,
# on purpose, not by the accident of a suite nobody re-reads.
pf_mono_dark_tripwire() {
	local d=$work/pf-trip j
	dpn_repo "$d" issue-pf || {
		printf '            fixture pf-trip could not be built.\n' >&2
		return 1
	}
	(
		set -eu
		mkdir -p "$d/main/DECISIONS"
		printf '## D-0009 · the last entry, filed on trunk\nbody\n' >"$d/main/DECISIONS/D-0009.md"
		git -C "$d/main" rm -q DECISIONS.md
		git -C "$d/main" add -A
		git -C "$d/main" commit -qm 'fixture: trunk filed its monolith away (phase 3 shape)'
		git -C "$d/main" push -q origin main
		git -C "$d/unit" fetch -q origin
		git -C "$d/unit" merge -q -m 'fixture: sync onto a filed-only trunk' origin/main
	) || {
		printf '            the filed-only trunk fixture could not be built.\n' >&2
		return 1
	}
	mkdir -p "$d/log"
	dpn_prove "$HERE/common.sh" unclaimed:pf-3 issue-pf "$d/unit" "$d/log" "$d/state" \
		>"$d/prove.out" 2>&1 || {
		printf '            the pass exited non-zero; see %s\n' "$d/prove.out" >&2
		return 1
	}
	j=$d/log/supervisor.log
	grep -qF -- 'DECISION-ID-UNCHECKED' "$j" && grep -qF -- 'no readable DECISIONS.md' "$j" || {
		printf '            the pass did NOT answer UNCHECKED for a trunk with no monolith --\n' >&2
		printf '            either the anchor moved (then re-read this leg and re-aim it with the\n' >&2
		printf '            layout, deliberately) or the comparison grew a silent mode again:\n' >&2
		pf_err "$j"
		return 1
	}
	grep -qF -- 'DECISION-ID-UNEARNED D-0009' "$j" && {
		printf '            worse than UNCHECKED: trunk filed D-0009 and the pass called trunk\n' >&2
		printf '            history a branch claim. The anchor is load-bearing exactly here:\n' >&2
		pf_err "$j"
		return 1
	}
	return 0
}
dpn_leg 'monolith-dark-on-trunk is UNCHECKED, by design, today' 'the refusal named, and no filed trunk heading re-judged as new' \
	pf_mono_dark_tripwire
