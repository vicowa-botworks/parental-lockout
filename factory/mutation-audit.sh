#!/usr/bin/env bash
# ======================================= factory/mutation-audit.sh (#341, H-0193) ================
#
# Delete a guard the standing-halt legs claim to hold, and name the legs that notice.
#
# `factory/selftest.sh` gained 40 legs about `factory_halt_release` on this branch, and a leg that
# stays green while the code it is about is deleted is not a leg: it is a line in a tally. That is not
# a hypothetical here. The first version of the empty-mirror leg stayed green with the shipped `! -s`
# deleted, because the fixture spelled its rescue `stash <sha>` while the shipped quarantine spells it
# `stash=<sha>`, so the arm under test was unreachable from the fixture no matter what the code did.
# Only the deletion said so. This file keeps that deletion available to the next reader instead of
# leaving it in one agent's /tmp.
#
# It works on copies. The tree it reads is never written: each mutation is applied to a copy of
# `factory/*.sh` inside a scratch git repository, and the copied `selftest.sh` is the real harness with
# all 722 legs -- not an extracted subset, which would need its own copy of `claim_leg` and the `q_gh`
# shim, and would start reporting on a harness that no longer exists the day either one changes.
#
# A leg's identity is its verdict and its label -- characters 1..42 of the printed line, the fixed field
# `claim_leg` puts them in -- and nothing else: the detail after the label carries scratch paths,
# timestamps and byte counts, so two runs of one tree disagree there. Measured on the first full pass,
# which kept the detail and stripped paths by pattern: `no-mid-merge-arm` claimed 20 legs killed and the
# named legs were quarantine legs whose only difference was `mirror=repo-quarantine-T1002` against
# `T100231`. A mutation BITES when a key appears, changes, or disappears; a mutation that changes
# nothing SURVIVES, which is `exit 1` naming it. A row whose `old` no longer matches the copied file is
# MUTATION-STALE and reported apart -- it is not evidence about a guard, it is a row that tests nothing
# and has to be repaired against the current source -- but it refuses the run just the same. That is the
# failure `scripts/check-mutations.py` documents for the Go battery, arriving here the same way: an edit
# to the file, not to this table.
#
# The unmutated copy is run TWICE, and a key that differs between the two refusals stops the audit: the
# whole table is a diff against that baseline, so a harness that cannot repeat itself makes every row
# read as bitten. That is the direction that fails quietly -- a noisy audit can never print SURVIVED.
#
# Cost, measured on this branch: one harness run is 43s, so a full audit is 18 runs (baseline, the
# repeat, 16 mutants), about 13 minutes. It is not in `make verify` for the reason `make mutate` is
# not: a gate that takes a quarter of an hour becomes a gate people skip. Run it after changing
# `factory_halt_release`, `factory_notice_halt`, `factory_halt_addressed`, or the halt block at the top
# of the activation pass in `factory.sh`.
#
#   factory/mutation-audit.sh              # every mutation, then the tally
#   factory/mutation-audit.sh no-bound     # one of them, by name
#   factory/mutation-audit.sh --list       # the names and the claim each row is about
set -euo pipefail
export LC_ALL=C

SRC=${SRC:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}
ROOT=${TMPDIR:-/tmp}/plock-mutation-audit.$$
# The leg whose presence proves the copy reached this section. See the precondition in `main`.
HR_PROBE_LEG='and the release counts itself'
HR_NEVER='if [ "${HR_NEVER-x}" = y ]'

MUT_NAMES=()
MUT_FILES=()
MUT_OLDS=()
MUT_NEWSS=()
MUT_WHYS=()
mut() { # mut <name> <file> <old, matched literally and once> <new> <the claim this row is about>
	MUT_NAMES+=("$1")
	MUT_FILES+=("$2")
	MUT_OLDS+=("$3")
	MUT_NEWSS+=("$4")
	MUT_WHYS+=("$5")
}

# --- factory_halt_release's arms ---------------------------------------------------------------
mut no-mid-merge-arm common.sh \
	'	if [ -e "$gitdir/MERGE_HEAD" ]; then' \
	"	$HR_NEVER && [ -e \"\$gitdir/MERGE_HEAD\" ]; then" \
	'a half-merged index is not clean and nothing here resolves it'
mut no-unmerged-arm common.sh \
	'	if [ -n "$(git -C "$tree" diff --name-only --diff-filter=U 2>/dev/null)" ]; then' \
	"	$HR_NEVER && [ -n \"\$(git -C \"\$tree\" diff --name-only --diff-filter=U 2>/dev/null)\" ]; then" \
	'conflict stages are dirt even when status reads the tree clean'
mut no-provenance-arm common.sh \
	'	tree=$(factory_ledger_get halt tree)
	if [ -z "$unit" ] || [ -z "$tree" ]; then' \
	"	tree=\$(factory_ledger_get halt tree)
	$HR_NEVER; then" \
	'a halt this harness did not write is not this harness to take back'
mut no-marker-changed-arm common.sh \
	'	if [ "$(factory_halt_cause_tree)" != "$tree" ]; then' \
	"	$HR_NEVER && [ \"\$(factory_halt_cause_tree)\" != \"\$tree\" ]; then" \
	'a marker whose sentence names another tree is not the halt the ledger describes'
mut no-addressed-arm common.sh \
	'	if ! factory_halt_addressed "$key" "$tree" "$sha" "$mirror"; then' \
	"	$HR_NEVER && ! factory_halt_addressed \"\$key\" \"\$tree\" \"\$sha\" \"\$mirror\"; then" \
	'clean by itself is not evidence anybody dealt with the cause (#341)'
mut no-tick-arm common.sh \
	'	[ "$then_ts" -gt "$mtime" ]' \
	'	return 1' \
	'a tick that ran since the marker is the second of the two proofs'
mut no-bound common.sh \
	'	if [ "$n" -ge "$FACTORY_HALT_RELEASE_MAX" ]; then' \
	"	$HR_NEVER && [ \"\$n\" -ge \"\$FACTORY_HALT_RELEASE_MAX\" ]; then" \
	'the loop stops taking the halt back after the bound and leaves it for a person'
mut no-marker-delete common.sh \
	'	rm -f -- "$FACTORY_HALT"' \
	'	:' \
	'releasing means removing the file, not logging that one would like to'
mut keeps-provenance common.sh \
	'	factory_ledger_clear halt unit
	factory_ledger_clear halt tree' \
	'	:' \
	'the next halt must not inherit this halt about a different tree'
mut forgets-notice-clear common.sh \
	'	factory_ledger_clear "$key" halt-notice' \
	'	:' \
	'a re-armed halt has to be able to announce itself again'
# --- what the marker promises -------------------------------------------------------------------
mut marker-lies-about-copies common.sh \
	'	if [ -n "$rsha" ] && [ -n "$rmir" ] && [ -s "$rmir" ]; then
		how="the work is already preserved in stash $rsha and in $rmir, so removing the marker loses nothing"
	fi' \
	'	if [ "${HR_NEVER-x}" = y ]; then
		how="the work is already preserved in stash $rsha and in $rmir, so removing the marker loses nothing"
	fi' \
	'the marker may only promise nothing is lost when both copies are named'
mut copies-named-but-empty common.sh \
	'	if [ -n "$rsha" ] && [ -n "$rmir" ] && [ -s "$rmir" ]; then' \
	'	if [ -n "$rsha" ] && [ -n "$rmir" ]; then' \
	'the promise is earned by the mirror being a non-empty file, not by a path being spelled'
mut halt-forgets-the-rescue common.sh \
	'			factory_tree_halt TICK-HALTED "$unit" "$tree" confirmed "$qfinding" "$q" || return $?' \
	'			factory_tree_halt TICK-HALTED "$unit" "$tree" confirmed "$qfinding" "" || return $?' \
	'the streak hands the halt the copies it made, or the marker tells a person to resolve work it already took'
# --- the call site ------------------------------------------------------------------------------
mut pass-never-asks factory.sh \
	'	if ! factory_halt_release; then' \
	'	if true; then' \
	'the pass re-asks the marker once per activation instead of only reading it (#341)'
mut pass-exits-before-asking factory.sh \
	'	if ! factory_halt_release; then' \
	'	exit "$FACTORY_EXIT_HALT"
	if ! factory_halt_release; then' \
	'an ask after an unconditional exit is dead code, which is how this bug comes back'
mut release-then-exit-anyway factory.sh \
	'	if ! factory_halt_release; then
		log_event "HALTED $(factory_halt_report)"' \
	'	factory_halt_release
	if true; then
		log_event "HALTED $(factory_halt_report)"' \
	'the answer to the question has to decide whether the pass runs'

git_copy() { # git_copy <destination> -> a scratch repository holding $SRC/*.sh under factory/
	local d=$1
	# factory/ INSIDE a repository of its own, not the files loose in one. common.sh answers
	# FACTORY_ROOT with `git -C "$FACTORY_DIR/.." worktree list`, so the copy's parent has to be
	# the repository -- measured, files laid straight into a repository left FACTORY_ROOT empty and
	# the harness exited 128 without printing one leg, and this script reported that as "the copy
	# printed no leg lines" about a harness it had never actually run.
	mkdir -p "$d/factory"
	cp -- "$SRC"/*.sh "$d/factory/"
	# Its own repository: `common.sh` resolves `FACTORY_ROOT` from its own path at source time and asks
	# git questions then, so a copy in a bare directory dies before any leg runs.
	git init -q -b main "$d" >/dev/null 2>&1
	git -C "$d" config user.email audit@invalid
	git -C "$d" config user.name audit
	git -C "$d" commit -q --allow-empty -m 'mutation audit root' >/dev/null 2>&1
}

apply_mutation() { # apply_mutation <index> <copy-to-mutate>
	python3 - "$1/${MUT_FILES[$2]}" "${MUT_OLDS[$2]}" "${MUT_NEWSS[$2]}" <<'PY'
import sys

path, old, new = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(path).read()
hits = text.count(old)
if hits != 1:
    sys.stderr.write('this row matches %d times in %s\n' % (hits, path))
    sys.exit(1)
open(path, 'w').write(text.replace(old, new))
PY
}

run_harness() { # run_harness <directory to run from> <file for the leg keys>
	local here=$1 out=$2 log
	# On its own line, and only because `set -u` is on: in `local a=$1 b=$a`, bash expands the whole
	# command before anything becomes local, so `$a` there is the CALLER's `a` -- unbound here, which
	# aborted this function before it created the log, and the audit reported "the copy printed no leg
	# lines" about a copy it had never actually run.
	log="$out.log"
	(cd "$here" && bash ./selftest.sh) >"$log" 2>&1 || true
	# A leg's key is its verdict and its label, and NOTHING else: `printf '  ok    %-34s %s'` puts the
	# label in a fixed field, so characters 1..42 are the whole identity. The detail after it is cut on
	# purpose -- it carries fixture paths, ISO timestamps and bundle sizes, so two runs of the SAME tree
	# disagree there. Measured on the first full pass: with the detail kept and only paths stripped,
	# `no-mid-merge-arm` reported 20 legs killed and the tail named legs from the quarantine section
	# whose only difference was `mirror=repo-quarantine-T1002` against `T100231` and `415 bytes` against
	# `413 bytes`. Every one of those was the scratch directory's name, and the row would have said
	# "this guard is tested" about a mutation no leg looked at.
	grep -E '^  (FAIL|ok)  ' "$log" | cut -c1-42 | sort >"$out"
	[ -s "$out" ]
}

main() {
	local i=0 name="" out="" gone="" ran=0 stale=0 surv=0 bitten=0 total=${#MUT_NAMES[@]}
	case "${1-}" in
	--list)
		for ((i = 0; i < total; i++)); do
			printf '%-28s %s\n' "${MUT_NAMES[$i]}" "${MUT_WHYS[$i]}"
		done
		return 0
		;;
	esac
	[ -d "$SRC" ] || { printf 'SRC=%s is not a directory\n' "$SRC" >&2; return 2; }
	mkdir -p "$ROOT"
	trap 'rm -rf -- "$ROOT"' EXIT
	printf 'factory/mutation-audit.sh: baseline, from an unmutated copy of %s\n' "$SRC"
	git_copy "$ROOT/baseline-tree"
	if ! run_harness "$ROOT/baseline-tree/factory" "$ROOT/baseline"; then
		printf 'the copy printed no leg lines, so nothing below means anything\n' >&2
		tail -n 20 "$ROOT/baseline.log" >&2 || true
		return 1
	fi
	# The precondition, asked rather than assumed. The copy holds `factory/*.sh` and nothing else, so a
	# harness that needs a Makefile, a built binary, or a sibling script can stop early and still print
	# legs -- and a section that never ran reports every mutation against it as SURVIVED. That is the
	# silent direction, so the loud one is required instead: a leg from this section has to be in the
	# baseline or the audit refuses to start.
	# The copy holds factory/*.sh and nothing else, so the legs about Go sources, the Makefile and the
	# built binary fail in it by construction -- 28 of them, measured on this branch. Every row is
	# therefore a delta against THIS baseline and never an absolute "the suite is green": the 28 sit
	# on both sides of every comparison, and a row only means something when a verdict MOVED.
	if ! grep -q "$HR_PROBE_LEG" "$ROOT/baseline"; then
		printf 'the copy never reached the standing-halt section, so a verdict here is not a statement about it\n' >&2
		printf 'the copy printed %d leg lines; the tail of its log:\n' "$(wc -l <"$ROOT/baseline")" >&2
		tail -n 12 "$ROOT/baseline.log" >&2
		return 1
	fi
	# The control, run before any mutant: the SAME tree again, from a second copy. Every row below is a
	# diff against the baseline, so the baseline has to be a fact and not a draw. Without this, a leg
	# that prints different keys twice -- a timestamp in its label, a race, a port that moved -- makes
	# every mutation look bitten and the tally means nothing. This is the direction that fails quietly:
	# a noisy harness cannot report SURVIVED, so the audit stays green while asserting nothing.
	git_copy "$ROOT/repeat-tree"
	if ! run_harness "$ROOT/repeat-tree/factory" "$ROOT/repeat"; then
		printf 'the second copy printed no leg lines, so the baseline is not reproducible\n' >&2
		tail -n 20 "$ROOT/repeat.log" >&2 || true
		return 1
	fi
	if ! cmp -s "$ROOT/baseline" "$ROOT/repeat"; then
		printf 'the unmutated copy disagrees with itself: %s leg key(s) differ between two runs of one tree, so a diff against it is not a finding\n' "$(diff "$ROOT/baseline" "$ROOT/repeat" | grep -c '^[<>]')"
		diff "$ROOT/baseline" "$ROOT/repeat" | head -n 12 || true
		return 1
	fi
	printf 'baseline repeats exactly (%s leg keys), so a moved verdict below is the mutation\n' "$(wc -l <"$ROOT/baseline")"
	for ((i = 0; i < total; i++)); do
		name=${MUT_NAMES[$i]}
		[ $# -eq 0 ] || [ "$1" = "$name" ] || continue
		ran=$((ran + 1))
		git_copy "$ROOT/$name"
		if ! apply_mutation "$ROOT/$name/factory" "$i"; then
			printf '%-28s MUTATION-STALE  the copied file no longer holds the line this row names\n' "$name"
			stale=$((stale + 1))
			continue
		fi
		run_harness "$ROOT/$name/factory" "$ROOT/$name.keys" || true
		# Both directions. A mutation that makes the harness DIE before a section prints takes legs away,
		# and a one-sided check reads that as nothing changed -- SURVIVED, for the loudest failure there is.
		out=$(comm -13 "$ROOT/baseline" "$ROOT/$name.keys")
		gone=$(comm -23 "$ROOT/baseline" "$ROOT/$name.keys")
		if [ -z "$out" ] && [ -z "$gone" ]; then
			printf '%-28s SURVIVED  no leg changed verdict -- %s\n' "$name" "${MUT_WHYS[$i]}"
			surv=$((surv + 1))
		else
			printf '%-28s bitten\n' "$name"
			bitten=$((bitten + 1))
			if [ -n "$out" ]; then
				printf '%s\n' "$out" | sed -E 's/^  FAIL  //; s/ +$//; s/^/    killed by: /'
			fi
			if [ -n "$gone" ]; then
				printf '%s\n' "$gone" | sed -E 's/^  FAIL  //; s/ +$//; s/^/    stopped printing: /'
			fi
		fi
	done
	printf '\nfactory/mutation-audit.sh: %d of %d rows run -- %d bitten, %d survived, %d stale\n' \
		"$ran" "$total" "$bitten" "$surv" "$stale"
	if [ "$surv" -gt 0 ]; then
		printf 'a SURVIVED row is a guard no leg checks: either the leg is missing, or the guard is dead code\n'
	fi
	if [ "$stale" -gt 0 ]; then
		printf 'a MUTATION-STALE row applies to nothing, so the guard it names is untested by this script and the row has to be repaired against the current source\n'
	fi
	[ "$surv" -eq 0 ] && [ "$stale" -eq 0 ]
}

main "$@"
