#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2016
# selftest.sh -- prove `factory_tree_dirt` answers a content question, on trees that exist.
#
# Why this is in `make verify` (issue #228). The supervisor halts the whole pass when a tree
# looks dirty -- `$FACTORY_HALT` stops every other unit, every review answer and every merge --
# and it used to ask that question with `test -n "$(git status --porcelain)"`. That command
# answers from git's stat cache, so it can say "dirty" about a tree whose bytes match `HEAD`;
# and a killed `check-mutations.py` is a machine for producing exactly that, because it rewrites
# tracked files in place and writes the original bytes back. The halt's own advice cannot undo
# it, so the pass stops on a difference that is not work.
#
# Every branch of the replacement gets a leg here, which is the rule this repository already
# applies to scriptlets: a branch nobody plants is a branch nobody has ever seen run.
#
# What the legs are chosen for is discrimination, not coverage. One of them is load-bearing in
# the specific sense that a *weaker* verdict gets it wrong:
#
#   the staged leg    a change that is staged with the worktree equal to the index -- a merge that
#                     stopped for a decision, which is the state this halt exists to refuse -- is
#                     clean to `git diff` and dirty to `git diff --cached`. Issue #228's literal
#                     prescription (a content diff, plus the untracked list) therefore walks
#                     straight through it. `NAIVE` below is that prescription, computed alongside
#                     every leg, and the staged leg is marked `strong`: it FAILS if the weaker shape
#                     turns out to see its dirt after all, because then the leg has stopped pinning
#                     the arm the fix added and reads as coverage it no longer provides. Widening
#                     the guard back to the shape the issue asked for is caught by the leg's own
#                     expectation -- the verdict would come back CLEAN where the answer is DIRTY.
#   the stat leg      the one the issue was written about. It pins the behaviour rather than
#                     proving a failure, and says so on its own line: measured on git 2.53.0, a
#                     stat-only difference does not make `status` report dirt either (status
#                     refreshes the index in memory and finds the bytes equal -- with
#                     `.git/index` unwritable, with `.git/` unwritable, and with
#                     `core.trustctime` on). A leg that cannot fail against the old expression is
#                     worth less than the others and must not print as if it were worth the same,
#                     which is what the note is for. On a git or a filesystem that does report
#                     stat dirt, the same line reads FALSE POSITIVE REFUSED -- and that is the day
#                     this leg starts earning its place. What it *does* prove is proved twice: the
#                     fingerprint is measured with `ls-files --debug` before the verdict is asked,
#                     so the leg cannot pass on a tree where the planting did not happen (H-0043).
#
# Four groups of checks are about the shipped text rather than a planted tree, because the failure
# they guard is silent at run time -- a step nobody runs, a git invocation git refuses, a systemd unit
# that says something other than what its generator was handed, and a document whose own commands do
# not run on the machine that reads it:
#
#   wired_into_verify   deleting the line in `verify:` would delete the only gate on `factory/`.
#   refused_refresh…    a refresh written with an option `update-index` does not accept exits 129
#                       into the `2>/dev/null || true` wrapped around it, which is the same output
#                       as a refresh that worked.
#   the two deadlines   `install-timer.sh` rendering one number for both of a unit's deadlines held
#                       the queue in `stop-sigterm` for 91 minutes on 8 Nov (issue #246). These run
#                       the generator with `--dry-run` and read the unit it would have written.
#   the skill's --jq    Step 1 of `.opencode/skills/factory/SKILL.md` tells a tick to run a `--jq`
#                       program that cannot run on the gh the timer executes, and nothing had ever
#                       executed the document to find out (issue #270). This leg runs every quoted
#                       program against a canned payload built from the fields that same line asks
#                       for -- prose a tick runs verbatim is prose that drifts from the binary.
#
# Both are re-run against a copy of the file they read with the thing they look for taken out or put
# in, in the opposite polarity to the real assertion: a presence check has to prove it can say absent,
# an absence check has to prove it can say present. Without that, a clean line is the check working
# and not the check being blind.
#
# Nothing here touches the repository: the fixture is its own throwaway repo in $TMPDIR plus one
# of its linked worktrees, because a linked worktree is what the supervisor actually tests and it
# keeps its index under `.git/worktrees/<id>/` rather than next to the files -- which is part of
# how the stat answer and the content answer come apart in it.
set -euo pipefail

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=./common.sh
# shellcheck disable=SC1091
. "$HERE/common.sh"

pass=0
fail=0
reached_verdict=0
work=$(mktemp -d "${TMPDIR:-/tmp}/plock-factoryselftest-XXXXXX")
# Timestamp zero for the at-risk box. The leg that checks the suite never mirrored fixture dirt into
# the operator's real box has to ask *this run* the question, not the box: `$FACTORY_AT_RISK`'s default
# is where the supervisor puts the only copy of work it rescued from a dead tick, so on the machine
# that runs the timer the box is legitimately non-empty -- and it gets more so every time the harness
# does its job. Measured at 450a628: the supervisor quarantined this very unit's half-finished file at
# 15:12:15Z and wrote `issue-263-quarantine-…-2008e6100.patch` there, and `make verify` on the next
# tick in that tree failed with "1 quarantine patch(es) in ~/prj/at-risk". A leg that goes red because
# a rescue happened is a leg someone will make green by moving the rescue out of the way -- and the
# thing it moves is, by definition, work that exists nowhere else. So the assertion is about the run:
# nothing NEWER than this marker may appear in the box.
at_risk_mark=$work/at-risk-marker
: >"$at_risk_mark"
# The tally at the bottom of this file is the only line that says how many legs ran, and a run that
# dies on its way there never prints it. Measured 9 Nov on CI: a fixture that needed the host's git
# identity (H-0059) ended the script at its own command, this trap wiped the fixture, and the log
# stopped at git's fatal -- no FAIL line, no `N passed, M failed`, and nothing that said where 217
# legs became 236. Finding that meant re-running the suite with the box's identity taken away. So the
# trap now says the one thing a dead run cannot: how far it got, that it never reached a verdict, and
# the status it died with. `reached_verdict` is set by the tally line alone, so a run that reported
# never says it did not.
cleanup() {
	local rc=$?
	if [ "$reached_verdict" != 1 ]; then
		printf 'factory/selftest.sh: RUN INCOMPLETE -- died with exit %d after %d ok and %d FAIL, before any verdict\n' \
			"$rc" "$pass" "$fail" >&2
	fi
	chmod -R u+rwX "$work" 2>/dev/null || true
	rm -rf -- "$work"
}
trap cleanup EXIT INT TERM

# The real mirror box, as it stands BEFORE this file can write anywhere. `quarantine_stays_in_the_fixture`
# compares against this. Taken here, at the top of this file beside the marker and not at the leg two
# thousand lines later -- and with no line number quoted for it, because the one this comment carried
# (`at line ~92`) was eight off the day it was written on `main` and eighteen off after this merge. The
# half being recorded is the half this suite could damage: by the time the leg runs, the quarantine legs
# have each written a mirror and the box can no longer be distinguished from what they did. A global on
# purpose -- it is a reading of the machine, not of a fixture.
at_risk_at_start=''
if [ -d "${HOME:-/var/tmp}/prj/at-risk" ]; then
	at_risk_at_start=$(find "${HOME}/prj/at-risk" -name '*-quarantine-*.patch' 2>/dev/null | sort)
fi

# The verdict under test, as `verb<TAB>detail`.
verdict() {
	local out rc=0
	out=$(factory_tree_dirt "$1") || rc=$?
	case "$rc" in
	0) printf 'DIRTY\t%s\n' "$out" ;;
	1) printf 'CLEAN\t\n' ;;
	2) printf 'UNKNOWN\t%s\n' "$out" ;;
	*) printf 'RC%s\t%s\n' "$rc" "$out" ;;
	esac
}

# The verdict #228 literally asks for -- a content diff plus the untracked list -- kept alongside
# as a second opinion, so a leg can show the two disagree and so this file can refuse a future
# edit that quietly becomes this.
naive_verdict() {
	local tree=$1
	if ! git -C "$tree" diff --quiet 2>/dev/null; then
		printf 'DIRTY\n'
		return
	fi
	if [ -n "$(git -C "$tree" ls-files --others --exclude-standard 2>/dev/null | head -n 1)" ]; then
		printf 'DIRTY\n'
		return
	fi
	printf 'CLEAN\n'
}

# The fingerprint itself: git's cached mtime for a path versus the mtime on the file.
#
# It is measured rather than assumed because a leg about the stat cache is worth nothing when the
# cache is not actually disagreeing, and the first version of the stat leg could not tell: the line
# that reads as settling the cache before planting was written with an option `update-index` does
# not accept (H-0043), so it exited 129 behind a `|| true` and the leg asserted a verdict about a
# state it had not confirmed. A planted state is proved by `ls-files --debug`, which is the same
# number git would read from the cache.
#
# The two spellings differ in their leading zeros -- git prints `44033527`, `date +%N` prints
# `044033527`, and those are the same instant -- so each half is compared as a number. Comparing
# the strings reports a fingerprint that is not there, which is the failure mode where a leg
# believes it planted something and passes while pinning nothing.
planted() { # tree rel -> 0 when git's cached mtime and the file's own disagree
	local cached live cs cn ls ln
	cached=$(git -C "$1" ls-files --debug -- "$2" 2>/dev/null |
		sed -n 's/^[[:space:]]*mtime:[[:space:]]*//p' | head -n 1)
	live=$(printf '%s:%s' "$(stat -c '%Y' -- "$1/$2" 2>/dev/null)" "$(date -r "$1/$2" +%N 2>/dev/null)")
	[ -n "$cached" ] && [ -n "$live" ] || return 1
	cs=${cached%%:*}; cn=${cached##*:}
	ls=${live%%:*}; ln=${live##*:}
	[ "$((10#${cs:-0}))" != "$((10#${ls:-0}))" ] || [ "$((10#${cn:-0}))" != "$((10#${ln:-0}))" ]
}

# The verdict's whole output is one line. Not a formatting taste: the HALT file is read as its last
# line, and the journal line the halt appends is read as the last line of the journal, so a second
# line loses the resume step. This is the tight form of the invariant `expect_halt` also guards, and
# it is here because the stderr capture almost broke it -- `git update-index --refresh` prints
# "path: needs update" on its STANDARD output, and anything that lets that into the finding splits
# every halt in the run.
finding_one_line() { # tree -> 0 when the verdict printed exactly one line
	local n
	n=$(factory_tree_dirt "$1" 2>/dev/null | wc -l | tr -d '[:space:]')
	[ "$n" = 1 ]
}

# The plant's own claim, asked of the read that arm exists for: does `git diff` refuse to answer over
# this tree? Run raw, outside the verdict, so it reports what the box does rather than what the code
# under test decided. It is what lets the leg assert UNKNOWN instead of "anything but clean": with a
# git that reads the file anyway there is no refusal to pin, and the leg says so instead of certifying
# a verdict this box never produced.
tracked_read_refuses() { # tree -> 0 when `git diff --quiet` exits above 1
	local rc=0
	git -C "$1" diff --quiet >/dev/null 2>&1 || rc=$?
	[ "$rc" -gt 1 ]
}

# The plant's claim for the OTHER branch, asked outside the verdict for the same reason: does this read
# come back at its success status WITH something to say? #232's hazard is an incomplete read that
# nothing refuses, so a leg about it is worth nothing on a box where the plant makes git refuse (that
# box is pinned by the unreadable-file leg) or where git says nothing at all (nothing to pin). `arm` is
# the two reads a mode-000 directory is measured to speak on; stdout goes to /dev/null because
# `ls-files --others` puts its list there and the question is about stderr.
read_warns() { # tree arm [want] -> 0 when that read exited `want` (0 unless told) and printed to stderr
	local tree=$1 arm=$2 want=${3:-0} rc=0 errf=$work/read-err
	: >"$errf"
	case "$arm" in
	diff) git -C "$tree" diff --quiet >/dev/null 2>>"$errf" || rc=$? ;;
	others) git -C "$tree" ls-files --others --exclude-standard >/dev/null 2>>"$errf" || rc=$? ;;
	*) return 1 ;;
	esac
	[ "$rc" = "$want" ] && [ -s "$errf" ]
}

# The capture is evidence since #232, so a run that cannot make its scratch file cannot answer at all.
# Built rather than planted: `mktemp` is shadowed inside a command substitution, so the shadow reaches
# `factory_tree_dirt`'s own call and nothing else in this file -- the probe's scratch space, and every
# other leg, still get the real binary. Asserting the reason's own words is the point: the leg the
# verdict would otherwise answer is CLEAN, which is the thing being refused.
no_capture_says_unknown() { # tree -> 0 when a run with no scratch file refuses, and says why
	local out rc=0
	# shellcheck disable=SC2317  # the shadow reads as unreachable code, and it is: to everything except
	# the `mktemp` call `factory_tree_dirt` makes from inside this substitution. The leg is not
	# decorative -- restoring the `/dev/null` fallback is 2 red legs, mutation M12 in docs/factory.md.
	out=$(mktemp() { return 1; }; factory_tree_dirt "$1" 2>&1) || rc=$?
	[ "$rc" = 2 ] || return 1
	case "$out" in *"could not be checked for completeness"*) return 0 ;; esac
	return 1
}

# Every path, when there are three or fewer. The cap is honest in both directions or it is not a cap:
# seven problems printed as three read as a complete list, and a marker printed on a complete list
# teaches the reader to ignore the marker.
finding_uncapped() { # tree -> 0 when the finding names all three planted paths and says nothing about more
	local out names
	out=$(factory_tree_dirt "$1" 2>/dev/null)
	[ -n "$out" ] || return 1
	case "$out" in *"in all)"*) return 1 ;; esac
	names=$(printf '%s' "$out" | tr ' ' '\n' | grep -c '^extra-' || true)
	[ "$names" = 3 ]
}

# A reason that names the thing the operator would have to fix. `check`, not `expect`: this is about
# whether the plant produced a reason at all, and a git that words its warnings differently is a
# subject missing from the tree, not a wrong verdict.
verdict_names() { # tree needle -> 0 when the verdict's line carries it
	local out
	out=$(factory_tree_dirt "$1" 2>/dev/null)
	[ -n "$out" ] || return 1
	case "$out" in *"$2"*) return 0 ;; esac
	return 1
}

# An assertion that is not a verdict -- the subject of a leg, rather than its answer. Same contract
# as `expect`: it never returns non-zero, because a probe that dies at its first finding
# under-reports exactly like a gate that skips.
check() { # label command...
	local label=$1
	shift
	if "$@"; then
		pass=$((pass + 1))
		printf '  ok    %-34s %s\n' "$label" "$*"
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s the subject of this leg is not in the tree, so whatever the\n' "$label"
		printf '          verdict says afterwards proves nothing about it: %s\n' "$*"
	fi
	return 0
}

# expect LABEL TREE WANT [strong] [SUBSTRING]
#   WANT is CLEAN, DIRTY, HALT or UNKNOWN. HALT accepts either verdict that stops the pass, for the
#   legs where what is owed is "it does not say clean" rather than a specific reason.
#   `strong` says: this dirt is real and `git diff` plus the untracked list cannot see it, so
#   agreeing with that weaker shape here is the failure.
#   SUBSTRING is what the finding line has to name. It is what makes each ARM load-bearing rather
#   than merely harmless: an arm can be deleted without changing any leg's verdict (both diff arms
#   do report a conflicted path), and the sentence the halt prints is the only place its absence is
#   visible. Measured while writing this: with the unmerged arm deleted all legs still passed on
#   their verdicts, which is why the words are asserted too.
# Every path returns 0 on purpose. `set -e` is on, and the first version of this function let the
# FAIL branch end on `[ -n "$detail" ] && printf`, which returns 1 when there is no detail -- so the
# loop died after the first finding and the run reported one failure out of ten. A probe that stops
# at its first finding under-reports exactly like a gate that skips.
expect() {
	local label=$1 tree=$2 want=$3 strong=${4:-} sub=${5:-}
	local line verb detail naive
	line=$(verdict "$tree")
	verb=${line%%$'\t'*}
	detail=${line#*$'\t'}
	naive=$(naive_verdict "$tree")

	if [ "$want" = HALT ] && [ "$verb" != CLEAN ]; then
		want=$verb
	fi
	if [ "$verb" != "$want" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s got %s, want %s\n' "$label" "${verb:-<empty>}" "$want"
		if [ -n "$detail" ]; then
			printf '          %s\n' "$detail"
		fi
		return 0
	fi
	if [ "$strong" = strong ] && [ "$naive" = DIRTY ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s this leg is marked strong -- dirt the weaker shape cannot see --\n' "$label"
		printf '          but `git diff` + the untracked list see it too (%s), so the leg no longer\n' "$detail"
		printf '          pins the arm that was added for it. Plant the state that arm exists for.\n'
		return 0
	fi
	if [ -n "$sub" ] && [ "${detail#*"$sub"}" = "$detail" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s verdict is right but the finding does not name `%s`, so the halt\n' "$label" "$sub"
		printf '          would send the operator to the wrong thing: %s\n' "${detail:-<no finding printed>}"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s %-7s naive:%-6s %s\n' "$label" "$verb" "$naive" "$detail"
}

# --------------------------------------------------------------------------- the halt, not only the verdict
#
# The verdict being right is worth nothing at a call site that misreads it. Until H-0044 nothing in
# this repository executed the decision: the two halting paths each had their own copy of
# `[ "$dirt_rc" -ne 1 ]` and a mutation audit of them -- flip it to `-ne 0`, flip it to `-eq 0`, delete
# the guard -- left every leg green three times over. The legs below drive `factory_tree_halt`, the
# one guard both paths now share, over the same planted states, and assert the four things a halt has
# to get right: that it halts, which exit code it leaves, what the operator finds in the halt file,
# and what the journal says.
#
# The HALT file and the journal are part of the assertion rather than decoration. `factory_halted()`
# reads the file and nothing else, so a guard that returns 4 and writes no file stops one unit and
# lets the pass continue -- and the file's sentence is printed verbatim by `factory.sh --status`, which
# is the whole of what whoever finds the queue halted has to act on.
#
# Every path is redirected into the fixture box: this file's own promise is that it touches nothing in
# the repository, and `log_event` creates directories and appends. common.sh computes its defaults at
# source time, so the assignment has to happen after the source and the functions read these at call
# time.
FACTORY_DIR=$work/halt
# The three below are read only by functions sourced from common.sh, and shellcheck analyses this file
# on its own: `factory_paths()` creates the ledger and run directories, `log_event` appends to the
# journal. Leaving any of them at its default would point the probe's journal or halt file at the
# repository, which is the one thing this file's own contract forbids.
FACTORY_LOG=$FACTORY_DIR/log
# shellcheck disable=SC2034  # created by factory_paths(), which lives in the sourced common.sh
FACTORY_LEDGER=$FACTORY_DIR/ledger
# shellcheck disable=SC2034  # likewise: the lock and per-unit state live here
FACTORY_RUN=$FACTORY_DIR/run
FACTORY_HALT=$FACTORY_DIR/HALT

# halt_pair_problems TICK_SENTENCE TICK_LINES CONFLICT_SENTENCE CONFLICT_LINES
#   One line per way the two markers the queue leaves behind differ from each other; empty when the
#   operator is handed the same instruction whichever path stopped. #237 item 1 asked for that
#   property and this file never held it: `expect_halt` read the tick's marker and `rm -f`'d the
#   conflict pass's unread, on the argument that the guard is one `printf` so the two cannot differ.
#   That is true of this revision and is the shape of the argument that let them differ in the first
#   place -- H-0044's own entry records the conflict arm writing a marker "with neither the
#   UNKNOWN-versus-DIRTY distinction nor the matching action", and the sentence in #237's `:339` ends
#   at the tree's name, so the operator of a queue stopped by the merge path reads where the trouble
#   is and not how to resume it. Eleven hours is what that cost.
#
#   The strings arrive already joined by `tr` (one line, for the leg's own message), so a file that
#   split its sentence in two is invisible in the string and the LINE COUNTS are the only thing that
#   can see it. That arm is last and only reached when the strings agree, because when they differ
#   the disagreement is the finding and the counts are its symptom.
halt_pair_problems() {
	local s1=$1 n1=$2 s2=$3 n2=$4
	if [ -z "$s1" ] && [ -n "$s2" ]; then
		printf 'the tick left no HALT file while the conflict pass did (%s), so the two paths disagree about whether the queue is stopped\n' "$s2"
	elif [ -n "$s1" ] && [ -z "$s2" ]; then
		printf 'the conflict pass left no HALT file while the tick did (%s), so a queue stopped by the merge path leaves nothing for factory_halted() to find\n' "$s1"
	elif [ "$s1" != "$s2" ]; then
		printf 'the two halts leave the operator different markers -- tick: %s | conflict: %s\n' "$s1" "$s2"
	elif [ "$n1" != "$n2" ]; then
		printf 'the two HALT files are %s and %s lines, and the sentences match only because `tr` joined them\n' "$n1" "$n2"
	fi
	return 0
}

# expect_halt LABEL TREE WANT [SUBSTRING]
#   WANT is PROCEED or HALT -- what the supervisor does with the unit. A HALT leg requires all of:
#   exit 4 from the tick's verb, exit 2 from the conflict pass's, a HALT file (because that is what
#   `factory_halted()` tests), the `rm …` resume step inside it, the action that matches the finding,
#   and one journal line per path carrying that path's own verb. BOTH markers are read -- the tick's
#   and the conflict pass's -- before either is deleted, and the HALT arm requires the two to be the
#   same bytes: #237 item 1 is that the two halt writers cannot leave the operator different
#   sentences. A PROCEED leg requires the guard to
#   have halted neither and to have written neither file: a halt that fires on a clean tree is the
#   false positive #228 was filed about, and it stops every other unit in the pass.
#   SUBSTRING is asserted inside the halt file's sentence -- the finding has to reach the operator,
#   not just the return code.
expect_halt() {
	local label=$1 tree=$2 want=$3 sub=${4:-}
	local c1=0 c2=0 h1="" h2="" hl=0 hl2=0 j1="" j2="" before=0 after=0 bad="" want_how drc=0
	local pair=""

	factory_tree_dirt "$tree" >/dev/null || drc=$?
	case "$drc" in
	2) want_how="make the tree readable" ;;
	*) want_how="resolve the work it names" ;;
	esac
	if [ -f "$FACTORY_LOG/supervisor.log" ]; then
		before=$(wc -l <"$FACTORY_LOG/supervisor.log")
	fi

	factory_tree_halt TICK-HALTED selftest "$tree" >"$work/guard.out" 2>&1 || c1=$?
	if [ -e "$FACTORY_HALT" ]; then
		h1=$(tr '\n' ' ' <"$FACTORY_HALT")
		hl=$(wc -l <"$FACTORY_HALT" | tr -d '[:space:]')
	fi
	if [ -s "$FACTORY_LOG/supervisor.log" ]; then j1=$(tail -n 1 "$FACTORY_LOG/supervisor.log"); fi
	rm -f -- "$FACTORY_HALT"
	factory_tree_halt CONFLICT-HALTED selftest "$tree" >"$work/guard.out" 2>&1 || c2=$?
	# The conflict pass's marker is read before it is removed. It used to be deleted unread, on the
	# argument that the guard holds one `printf` so the two paths cannot disagree -- a statement about
	# this revision's source, not a property this file keeps, and #237 is the record of the two having
	# differed (`H-0044`: "the conflict pass wrote a HALT file with neither the UNKNOWN-versus-DIRTY
	# distinction nor the matching action", and the ticket's `:339` sentence ends at the tree's name
	# with no `rm factory/HALT` anywhere in it). Equality with the tick's sentence is asserted below;
	# `tr` above would fold a split sentence back into the same string, so the line count is asked of
	# this marker as well rather than inferred from the tick's.
	if [ -e "$FACTORY_HALT" ]; then
		h2=$(tr '\n' ' ' <"$FACTORY_HALT")
		hl2=$(wc -l <"$FACTORY_HALT" | tr -d '[:space:]')
	fi
	if [ -s "$FACTORY_LOG/supervisor.log" ]; then j2=$(tail -n 1 "$FACTORY_LOG/supervisor.log"); fi
	rm -f -- "$FACTORY_HALT"
	if [ -f "$FACTORY_LOG/supervisor.log" ]; then
		after=$(wc -l <"$FACTORY_LOG/supervisor.log")
	fi

	if [ "$want" = PROCEED ]; then
		[ "$c1" = 0 ] || bad="the tick was stopped (exit $c1)"
		[ "$c2" = 0 ] || bad="${bad:+$bad; }the conflict pass was stopped (exit $c2)"
		[ -z "$h1" ] || bad="${bad:+$bad; }a HALT file was written, so every other unit is stopped too"
		[ -z "$h2" ] || bad="${bad:+$bad; }the conflict pass wrote a HALT file for a tree it let through"
		[ "$((after - before))" = 0 ] || bad="${bad:+$bad; }it journaled $((after - before)) line(s) for a unit it let through"
		want=PROCEED
	else
		[ "$c1" = 4 ] || bad="the tick left $c1, want 4"
		[ "$c2" = 2 ] || bad="${bad:+$bad; }the conflict pass left $c2, want 2"
		[ -n "$h1" ] || bad="${bad:+$bad; }no HALT file, so factory_halted() would not stop the pass"
		# One line, and it is an assertion rather than a formatting taste. Everything that reads this
		# file takes the LAST line: `log_event` appends the finding to a journal line, `tail -n 1` is how
		# the journal is read above, and a verdict that lets git's own chatter into its output splits the
		# sentence in two -- which happened while writing the stderr capture, where `update-index
		# --refresh`'s "path: needs update" (stdout, not stderr) went into the finding and every halt in
		# the run failed here with a message about journal lines.
		[ "$hl" = 1 ] || bad="${bad:+$bad; }the HALT file is $hl lines, want one: the resume step and\n          the reason are read as the last line, so a split sentence loses one of them"
		case "$h1" in *"rm $FACTORY_HALT"*) : ;; *) bad="${bad:+$bad; }the sentence names no resume step" ;; esac
		case "$h1" in *"$want_how"*) : ;; *) bad="${bad:+$bad; }the sentence promises the wrong action for a $drc" ;; esac
		# The PAIR, not only the tick's. #237 item 1 is about the marker the *conflict* pass leaves --
		# the one an operator finds when it was the merge path that stopped -- and the two writers did
		# once disagree (H-0044: "the conflict pass wrote a HALT file with neither the UNKNOWN-versus-
		# DIRTY distinction nor the matching action", and the ticket's :339 sentence ends at the tree's
		# name). The comparison is a function of its own so the plant below can try the same code on a
		# disagreement it builds; a leg cannot prove a comparison that only exists inline.
		pair=$(halt_pair_problems "$h1" "$hl" "$h2" "$hl2")
		# No `tr` over the report: the helper prints at most one line (its arms are an if-chain) and the
		# command substitution has already taken the newline off. Folding and deleting separators here
		# would eat every semicolon inside the two markers, and a message that silently rewrites the
		# sentence it is quoting is one fewer thing an operator can trust.
		[ -z "$pair" ] || bad="${bad:+$bad; }$pair"
		case "$j1" in *TICK-HALTED*"$tree"*) : ;; *) bad="${bad:+$bad; }the journal line is not the tick's" ;; esac
		case "$j2" in *CONFLICT-HALTED*) : ;; *) bad="${bad:+$bad; }the conflict pass journaled the tick's verb" ;; esac
		[ "$((after - before))" = 2 ] || bad="${bad:+$bad; }it journaled $((after - before)) lines, want one per path"
		if [ -n "$sub" ]; then
			case "$h1" in *"$sub"*) : ;; *) bad="${bad:+$bad; }the finding never reaches the operator: ${h1:-<no file>}" ;; esac
		fi
		want=HALT
	fi

	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s halt: %s\n' "$label" "$bad"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s halt:%-8s tick:%s merge:%s %s\n' "$label" "$want" "$c1" "$c2" "${h1:+$(printf '%.60s' "$h1")}"
	return 0
}

# The two call sites, pinned to the one shape that means "halt if the guard says so". The guard's own
# behaviour is legs above; what a leg cannot reach is a call site that calls it and drops the answer,
# so that is a check on the shipped text -- the same bargain as `wired_into_verify`, and the same
# reason: the failure is silent at run time.
halt_call_sites_in() { # dir -> prints the lines that are wrong, empty when the shape holds
	local root=$1 sites ticks merges inner v
	sites=$(grep -rn --include='*.sh' --exclude-dir=.git -- 'factory_tree_stop ' "$root" 2>/dev/null |
		grep -v 'factory/common\.sh:' | grep -v 'factory/selftest\.sh:')
	if [ -z "$sites" ]; then
		printf 'no call site of factory_tree_stop anywhere\n'
		return 0
	fi
	printf '%s\n' "$sites" | grep -v '|| return \$?' || true
	# Both verbs have to be present, because deleting one call site leaves the other one correctly
	# shaped and nothing else in the repository would notice: the tick's guard vanishing is the same
	# hole as the guard being wrong, and it is a smaller diff. Measured -- deleting the tick's whole
	# line was the one mutation of ten that this check first missed.
	ticks=$(printf '%s\n' "$sites" | grep -c 'TICK-HALTED' || true)
	merges=$(printf '%s\n' "$sites" | grep -c 'CONFLICT-HALTED' || true)
	[ "$ticks" -ge 1 ] || printf 'no call site stops a tick (TICK-HALTED): the tree is asked and the answer dropped\n'
	[ "$merges" -ge 1 ] || printf 'no call site stops the conflict pass (CONFLICT-HALTED)\n'
	# One level down, the same duty. Since #248 the halt is the fallback inside `factory_tree_stop`,
	# so a quarantine arm that reaches the halt and drops its exit code is the identical bug the sites
	# above are pinned against -- and nothing outside this check would see it, because the quarantine
	# arms return 0 and a green pass continues with a tree it believes it cleaned.
	inner=$(awk '/^factory_tree_stop\(\) \{/{f=1} f{print} f && /^\}/{exit}' "$root/factory/common.sh" 2>/dev/null)
	if [ -z "$inner" ]; then
		printf 'factory_tree_stop is not defined in %s/factory/common.sh\n' "$root/factory/common.sh"
	else
		printf '%s\n' "$inner" | grep 'factory_tree_halt ' | grep -v '|| return \$?' || true
		for v in TICK-HALTED CONFLICT-HALTED; do
			printf '%s\n' "$inner" | grep -q "factory_tree_halt $v" ||
				printf 'factory_tree_stop never halts with %s: that path cleans nothing and stops nobody\n' "$v"
		done
	fi
	# A second copy of the decision is how the two sites drifted apart in the first place, and the
	# raw verdict is what a new copy would be written against.
	grep -rn --include='*.sh' --exclude-dir=.git -- 'dirt_rc' "$root" 2>/dev/null |
		grep -v 'factory/common\.sh:' | grep -v 'factory/selftest\.sh:' || true
	return 0
}

halt_call_sites_shaped() {
	local label="both halts share the guard" root bad v
	root=$(cd -- "$HERE/.." && pwd)
	bad=$(halt_call_sites_in "$root")
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a halting path does not hand back the exit code it was given, or a\n' "$label"
		printf '          second copy of the decision is back:\n'
		printf '%s\n' "$bad" | while IFS= read -r line; do printf '            %s\n' "$line"; done
	else
		pass=$((pass + 1))
		printf '  ok    %-34s every call site is `… || return %%s`, one decision in common.sh\n' "$label"
	fi

	# The control, planted outside the repository: a call site that drops the return, a halt arm inside
	# the guard that drops its own, and a second copy of the predicate. Any one of them has to be
	# flagged, or the ok above is the check being blind.
	mkdir -p "$work/sites/factory"
	printf '%s\n' \
		'#!/usr/bin/env bash' \
		'. "$(dirname "$0")/common.sh"' \
		'factory_tree_stop TICK-HALTED "$unit" "$tree"' \
		'local dirt_rc=0' \
		'dirt_rc=$(factory_tree_dirt "$tree")' \
		'if [ "$dirt_rc" -ne 1 ]; then :; fi' >"$work/sites/factory/planted.sh"
	printf '%s\n' \
		'#!/usr/bin/env bash' \
		'factory_tree_stop() {' \
		'	local verb=$1' \
		'	factory_tree_halt TICK-HALTED "$unit" "$tree"' \
		'	return 0' \
		'}' >"$work/sites/factory/common.sh"
	if [ -n "$(halt_call_sites_in "$work/sites")" ]; then
		printf '        control: a planted site that drops the return, a planted halt arm that drops\n'
		printf '        its own, and a planted second copy of the predicate are all flagged, so the ok\n'
		printf '        above is the check working.\n'
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s neither a dropped return, nor a dropped halt arm, nor a second\n' "control: $label"
		printf '          copy of the predicate was flagged, so its silence about the repository means nothing.\n'
	fi
	return 0
}


# A known-clean starting point for every leg, so a leg cannot inherit another leg's planting.
# `reset --hard` is right here and nowhere else: this fixture is this script's own, and no person's
# work is in it. In the repository's own trees the same command would destroy uncommitted work,
# which is why the supervisor never runs it and halts instead.
reset_tree() {
	local tree=$1
	git -C "$tree" merge --abort >/dev/null 2>&1 || true
	git -C "$tree" rebase --abort >/dev/null 2>&1 || true
	git -C "$tree" reset --quiet --hard HEAD >/dev/null 2>&1 || true
	git -C "$tree" clean -qfd >/dev/null 2>&1 || true
	# Plain, with no option in front of --refresh. The long form of -q is not an option `update-index`
	# accepts at all (H-0043: 129, "unknown option 'quiet'"), and -q itself means "keep going when the
	# index needs updating", which is the exit status the verdict's first arm reads.
	git -C "$tree" update-index --refresh >/dev/null 2>&1 || true
}

# ------------------------------------------------------------------------ the fixture

repo=$work/repo
mkdir -p "$repo/sub"
git -C "$repo" init -q .
git -C "$repo" config user.email selftest@example.invalid
git -C "$repo" config user.name selftest
git -C "$repo" config commit.gpgsign false
printf 'alpha\nbeta\ngamma\n' >"$repo/tracked.txt"
printf 'delta\n' >"$repo/sub/nested.txt"
printf 'kept\n' >"$repo/keepme.txt"
printf 'ignored-by-design.tmp\n' >"$repo/.gitignore"
git -C "$repo" add -A
git -C "$repo" commit -qm fixture
base=$(git -C "$repo" rev-parse --abbrev-ref HEAD)

# Two commits that disagree about one file, so the conflict leg is a real merge that stopped, not
# an index hand-forced into a shape git was never asked to produce. `side` has to be *checked out*
# to take a commit: a branch created and then left where it was only renames a commit that already
# exists, and the merge the leg then plants resolves itself -- which is how this leg first ran,
# printing SKIP with green legs around it.
git -C "$repo" checkout -q -b side
printf 'written on side\n' >"$repo/keepme.txt"
git -C "$repo" commit -qam side-writes-it
git -C "$repo" checkout -q "$base"
printf 'written here\n' >"$repo/keepme.txt"
git -C "$repo" commit -qam here-writes-it-differently

wt=$work/wt
git -C "$repo" worktree add -q --detach "$wt" HEAD

echo "factory/selftest.sh: the dirt verdict, on a throwaway repo and one of its linked worktrees"

# ------------------------------------------------------------------------ the legs
# Each leg runs in both trees: a verdict that is only correct next to `.git/` would still be wrong
# where the supervisor calls it.
for tree in "$repo" "$wt"; do
	where=primary
	if [ "$tree" = "$wt" ]; then
		where=worktree
	fi

	reset_tree "$tree"
	expect "[$where] nothing at all" "$tree" CLEAN
	expect_halt "[$where] nothing at all" "$tree" PROCEED

	# The leg the issue is about: the bytes are HEAD's, the stat data is not. Refresh first so this
	# plants a fresh difference rather than inheriting one, then put the same bytes back the way the
	# sweep's restore does -- a write, not a `touch` -- because the fingerprint is what the halt
	# mistook for work.
	#
	# `check … planted` is what turns this from a restatement of the leg above it into the leg the
	# ticket came for: the verdict is only about the stat cache if the cache is actually disagreeing
	# when the question is asked, and that is measured here rather than inferred from the write that
	# was meant to cause it. Both halves are checked -- the written-back file and the touched one,
	# because they are the two ways a sweep and an operator each leave this state.
	#
	# Before `expect`, deliberately: `factory_tree_dirt` refreshes first, and a writable index
	# absorbs the new mtime as it re-reads the bytes. Asking afterwards would find no fingerprint
	# whatever the tree looked like when the verdict was formed.
	git -C "$tree" update-index --refresh >/dev/null 2>&1 || true
	sleep 0.02
	cp "$tree/tracked.txt" "$work/same-bytes"
	cat "$work/same-bytes" >"$tree/tracked.txt"
	touch "$tree/sub/nested.txt"
	check "[$where] fingerprint is planted" planted "$tree" tracked.txt
	check "[$where] touch planted too" planted "$tree" sub/nested.txt
	expect "[$where] stat-only, same bytes" "$tree" CLEAN
	expect_halt "[$where] stat-only, same bytes" "$tree" PROCEED
	if [ "$where" = primary ]; then
		if [ -n "$(git -C "$tree" status --porcelain 2>/dev/null)" ]; then
			printf '        FALSE POSITIVE REFUSED: `status --porcelain` called this tree dirty and\n'
			printf '        the content verdict did not halt on it. This leg just caught a regression.\n'
		else
			printf '        note: `status --porcelain` says clean here too (git %s), so this leg pins\n' \
				"$(git --version | awk '{print $3}')"
			printf '        the behaviour on this git rather than proving the old shape failed.\n'
		fi
	fi

	printf 'ALPHA\nbeta\ngamma\n' >"$tree/tracked.txt"
	expect "[$where] one byte changed" "$tree" DIRTY "" modified:
	expect_halt "[$where] one byte changed" "$tree" HALT modified:

	reset_tree "$tree"
	printf 'ALPHA\nbeta\ngamma\n' >"$tree/tracked.txt"
	git -C "$tree" add -- tracked.txt
	# Staged, and the worktree left equal to the index -- what a merge that stopped for a decision
	# looks like. Writing the old bytes back here would put the change in BOTH places at once, where
	# `git diff` can see it, and the leg would pass without proving the arm it is here for.
	expect "[$where] staged only" "$tree" DIRTY strong staged-but-uncommitted:
	expect_halt "[$where] staged only" "$tree" HALT staged-but-uncommitted:

	reset_tree "$tree"
	printf 'brand new\n' >"$tree/untracked.txt"
	expect "[$where] an untracked file" "$tree" DIRTY "" untracked:
	expect_halt "[$where] an untracked file" "$tree" HALT untracked:

	# The cap, from both sides. Three names is what fits a one-line HALT file; what made the old cap a
	# lie was saying nothing about the rest -- ten problems arrived as three names and a trailing space,
	# and the reader stopped at the last comma. A marker printed on a complete list is the same lie the
	# other way, so this leg plants three (no marker, all named) and then five (three named, two
	# declared, five in all), in both trees.
	reset_tree "$tree"
	for f in 1 2 3; do printf 'x\n' >"$tree/extra-$f.txt"; done
	check "[$where] three named are all there are" finding_uncapped "$tree"
	for f in 4 5; do printf 'x\n' >"$tree/extra-$f.txt"; done
	expect "[$where] five untracked, three named" "$tree" DIRTY "" '(+2 more, 5 in all)'
	expect_halt "[$where] five untracked, three named" "$tree" HALT '(+2 more, 5 in all)'

	reset_tree "$tree"
	printf 'a build artifact\n' >"$tree/ignored-by-design.tmp"
	expect "[$where] only an ignored file" "$tree" CLEAN
	expect_halt "[$where] only an ignored file" "$tree" PROCEED

	rm "$tree/sub/nested.txt"
	expect "[$where] a tracked file deleted" "$tree" DIRTY
	expect_halt "[$where] a tracked file deleted" "$tree" HALT

	reset_tree "$tree"
	chmod +x "$tree/keepme.txt"
	# The shape that leaks: a mode-bit change makes `update-index --refresh` print "keepme.txt: needs
	# update", so this is the tree that catches any read's chatter reaching the finding.
	check "[$where] the finding is one line" finding_one_line "$tree"
	expect "[$where] the exec bit flipped" "$tree" DIRTY
	expect_halt "[$where] the exec bit flipped" "$tree" HALT

	reset_tree "$tree"
	rm "$tree/keepme.txt"
	ln -s /nonexistent "$tree/keepme.txt"
	expect "[$where] a file replaced by a link" "$tree" DIRTY
	expect_halt "[$where] a file replaced by a link" "$tree" HALT

	reset_tree "$tree"
	if git -C "$tree" merge --no-commit --no-ff side >/dev/null 2>&1; then
		printf '  SKIP  %-34s the merge resolved itself, so there is no conflict to plant\n' \
			"[$where] a conflicted index"
	else
		expect "[$where] a conflicted index" "$tree" DIRTY "" unmerged:
		expect_halt "[$where] a conflicted index" "$tree" HALT unmerged:
	fi

	# Failing closed: a tree git cannot read must not answer "clean, go ahead and write into it".
	# The verdict for it is UNKNOWN rather than DIRTY -- an unreadable file makes `git diff` itself
	# fail, and "I could not tell" is not evidence of safety, so it halts on the same path.
	#
	# It asserts UNKNOWN, and that is the whole point of the leg: `expect … HALT` accepts any answer
	# that is not CLEAN, which is the right question for the halt and no question at all about the
	# code path. Measured at 8015951 by hollowing one refusal test at a time -- a constant-false test,
	# because `[ "$rc" -gt 99 ]` is NOT hollow, a refusal is 128 -- every single arm could be deleted
	# with the suite at 70 passed / 0 failed, and the reason this leg stayed green while the verdict
	# degraded from `its tracked files could not be read (git diff exited 128)` to
	# `modified: keepme.txt (git said: … Permission denied)` is that both answers halt. The degraded
	# sentence is the harm: it tells the operator to "commit it or discard it on purpose" about a file
	# git could not open, and on a tree whose only other content is clean the same degradation is a
	# CLEAN that lets the tick work in a tree it cannot read. So the needle is the refusal's own words.
	#
	# Skipped, out loud, where the plant cannot bite: root reads anything, and a git that reads the
	# file anyway leaves no refusal to pin -- the same bargain `planted()` and `excludes_reads()`
	# struck, and for the same reason: asserting a verdict this git never produced is a green leg
	# about a subject that is not in the tree.
	reset_tree "$tree"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] an unreadable file"
	else
		chmod 000 "$tree/keepme.txt"
		if tracked_read_refuses "$tree"; then
			expect "[$where] an unreadable file" "$tree" UNKNOWN "" could not be read
			expect_halt "[$where] an unreadable file" "$tree" HALT could not be read
		else
			printf '  SKIP  %-34s this git read the file anyway (git %s), so the plant leaves no\n' \
				"[$where] an unreadable file" "$(git --version | awk '{print $3}')"
			printf '        refusal to pin. The leg would assert a verdict this git never produced.\n'
		fi
		chmod 644 "$tree/keepme.txt"
	fi

	# The same idea one level up, and this time nothing refuses: a directory nobody can open, with work
	# inside it. Measured on git 2.53.0 at 99f165d, both of the plants below answered CLEAN before the
	# completeness test existed, on every read at or below its success status (#232). Two plants, because
	# they are the two arms' own states and they hide different things: an untracked file nobody has
	# committed, and an EDIT to a tracked file that `diff` reports as unchanged because it could not open
	# the file -- the worse of the two, and the half the issue did not name. The first keeps any tracked
	# file out of the directory so the UNTRACKED arm is the one a state on disk pins; in the second git
	# chokes on the tracked file, so the sentence names that arm. `sub/` is the fixture's own tracked
	# directory, which is what makes the second plant an edit and not a new file.
	#
	# The precondition is the plant's own claim, asked outside the verdict like `planted()` and
	# `tracked_read_refuses()`: this box has to warn instead of refusing. A box where it refuses is
	# already pinned by the unreadable-file leg above, and a box where git says nothing while skipping
	# the directory has no incomplete read to pin -- there the verdict is a CLEAN over somebody's work,
	# which is the bug, not a green leg.
	reset_tree "$tree"
	mkdir -p "$tree/drafts"
	printf 'uncommitted work\n' >"$tree/drafts/patch.txt"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] work inside an unreadable dir"
	else
		chmod 000 "$tree/drafts"
		if read_warns "$tree" others; then
			expect "[$where] work inside an unreadable dir" "$tree" UNKNOWN strong \
				'git ls-files --others exited 0'
			expect_halt "[$where] work inside an unreadable dir" "$tree" HALT \
				'its untracked files could not be read'
			check "[$where] the reason names the directory" verdict_names "$tree" 'drafts/'
		else
			printf '  SKIP  %-34s this git skipped the directory saying nothing\n' \
				"[$where] work inside an unreadable dir"
			printf '        (git %s), so there is no incomplete read to pin here. The verdict is a\n' \
				"$(git --version | awk '{print $3}')"
			printf '        CLEAN over untracked work on such a box, which is #232, not a pass.\n'
		fi
		chmod 755 "$tree/drafts"
		git -C "$tree" clean -qfd -- drafts >/dev/null 2>&1 || true
	fi

	reset_tree "$tree"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] an edit inside an unreadable dir"
	else
		printf 'edited by a person, and unreadable to git\n' >"$tree/sub/nested.txt"
		chmod 000 "$tree/sub"
		if read_warns "$tree" diff; then
			expect "[$where] an edit inside an unreadable dir" "$tree" UNKNOWN strong \
				'git diff exited 0'
			expect_halt "[$where] an edit inside an unreadable dir" "$tree" HALT \
				'its tracked files could not be read'
			check "[$where] the reason names the edited file" verdict_names "$tree" 'nested.txt'
		else
			printf '  SKIP  %-34s this git refused or stayed silent over the unreadable\n' \
				"[$where] an edit inside an unreadable dir"
			printf '        directory (git %s), so this shape is not in the tree to pin.\n' \
				"$(git --version | awk '{print $3}')"
		fi
		chmod 755 "$tree/sub"
		reset_tree "$tree"
	fi

	# The other half of the rule, which is what keeps the first half from becoming a machine that
	# swallows every finding git gives. Both trees below hold a readable problem AND an unreadable
	# directory, and both have to answer DIRTY naming the problem -- not UNKNOWN telling somebody who has
	# an edit in front of them to go make the tree readable. Three shapes, and the legs name all three:
	# the incomplete read's OWN finding survives (`untracked: loose-visible.txt`, `modified:
	# tracked.txt`, each carrying git's warning in its clause), and where a read came back empty and the
	# dirt belongs to another arm, `its … were only partly read` is appended rather than replacing the
	# answer. `[ -z "$raw$finding" ]` on the two `ls-files` arms, the success-status lists on the two
	# `diff` arms, and the third branch in each of the three arms that can have a finding in hand are the
	# ways this goes wrong, and each goes red under its own mutation.
	reset_tree "$tree"
	printf 'work nobody has committed, in a readable place\n' >"$tree/loose-visible.txt"
	mkdir -p "$tree/drafts"
	printf 'and more of it, in a directory git cannot open\n' >"$tree/drafts/patch.txt"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] visible work and an unreadable dir"
	else
		chmod 000 "$tree/drafts"
		if read_warns "$tree" others; then
			expect "[$where] visible work and an unreadable dir" "$tree" DIRTY "" untracked:
			check "[$where] the finding keeps the warning" verdict_names "$tree" 'git said:'
		else
			printf '  SKIP  %-34s no incomplete read on this git (git %s), so there is\n' \
				"[$where] visible work and an unreadable dir" \
				"$(git --version | awk '{print $3}')"
			printf '        nothing for the finding to be preferred over.\n'
		fi
		chmod 755 "$tree/drafts"
		reset_tree "$tree"
	fi

	reset_tree "$tree"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] an edit and an unreadable dir"
	else
		printf 'ALPHA\nbeta\ngamma\n' >"$tree/tracked.txt"
		chmod 000 "$tree/sub"
		if read_warns "$tree" diff 1; then
			expect "[$where] an edit and an unreadable dir" "$tree" DIRTY "" modified:
			check "[$where] the edit is not downgraded" verdict_names "$tree" 'tracked.txt'
			check "[$where] the part that was missed is said" verdict_names "$tree" 'only partly read'
		else
			printf '  SKIP  %-34s this git did not report the readable edit AND warn\n' \
				"[$where] an edit and an unreadable dir"
			printf '        about the unreadable directory from the same read (git %s), so there\n' \
				"$(git --version | awk '{print $3}')"
			printf '        is no finding to be preferred over an incomplete read here.\n'
		fi
		chmod 755 "$tree/sub"
		reset_tree "$tree"
	fi

	# The third way the guard earns its place, and the only one that reaches the STAGED arm's finding:
	# work in the index, the worktree equal to the index for that file, and a modified tracked file
	# inside a directory nobody can open. Measured on git 2.53.0: the refresh answers 1 with
	# `sub/nested.txt: needs update` on its stdout (not stderr, which is what makes the refresh the one
	# arm whose success is two statuses), `diff --cached` answers 1, and `diff --quiet` answers 0 with
	# `sub/nested.txt: Permission denied` -- so the finding is in hand from the staged arm and the
	# tracked read has to append rather than replace. It does, and the untracked read appends beside it.
	# Deleting the guard from the tracked arm is mutation M8 and this is the leg that goes red on it;
	# nothing else in the suite reaches the tracked arm with a finding already in hand.
	reset_tree "$tree"
	if [ "$(id -u)" = 0 ]; then
		printf '  SKIP  %-34s running as root, so chmod 000 hides nothing\n' \
			"[$where] staged work and an unreadable dir"
	else
		printf 'STAGED\nbeta\ngamma\n' >"$tree/tracked.txt"
		git -C "$tree" add -- tracked.txt
		printf 'edited, and unreadable to git\n' >"$tree/sub/nested.txt"
		chmod 000 "$tree/sub"
		if [ -n "$(git -C "$tree" diff --cached --name-only 2>/dev/null)" ] && read_warns "$tree" diff 0; then
			expect "[$where] staged work and an unreadable dir" "$tree" DIRTY strong \
				'staged-but-uncommitted:'
			check "[$where] the tracked read is said to be partial" \
				verdict_names "$tree" 'tracked files were only partly read'
		else
			printf '  SKIP  %-34s this git did not hold the staged finding and warn over\n' \
				"[$where] staged work and an unreadable dir"
			printf '        the unreadable directory from the same pair of reads (git %s).\n' \
				"$(git --version | awk '{print $3}')"
		fi
		chmod 755 "$tree/sub"
		reset_tree "$tree"
	fi

	# The capture is evidence since #232, so losing it is not a verdict: the same run, with `mktemp`
	# shadowed so there is nowhere to keep what the reads print, has to refuse. Built rather than
	# planted, and pinned by its own words -- the answer this leg refuses is CLEAN, which is what the
	# old fallback handed back.
	check "[$where] no scratch file, no verdict" no_capture_says_unknown "$tree"
done

# ------------------------------------------------------ one refusal at a time, by construction
#
# Four of the five refusal arms were pinned for the halt and not for the refusal, and no state on disk
# closes that: every shape measured -- `core.excludesFile` at a directory or a `chmod 000` file, a
# poisoned `.git`, an inherited `GIT_DIR`/`GIT_WORK_TREE` pair, a corrupt index -- stops two or more
# reads at once, because that is what an unreadable tree does. Hollowing says the same from the other
# side: with the tracked arm's `return 2` replaced by `:` four legs go red, with the refresh's or the
# staged's one each, and with the unmerged or untracked arm's none.
#
# So the isolation is built rather than found. A `git` first on PATH fails exactly one invocation and
# hands every other argument list to the real binary untouched; one leg per arm asserts that arm's own
# sentence, in the verdict and in the halt. Say what that pins and what it does not: it pins the ARM --
# this read's refusal, on its own, halts the pass and names itself -- and it makes no claim that git
# refuses this way by itself. The planted legs above are the evidence for that, in both trees, on the
# filesystems that can or cannot supply it.
#
# Two things in these rows are worth reading rather than skipping. `naive:` on the untracked arm says
# CLEAN: the weaker shape pipes `ls-files --others` through a head and tests the string, so a read that
# died with 128 and no output is a tree with nothing in it -- the false clean #228 was filed for, on
# one row. And the control below is not decoration: with the shim's match pointing at something git
# never runs, these five legs would all still be green if the shim halted by construction, so the leg
# that says "nothing refused" is what makes the five that say "this one refused" mean anything.
shim_install() { # match [exit] -> a bin dir to put first on PATH
	local match=$1 code=${2:-128} dir=$work/arm-shim real
	real=$(command -v git)
	mkdir -p "$dir"
	cat >"$dir/git" <<SHIM
#!/bin/sh
# Answers exactly one git invocation -- refusing (128) or, since #232, succeeding with a warning -- and
# hands every other argument list to the real binary untouched.
case " \$* " in
*" $match "*)
	printf 'shim: %s said something and exited %s\n' '$match' '$code' >&2
	exit $code
	;;
esac
exec '$real' "\$@"
SHIM
	chmod +x "$dir/git"
	printf '%s' "$dir"
}

reset_tree "$repo"
refusal_alone() { # match arm needle
	local match=$1 arm=$2 needle=$3 shim saved=$PATH
	shim=$(shim_install "$match")
	PATH="$shim:$PATH"
	hash -r
	expect "refusal alone: $arm" "$repo" UNKNOWN "" "$needle"
	expect_halt "refusal alone: $arm" "$repo" HALT "$needle"
	PATH=$saved
	hash -r
}
refusal_alone 'update-index --refresh' refresh 'its state could not be read'
refusal_alone 'diff --cached --quiet' staged 'its staged state could not be read'
refusal_alone 'diff --quiet' tracked 'its tracked files could not be read'
refusal_alone 'ls-files --unmerged' unmerged 'its index could not be read'
refusal_alone 'ls-files --others --exclude-standard' untracked 'its untracked files could not be read'

# The control, in the polarity every check in this file carries: a shim whose match names nothing git
# ever runs has to leave the tree CLEAN. Without it the five legs above could be green because the shim
# stops everything it sees, and a refusal check that cannot say "nothing refused" says nothing about
# the arms it is meant to isolate. It doubles as the plant's own precondition: this tree is clean, so
# the only thing the five legs can be reacting to is the refusal.
control_path=$PATH
control_shim=$(shim_install 'definitely-not-a-git-subcommand')
PATH="$control_shim:$PATH"
hash -r
expect 'refusal control: inert shim' "$repo" CLEAN
PATH=$control_path
hash -r

# ------------------------------------------------- one incomplete read at a time, by construction
#
# The refusal has a twin that no status test reaches, and it needs the same isolation: a read that
# returns its success status and writes to stderr anyway. Nothing on disk produces that for three of the
# five arms -- the mode-000 directory plants above stop two arms at once because that is what an
# unreadable directory does -- so, exactly as H-0049 built the refusals, the shape is made: the same
# shim, answering with a warning at the arm's own success status instead of 128.
#
# What these rows pin is the ARM's completeness branch -- this read's warning, on its own, halts the
# pass and names itself and the status it answered at -- and, like the refusal rows, nothing whatever
# about git warning that way by itself. The two plants above are the only evidence for that, and they
# pin the untracked and the tracked arm from real directories. The exit code is in the needle on
# purpose: `git diff exited 0` is the completeness branch, `git diff exited 128` is the refusal, and a
# leg that asserted only `could not be read` would stay green when one degraded into the other -- the
# exact mistake H-0048 was written about, one branch further on. The refresh answers at 1 as its normal
# report, so its row warns at 1: that is the arm whose success is not a single status.
warn_alone() { # match arm needle [exit]
	local match=$1 arm=$2 needle=$3 code=${4:-0} shim saved=$PATH
	shim=$(shim_install "$match" "$code")
	PATH="$shim:$PATH"
	hash -r
	expect "warns alone: $arm" "$repo" UNKNOWN "" "$needle"
	expect_halt "warns alone: $arm" "$repo" HALT "$needle"
	PATH=$saved
	hash -r
}
warn_alone 'update-index --refresh' refresh 'git update-index --refresh exited 1' 1
warn_alone 'diff --cached --quiet' staged 'git diff --cached exited 0'
warn_alone 'diff --quiet' tracked 'git diff exited 0'
warn_alone 'ls-files --unmerged' unmerged 'git ls-files --unmerged exited 0'
warn_alone 'ls-files --others --exclude-standard' untracked 'git ls-files --others exited 0'

# The control again, because a shim that warns at exit 0 has to be shown doing nothing to a clean tree
# before five legs that say "this one warned" mean anything: with a match naming nothing git runs, the
# verdict is CLEAN. It also pins the rule's other half from the only direction that can -- a read that
# answers and says NOTHING is an answer.
control_path=$PATH
control_shim=$(shim_install 'definitely-not-a-git-subcommand' 0)
PATH="$control_shim:$PATH"
hash -r
expect 'warns control: inert shim' "$repo" CLEAN
PATH=$control_path
hash -r

# A path that is not a repository: UNKNOWN, which is what both call sites halt on. Refusing on an
# unreadable tree costs one pass; proceeding on one hands a model someone else's half-done work.
bare=$work/not-a-repo
mkdir -p "$bare"
if git -C "$bare" rev-parse --git-dir >/dev/null 2>&1; then
	printf '  SKIP  %-34s $TMPDIR is inside a work tree\n' "a directory that is no repo"
else
	expect "a directory that is no repo" "$bare" UNKNOWN
	# The halt on an unreadable tree has to promise the OTHER action, and this is the shape that pins
	# it without depending on mode bits: `chmod 000` is invisible to root, so the leg in the loop that
	# carries the same arm is skipped there. A stale entry under $FACTORY_TREES is the real version of
	# this tree, and "commit it or discard it" is advice nobody can follow in it.
	expect_halt "a directory that is no repo" "$bare" HALT
fi

# A tree whose repository cannot be opened: a stale entry under `$FACTORY_TREES`, a `.git` that
# exists and holds nothing, an environment a wrapper exported and never unset. Two shapes, because
# they fail in opposite directions, and both measured on git 2.53.0.
#
# SHAPE A -- `GIT_DIR` at a `.git` directory that holds nothing, read with `git -C` the way the
# supervisor reads a tree. Every read refuses, and the replaced expression turns that into a pass:
#
#     git status --porcelain        rc=128  out=''   err='fatal: not a git repository'
#     test -n "$(... 2>/dev/null)"  ->  CLEAN, so the tick works in the tree
#
# `2>/dev/null` is what turns it: git said it could not answer, and the suppression made that
# indistinguishable from "nothing to report". A false halt costs a pass; a false clean costs whatever
# the model then writes. That asymmetry is what the verdict is built around, and this is the shape
# where the fix is provably load-bearing on this git.
#
# SHAPE B -- `GIT_DIR` at a *working* repository and `GIT_WORK_TREE` at a path that is not there, so
# git is being asked about two trees at once. The reads stop agreeing with one another:
#
#     update-index --refresh   rc=128   diff --cached --quiet   rc=0  (clean)
#     diff --quiet             rc=128   ls-files --unmerged     rc=0  (clean)
#     ls-files --others        rc=128
#
# Two arms answer "clean" out of the other repository's index, and the read that would have caught it
# fails. So the exit status of every read is checked, not just what it printed: a verdict built by
# diffing, listing the unmerged entries and listing the untracked files -- a literal reading of what
# the issue prescribes, which looks at none of those statuses -- returns CLEAN here. Which read
# refuses first is not stable across gits, so every arm checks rather than only the first.
poisoned_tree() { # label tree gitdir worktree
	local label=$1 tree=$2 gdir=$3 wtree=$4
	local line verb detail status="" status_rc=0 cached_rc=0 others_rc=0

	mkdir -p "$tree"
	printf 'a file in a tree that git cannot read\n' >"$tree/file.txt"
	export GIT_DIR="$gdir" GIT_WORK_TREE="$wtree"
	line=$(verdict "$tree")
	verb=${line%%$'\t'*}
	detail=${line#*$'\t'}
	status=$(git -C "$tree" status --porcelain 2>/dev/null) || status_rc=$?
	git -C "$tree" diff --cached --quiet 2>/dev/null || cached_rc=$?
	git -C "$tree" ls-files --others --exclude-standard >/dev/null 2>&1 || others_rc=$?
	unset GIT_DIR GIT_WORK_TREE

	if [ "$verb" != UNKNOWN ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s got %s, want UNKNOWN   [%s]\n' "$label" "${verb:-<empty>}" "$detail"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s UNKNOWN %s\n' "$label" "$detail"
	if [ -z "$status" ] && [ "$status_rc" -gt 1 ]; then
		printf '        THE EXPRESSION THIS REPLACES ANSWERED CLEAN HERE: `status --porcelain`\n'
		printf '        exited %s with no output and `2>/dev/null` hid the reason, so the tick\n' "$status_rc"
		printf '        would have worked in this tree. This is the direction that costs the work.\n'
	fi
	if [ "$cached_rc" -eq 0 ]; then
		printf '        `diff --cached` answered clean while `ls-files --others` exited %s: a read\n' "$others_rc"
		printf '        that cannot open this tree still reports on it, and the verdict took none of\n'
		printf '        it. The exit statuses are what refuse here, not the diff itself.\n'
	fi
	return 0
}

poisoned_tree "a tree with no readable repo" "$work/poison-a/tree" \
	"$work/poison-a/tree/.git" "$work/poison-a/tree"
poisoned_tree "a GIT_DIR pair from elsewhere" "$work/poison-b/tree" \
	"$repo/.git" "$work/poison-b/no-such-work-tree"

# A repository whose global ignore file git cannot use -- `core.excludesFile` aimed at a directory, a
# typo in a config the supervisor never sets and cannot see, inherited by every `git -C` it runs
# because it is configuration and not per-tree state.
#
# What that does to the dirt test depends on the FILESYSTEM the fixture sits on, so the leg asks git
# which world it is in before it asserts anything. Measured on this box's git 2.53.0 with only
# `$TMPDIR` moved, with a file in the tree that only the global file would hide:
#
#   excludesFile            dir st_size   git status --porcelain        the verdict
#   a directory, tmpfs             40     128, prints NOTHING           UNKNOWN
#   a directory, btrfs              0     0, lists that file            DIRTY
#
# ...and the discriminator is not the filesystem alone. A directory's `st_size` is the size of its own
# entry data, so these two rows describe an EMPTY directory; put one entry in and the size -- and the
# verdict -- change on both filesystems (measured at 8015951 with `stat -c %s`, an entry named `x` and
# the same entry named `inside`):
#
#   the directory            empty   `x`   `inside`
#   btrfs                       0      2      12
#   tmpfs                      40     60      60
#
# So the second row is really "an empty directory on a filesystem that gives empty directories no
# size", and the same mistyped path refuses the moment it contains anything, btrfs included. The
# fixture's directory is empty, which is the whole reason the review box answered row two.
#
# git's `add_patterns()` opens the exclude file, `fstat`s it and branches on `st_size`: 0 is taken for
# an empty list and returns; any other size reaches `read_in_full()` on a directory fd, which is
# EISDIR and a 128 -- `fatal: cannot use %s as an exclude file`. So the refusal is a filesystem
# property wearing a git property's clothes, and the
# shipped claim that `status --porcelain` "exits 128 printing nothing" for this shape is true only
# where directories have a size. No shape of `core.excludesFile` is refused portably -- ENOENT,
# ENOTDIR and EACCES are all tolerated on 2.53.0 -- so the leg cannot be repaired by planting the
# same idea harder. It is repaired the way `planted()` repaired the stat leg: measure whether the
# plant made a read refuse, then assert only the verdict this box actually determined.
#
# The file only the global file would hide (`excluded-by-the-global-file.tmp`, deliberately absent
# from `.gitignore`) is what gives the second row a verdict at all. Without it the tree is clean on
# btrfs for a reason the plant has nothing to do with, and a leg that passes there certifies the
# CLEAN it was written to refuse. With it, the second row asserts the FALSE HALT direction the same
# plant produces: the global patterns are gone, the file is named as untracked, and the pass stops
# over work that is not work -- which is what the halt's sentence has to carry a reason for.
#
# Which read refuses first is a property of the git, not a promise, so every arm checks its own
# status; that also means no single arm here is pinned on its own, and deleting any one of the five
# checks has to be caught by the verdict as a whole.
excludes_reads() { # repo -> sets EXCLUDE_READS and EXCLUDE_WHY; 0 when the plant made at least one refuse
	local arm rc any=1
	EXCLUDE_READS=''
	EXCLUDE_WHY=0
	for arm in refresh cached diff unmerged others; do
		rc=0
		: >"$work/excl-err"
		case "$arm" in
		refresh) git -C "$1" update-index --refresh >/dev/null 2>>"$work/excl-err" || rc=$? ;;
		cached) git -C "$1" diff --cached --quiet >/dev/null 2>>"$work/excl-err" || rc=$? ;;
		diff) git -C "$1" diff --quiet >/dev/null 2>>"$work/excl-err" || rc=$? ;;
		unmerged) git -C "$1" ls-files --unmerged >/dev/null 2>>"$work/excl-err" || rc=$? ;;
		others) git -C "$1" ls-files --others --exclude-standard >/dev/null 2>>"$work/excl-err" || rc=$? ;;
		esac
		EXCLUDE_READS="$EXCLUDE_READS $arm=$rc"
		if [ "$rc" -gt 1 ]; then
			any=0
			# Did the refusal come with a reason, or is git silent here? Asked, because the leg is about
			# to assert that a reason reaches the operator, and a git that refuses without saying why
			# leaves nothing to assert -- the same bargain `planted()` struck for the stat leg.
			if [ -s "$work/excl-err" ]; then EXCLUDE_WHY=1; fi
		fi
	done
	return "$any"
}

git -C "$repo" config core.excludesFile "$work/excludes-is-a-directory"
mkdir -p "$work/excludes-is-a-directory"
printf 'only a global ignore file would hide this\n' >"$repo/excluded-by-the-global-file.tmp"
excl_status=""
excl_status_rc=0
excl_status=$(git -C "$repo" status --porcelain 2>/dev/null) || excl_status_rc=$?
if excludes_reads "$repo"; then
	if [ "$EXCLUDE_WHY" = 1 ]; then
		# The exit code alone is what `2>/dev/null` used to hand the operator: "exited 128" says
		# something refused and nothing about what or where. `git said:` is this repository's own marker,
		# asserted rather than git's wording, so the leg pins the carrying and not the phrasing.
		expect "an exclude file git refused" "$repo" UNKNOWN "" 'git said:'
		expect_halt "an exclude file git refused" "$repo" HALT 'git said:'
	else
		expect "an exclude file git refused silently" "$repo" UNKNOWN
		printf '        note: this git refused without printing a reason, so there is none to carry and\n'
		printf '        the leg asserts the verdict alone.\n'
	fi
	printf '        exit status of each read the verdict makes: %s\n' "${EXCLUDE_READS# }"
	if [ -z "$excl_status" ] && [ "$excl_status_rc" -gt 1 ]; then
		printf '        `status --porcelain` exited %s printing nothing: the replaced expression and\n' "$excl_status_rc"
		printf '        the diff-plus-untracked prescription both answer CLEAN on a tree whose state\n'
		printf '        git would not report. Only a verdict that checks statuses refuses.\n'
	fi
else
	expect "an exclude file git swallowed" "$repo" DIRTY "" untracked:
	printf '        exit status of each read the verdict makes: %s\n' "${EXCLUDE_READS# }"
	printf '        note: on %s a directory reports st_size %s, so git read the exclude file as an\n' \
		"$(stat -f -c %T -- "$work/excludes-is-a-directory")" \
		"$(stat -c %s -- "$work/excludes-is-a-directory")"
	printf '        empty list and refused nothing. Nothing was unreadable to git on this box, so the\n'
	printf '        leg asserts only what it did determine here: the operator'"'"'s global patterns are\n'
	printf '        gone and the file only they would hide is named as untracked. That is the FALSE\n'
	printf '        HALT direction -- the pass stops over work that is not work, with no warning from\n'
	printf '        git to say why. The refusal this leg exists to pin is unreachable on this\n'
	printf '        filesystem, and this note is the honest statement of that, not a green leg.\n'
fi

# ...unless the exclude file is one git cannot open at all, which is the same dropped patterns WITH a
# reason, on every filesystem there is. Measured on git 2.53.0 in this fixture, with one file that only
# the global ignore file would hide, and the five reads run the way the verdict runs them:
#
#   excludesFile          the five reads   `status --porcelain`            git's stderr
#   a `chmod 000` file    all rc=0         `?? excluded-by-the-global…`    `warning: unable to access
#                                                                          '…': Permission denied`
#   a symlink to itself   all rc=0         the same listing                the same warning, with
#                                                                          'Too many levels of symbolic links'
#   a dangling symlink    all rc=0         the same listing                nothing at all
#   a missing path        all rc=0         the same listing                nothing at all
#
# So the loop is planted rather than the mode bits: `chmod 000` is invisible to root and the leg the
# unreadable-file arm carries is already skipped there, while ELOOP catches whoever runs this. Either
# way the EXIT STATUS says nothing is wrong -- and since #232 that is no longer the whole story, because
# a read that answers at 0 while printing `warning: unable to access '…'` is now read as an incomplete
# read and the verdict comes back UNKNOWN, not the DIRTY this leg used to assert. Both halt the pass;
# what changed is the sentence and the reason for it. It used to name the file the operator had told git
# to ignore and tell them to commit or discard it, which is advice nobody can take; it now names the
# file git could not read, which is. The warning remains the only thing in the whole run that says why
# the queue stopped, and it used to be thrown away by the same `2>/dev/null` that turned a 128 into a
# clean tree. Asserted in both places it has to land: the verdict's line, and `factory/HALT`, which is
# the whole of what a person finds when the pass is stopped. What is genuinely NEW here is the halt on a
# tree that is clean apart from the unreadable config -- that one used to proceed -- and the two
# completeness legs in the loop above, plus the sixteen real trees read the four non-writing ways
# before this paragraph was written to check that nothing already on this box trips it -- 64 reads, all
# silent. The refresh is kept out of that audit on purpose: it rewrites `.git/index`, and a worktree on
# this box may belong to a person working in it.
ln -s excludes-is-a-loop "$work/excludes-is-a-loop"
git -C "$repo" config core.excludesFile "$work/excludes-is-a-loop"
excl_warn=""
git -C "$repo" ls-files --others --exclude-standard >/dev/null 2>"$work/excl-warn" || true
excl_warn=$(head -n 1 "$work/excl-warn")
if [ -n "$excl_warn" ]; then
	expect "an exclude file git warned about" "$repo" UNKNOWN "" 'git said:'
	expect_halt "an exclude file git warned about" "$repo" HALT 'git said:'
	check "the reason names the exclude file" verdict_names "$repo" 'excludes-is-a-loop'
	printf '        git said `%s`, and the halt now says it back: the operator can see which file\n' "$excl_warn"
	printf '        to fix. It no longer tells them to commit a file they had ignored, because #232\n'
	printf '        made "answered 0 with a warning" a refusal rather than a finding.\n'
else
	expect "an exclude file git warned about" "$repo" DIRTY "" untracked:
	printf '        note: this git dropped the patterns saying nothing, so there is no reason to\n'
	printf '        carry, nothing is incomplete by the rule above, and the leg asserts the verdict\n'
	printf '        alone -- the false halt on the ignored file, which is what it always was.\n'
fi
git -C "$repo" config --unset core.excludesFile


# Nobody writes the refused spelling again, because nothing at run time would say so. That spelling
# exits 129 printing its usage on stderr, and behind the `>/dev/null 2>&1 || true` every one of these
# calls carries it is indistinguishable from a refresh that ran: the verdict stays correct (its own
# refresh is spelled right), and the probe quietly stops settling anything. Measured on git 2.53.0:
#
#     git update-index --quiet --refresh   -> 129, stderr `error: unknown option 'quiet'`
#     git update-index -q --refresh        -> 0
#     git update-index --refresh           -> 0
#
# Worth the leg for the other direction too: the same option written into `factory_tree_dirt` would
# make 129 its first read's answer, so every tree in the pass -- every clean one included -- would
# come back UNKNOWN and halt. One character, and the queue stops for all of them.
#
# The pattern is built so the line that defines it cannot match itself: the literal inside this file
# is followed by a quote, not by whitespace, and the control's copy is assembled from two arguments.
#
# Everything from the first `#` is cut before the test, so the check asks about code and not about
# prose. It has to: two of the three lines this leg first flagged were comments that named the bad
# spelling to explain it, and a guard that refuses a comment is a guard that gets widened away
# inside a week -- H-0040 is that lesson already, learned on this repository's other gate.
bad_refresh_calls() { # dir
	# `|| true` is load-bearing, not tidiness. The step runs `set -euo pipefail`, so a pipeline whose
	# FIRST command fails fails as a whole, and callers take the status into an assignment --
	# `hits=$(bad_refresh_calls "$root")` -- where errexit kills the script at that line: no FAIL line,
	# no tally, exit 1, and the gate has stopped running in silence. A scan whose subject is absent must
	# answer "nothing", which is a status of 0. Today the first grep matches only because this
	# repository's comments quote the bad spelling; delete those comments and the guard itself goes
	# missing. `scans_cannot_kill_the_step` below is the leg that keeps it true.
	grep -rnE --exclude-dir=.git --exclude-dir=__pycache__ \
		--include='*.sh' --include='*.py' --include='Makefile' --include='*.spec' \
		-- 'update-index[[:space:]][^|;&]*--quiet' "$1" 2>/dev/null |
		awk '{ code = $0; sub(/#.*/, "", code); if (code ~ /update-index[ \t][^|;&]*--quiet/) print }' |
		head -n 5 || true
}

refused_refresh_spelling() {
	local label="no refresh git refuses" root hits
	root=$(cd -- "$HERE/.." && pwd)
	hits=$(bad_refresh_calls "$root")
	if [ -n "$hits" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a shipped script asks git the refused way, which exits 129 into a\n' "$label"
		printf '          `2>/dev/null || true` and reads exactly like a refresh that ran:\n'
		printf '%s\n' "$hits" | while IFS= read -r hit; do printf '            %s\n' "$hit"; done
	else
		pass=$((pass + 1))
		printf '  ok    %-34s every shipped refresh is the spelling git accepts\n' "$label"
	fi

	# The control. A checker that cannot see the thing certifies the absence of nothing, so it is
	# handed the bad spelling in a scratch directory -- outside the repository, so the check above
	# stays an honest statement about what is shipped.
	mkdir -p "$work/spelling"
	printf '%s %s\n' 'git -C "$tree" update-index' '--quiet --refresh >/dev/null 2>&1 || true' \
		>"$work/spelling/planted.sh"
	if [ -n "$(bad_refresh_calls "$work/spelling")" ]; then
		printf '        control: the same check does see the spelling when it is planted, so the\n'
		printf '        clean answer above is the check working and not the check being blind.\n'
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s the check did not see a bad spelling planted for it, so its\n' "control: $label"
		printf '          silence about the repository means nothing. Fix the pattern.\n'
	fi
	return 0
}
refused_refresh_spelling

# The dirt test this branch deleted, refused by its own text -- in every shipped script, not only in
# the copies of the predicate.
#
# The shipped-text guard used to look for two shapes: a halting call site that drops `|| return $?`,
# and a second copy of the predicate named `dirt_rc` or `tree_is_dirty`. Both were drawn from the one
# bug report this branch answers, and a scan drawn from a bug report is a scan for that bug. Measured
# on the head commit of #231 as it was filed: `factory/factory.sh` held no `status --porcelain`, so
# the scan was green while the file held the expression the branch exists to delete, written as
#
#     if [ -n "$(git -C "$tree" status --porcelain 2>/dev/null)" ]; then return 4; fi
#
# which is the same hole the ticket filed -- it answers a stat-cache question, and on the shapes the
# exclude leg measures it exits 128 printing nothing -- in a halting path, and nothing in this file
# could see it. That is how #228 was filed in the first place; a guard that cannot recognise the
# original crime coming back has not retired anything.
#
# The probe is exempt and says so: it has to keep asking the question the shipped code is forbidden to
# ask, because printing what the old expression answers is the only way the legs show the replaced
# behaviour was wrong rather than merely different. Comment lines are cut before the test for the same
# reason `bad_refresh_calls` cuts them -- this file's own prose names the expression to explain why it
# is refused, and a guard that refuses a quotation is a guard that gets widened away (H-0040).
naive_dirt_tests() { # dir -> shipped lines under factory/ that ask git the stat question
	if [ ! -d "$1/factory" ]; then
		# Loud, not empty. A scan pointed at a directory that is not there answers "no hits", and an
		# absence check that cannot tell an empty room from a locked one certifies nothing. One test
		# covers the count and the path the grep takes, so the two cannot drift apart.
		printf 'no factory/ directory under %s -- the scan has nothing to read\n' "$1"
		return 0
	fi
	# `|| true` for the reason in `bad_refresh_calls`: no match is an answer, not a failure, and the
	# caller's assignment would otherwise end the step before it can print the ok.
	grep -rn --include='*.sh' --exclude-dir=.git -- 'status --porcelain' "$1/factory" 2>/dev/null |
		grep -v 'factory/selftest\.sh:' |
		awk '{ code = $0; sub(/#.*/, "", code); if (code ~ /git[^|;&]*status --porcelain/) print }' |
		head -n 5 || true
}

# A gate that can be killed by the shape of the tree it is reading is not a gate. Both shipped-text
# scans are invoked as `hits=$(scan "$dir")`, and under `set -euo pipefail` a scan whose first grep
# finds nothing returns non-zero -- so the assignment ends the script at that line, with no FAIL line
# and no tally. This asks each scan directly for its status on a tree holding one ordinary script and
# nothing to find, in a subshell so that a failing one reports its status instead of ending the run.
# Measured before the `|| true` was added: this leg is red with exit 1 for both scans, which is the
# silent death it exists to catch.
scans_cannot_kill_the_step() { # -> 0 when every shipped-text scan answers 0 on a tree with no matches
	local fn quiet rc=0 bad=''
	quiet=$work/no-match/factory
	mkdir -p "$quiet"
	printf '%s\n' '#!/usr/bin/env bash' 'true' >"$quiet/quiet.sh"
	for fn in bad_refresh_calls naive_dirt_tests; do
		rc=0
		( "$fn" "$work/no-match" >/dev/null 2>&1 ) || rc=$?
		[ "$rc" = 0 ] || bad="${bad:+$bad, }$fn exited $rc"
	done
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a scan with nothing to find ends the step: %s. The\n' "no scan can kill the step" "$bad"
		printf '          assignment `hits=$(…)` under `set -euo pipefail` is where it dies, so\n'
		printf '          the gate stops running and prints neither a FAIL line nor a tally.\n'
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s a scan with nothing to find answers 0 and the step goes on\n' "no scan can kill the step"
}
scans_cannot_kill_the_step

naive_dirt_test_refused() {
	local label="no stat-question dirt test" root hits
	root=$(cd -- "$HERE/.." && pwd)
	hits=$(naive_dirt_tests "$root")
	if [ -n "$hits" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a shipped script decides a halt from `status --porcelain`, which asks\n' "$label"
		printf '          a stat-cache question and, on the exclude-file shapes measured above,\n'
		printf '          exits 128 printing nothing -- the hole #228 was filed for:\n'
		printf '%s\n' "$hits" | while IFS= read -r hit; do printf '            %s\n' "$hit"; done
	else
		pass=$((pass + 1))
		printf '  ok    %-34s every halting path asks the content verdict\n' "$label"
	fi

	# Two controls, opposite polarities, both planted outside the repository so the answer about the
	# repository stays an honest statement about what is shipped. The first is the expression this
	# branch deleted from `factory/factory.sh`, verbatim: a scan that cannot see it is blind, and its
	# silence about the tree would mean nothing.
	mkdir -p "$work/naive/factory"
	printf '%s\n' '#!/usr/bin/env bash' \
		'# a halting path that went back to the stat question' \
		'if [ -n "$(git -C "$tree" status --porcelain 2>/dev/null)" ]; then return 4; fi' \
		>"$work/naive/factory/planted.sh"
	if [ -z "$(naive_dirt_tests "$work/naive")" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the scan did not see the deleted expression planted for it, so its\n' "control: $label"
		printf '          silence about the repository means nothing. Fix the pattern.\n'
	else
		printf '        control: the expression this branch deleted is refused when it is planted in a\n'
		printf '        shipped script, so the ok above is the check working and not the check being blind.\n'
	fi

	# The second is the same expression inside a comment. Refusing prose is how this guard gets deleted:
	# the file that explains a rule would then be the file the rule stops.
	mkdir -p "$work/naive-prose/factory"
	printf '%s\n' '#!/usr/bin/env bash' \
		'# this used to be `if [ -n "$(git status --porcelain)" ]`, and that is the bug' \
		'factory_tree_halt TICK-HALTED "$unit" "$tree" || return $?' \
		>"$work/naive-prose/factory/prose.sh"
	if [ -n "$(naive_dirt_tests "$work/naive-prose")" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the scan refuses a comment that only quotes the expression, so it is\n' "control: $label"
		printf '          asking about prose and will be widened away inside a week (H-0040).\n'
	else
		printf '        control: the same expression inside a comment is not refused, so the guard\n'
		printf '        reads code and not prose.\n'
	fi
	return 0
}
naive_dirt_test_refused


# The step's own invocation, pinned. Nothing in this repository referenced `factory/` before this
# change -- `grep -rn factory Makefile .github/workflows/` on `feat/factory-harness` returns nothing
# and there is no step-manifest checker (`git log --all -S'check-verify.sh'` is empty) -- so this file
# is the dirt verdict's only gate and the single line that invokes it would itself be unpinnable. The
# repository already has the rule for exactly this, in the verify recipe's own comment on the
# screenshot manifest: "a gate whose invocation can be deleted silently is a suggestion, and the
# cheapest way to pass a check is to stop calling it". So deleting the step from `verify:` makes the
# step itself refuse.
verify_runs_this() { # makefile -> 0 when the `verify:` recipe invokes this file
	awk '/^verify:/{inr=1; next} inr && /^[^ \t]/{inr=0} inr' "$1" | grep -q 'factory/selftest\.sh'
}

wired_into_verify() {
	local label="the step is wired into make verify" makefile=$HERE/../Makefile stripped
	if [ ! -f "$makefile" ]; then
		printf '  SKIP  %-34s no Makefile above %s\n' "$label" "$HERE"
		return 0
	fi
	if verify_runs_this "$makefile"; then
		pass=$((pass + 1))
		printf '  ok    %-34s invoked from the verify recipe\n' "$label"
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s nothing under `verify:` runs this file, so nothing executes it.\n' "$label"
		printf '          A guard that runs only when somebody remembers it is a guard whose evidence\n'
		printf '          nobody can reproduce: add `bash factory/selftest.sh` to the verify recipe.\n'
	fi

	# The control, in the opposite polarity: the same scan of the same recipe with the step's line
	# deleted has to say no. If it still says yes the pattern is matching something else in the
	# recipe and the ok above is this file certifying itself out of the goodness of a wildcard.
	mkdir -p "$work/wiring"
	stripped=$work/wiring/Makefile
	sed '/factory\/selftest\.sh/d' "$makefile" >"$stripped"
	if verify_runs_this "$stripped"; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the scan still finds the step after its line is deleted, so it\n' "control: $label"
		printf '          matches something else in the recipe and the ok above means nothing.\n'
	else
		printf '        control: the same scan says the step is gone once its line is deleted, so\n'
		printf '        the ok above is the check working and not the check being blind.\n'
	fi
	return 0
}
wired_into_verify
halt_call_sites_shaped

# --------------------------------------- the marker each verb leaves in the operator's hand (#237)
#
# `#237` counts two halt writers that left the operator different sentences. The conflict one is in the
# ticket: `a working tree was found dirty and the supervisor will not touch it: <tree>` -- the tree, and
# nothing about how to resume. The tick's ended `… resolve the tree (commit it to its branch, or discard
# it on purpose) … rm factory/HALT …`. The queue was stopped for eleven hours on the first of those,
# because the marker is the whole of what whoever finds a halted queue reads before they act, and it
# does not say what to do.
#
# H-0044 unified the writers, so both verbs reach the same `printf` in `factory_tree_halt` today. That
# is a property of this revision's source and not one this file kept: `expect_halt` drove both verbs and
# read the marker from the tick's call only, then `rm -f`'d the conflict pass's unread -- its own comment
# argued that "reading the same string twice would buy a leg that can only fail twice". The premise is
# today's source; the conclusion is a suite that stays green while the merge path hands out a different
# instruction, which is the state #237 was filed for and which H-0044's entry describes in the past
# tense. A drift cannot be caught by a leg that does not look at the drifted thing.
#
# So the comparison is a function (`halt_pair_problems`, above) and the legs that already drive both
# verbs now run it. What is here is the evidence that it can say the other word. The plants are
# behavioural, not source mutations, and that is the only shape that works: one edit to the shared
# `printf` changes both verbs at once, so the tick's own read fires first and nothing is learned about
# the conflict read. To prove the conflict marker is consulted, the two verbs have to be made to
# disagree -- so the shipped guard runs unchanged for both verbs and the conflict verb's marker is then
# rewritten, exactly as a second conflict-specific writer would. Same tree, same guard, same order; the
# only difference between the four rows is what is in the file afterwards.
po_s='' po_n=0
halt_pair_of() { # verb tree -> the marker that verb leaves, in $po_s (joined) and $po_n (lines)
	po_s='' po_n=0
	rm -f -- "$FACTORY_HALT"
	factory_tree_halt "$1" selftest "$2" >"$work/guard.out" 2>&1 || true
	if [ -e "$FACTORY_HALT" ]; then
		po_s=$(tr '\n' ' ' <"$FACTORY_HALT")
		po_n=$(wc -l <"$FACTORY_HALT" | tr -d '[:space:]')
	fi
	return 0
}

# halt_pair_planted MODE TREE -> `halt_pair_problems` over the pair the SHIPPED guard leaves, with MODE
# applied to the conflict pass's marker afterwards. `same` is the shipped state and the assertion; the
# other three are the arms, each named by the needle its caller requires.
halt_pair_planted() { # mode tree
	local mode=$1 tree=$2 s1='' n1=0 s2='' n2=0
	halt_pair_of TICK-HALTED "$tree"
	s1=$po_s
	n1=$po_n
	halt_pair_of CONFLICT-HALTED "$tree"
	s2=$po_s
	n2=$po_n
	case "$mode" in
	drift)
		# The ticket's `:339`, verbatim in shape, written over the marker the shipped guard just made:
		# the tree, and no resume step. This is what the pre-H-0044 world looks like, and what any
		# future conflict-specific writer reintroduces.
		printf '%s\n' "a working tree was found dirty and the supervisor will not touch it: $tree" \
			>"$FACTORY_HALT"
		;;
	vanished)
		# Halts the queue with the exit code and writes nothing: `factory_halted()` is a file test, so
		# the next unit walks past a halt that stopped nothing.
		rm -f -- "$FACTORY_HALT"
		;;
	nonewline)
		# The one state where the two sentences are the same WORDS and the files are not: a `printf` that
		# loses its `\n`. `tr` cannot see it -- both join to the same string -- so it is the count arm's
		# own plant, and the reason the counts are asked instead of inferred from the sentence.
		printf '%s' "$s2" >"$FACTORY_HALT"
		;;
	same) : ;;
	esac
	if [ -e "$FACTORY_HALT" ]; then
		s2=$(tr '\n' ' ' <"$FACTORY_HALT")
		n2=$(wc -l <"$FACTORY_HALT" | tr -d '[:space:]')
	else
		s2=''
		n2=0
	fi
	halt_pair_problems "$s1" "$n1" "$s2" "$n2"
}

halt_markers_agree() {
	local label='both halts leave one marker' tree=$repo out="" bad="" mode="" needle=""
	local body="" stripped="" plant_out="" got=""

	reset_tree "$tree"
	printf 'ALPHA\nbeta\ngamma\n' >"$tree/tracked.txt"

	# The shipped state: one instruction, whichever path stopped. Everything the operator needs has to
	# be in the marker the merge path leaves, and this is the row that says it is. Written to a file
	# rather than a command substitution on purpose: a substitution runs the plant in a subshell and the
	# marker the plant left is held in `$po_s`/`$po_n`, which the parent would never see -- measured,
	# the row below reading an empty pair and reporting "nothing to compare" for a run that had written
	# both markers.
	plant_out=$work/halt-pair-same.out
	halt_pair_planted same "$tree" >"$plant_out"
	out=$(cat -- "$plant_out")
	if [ -n "$out" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the two halt verbs leave different things to read:\n' "$label"
		printf '%s\n' "$out" | sed 's/^/          /'
	elif [ -z "$po_s" ] || [ "$po_n" != 1 ]; then
		# The pair check says "no disagreement" just as happily when neither verb wrote anything. A leg
		# whose ok means "identical" has to refuse the identical-and-absent case or it is certifying an
		# empty pair, and po_s/po_n are the conflict pass's own last read.
		fail=$((fail + 1))
		printf '  FAIL  %-34s the check is silent because there is nothing to compare: the conflict\n' "$label"
		printf '          pass left a %s-line marker holding %s\n' "${po_n:-nothing}" "${po_s:-<empty>}"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s one sentence, %s line, both verbs\n' "$label" "$po_n"
	fi

	# The arms, in the polarity every check in this file carries: each plant has to be named by the arm
	# it is here for, or the ok above is the comparison being blind.
	for mode in drift vanished nonewline; do
		case "$mode" in
		drift) needle='different markers' ;;
		vanished) needle='left no HALT file' ;;
		nonewline) needle='lines, and the sentences match' ;;
		esac
		out=$(halt_pair_planted "$mode" "$tree")
		case "$out" in
		*"$needle"*) : ;;
		*) bad="${bad:+$bad; }$mode: ${out:-<no problem reported>}" ;;
		esac
	done
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a planted disagreement was not flagged, so the ok above is the\n' "control: $label"
		printf '          comparison being blind, not the two verbs agreeing:\n'
		printf '            %s\n' "$bad"
	else
		printf '        control: the marker rewritten with the ticket'"'"'s resume-less sentence, the\n'
		printf '        marker deleted, and the marker written without its final newline are each named\n'
		printf '        by their own arm, so the ok above is the comparison separating the states.\n'
	fi

	# The other half of the same obligation: the legs have to actually run this. Twenty legs drive both
	# verbs over planted trees and none of them says out loud that the pair is what they check, so the
	# wiring is asked of the shipped text -- with a control that deletes the call and requires the
	# question to change its answer.
	body=$(awk '/^expect_halt\(\) \{/{f=1} f{print} f && /^\}/{exit}' "$HERE/selftest.sh")
	stripped=$work/halt-pair-unwired.sh
	printf '%s\n' "$body" | sed '/halt_pair_problems/d' >"$stripped"
	if ! printf '%s\n' "$body" | grep -q 'halt_pair_problems'; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s expect_halt never calls it, so every leg above that drives both\n' "wiring: $label"
		printf '          verbs still reads the tick'"'"'s marker only and this whole section is prose.\n'
	elif printf '%s\n' "$stripped" | grep -q 'halt_pair_problems'; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the scan still finds the call after every line naming it is\n' "control: wiring: $label"
		printf '          deleted, so it matches something else and its ok means nothing.\n'
	else
		printf '        wiring: every expect_halt leg runs the pair check, and deleting the call is\n'
		printf '        reported by the same predicate (the stripped copy is %s).\n' "${stripped##*/}"
	fi

	reset_tree "$tree"
	rm -f -- "$FACTORY_HALT"
	return 0
}
halt_markers_agree

# ------------------------------------------------- the quarantine, and the halt that follows it
#
# Issue #248 measured what a dirty worktree used to cost: the tick that died on `issue-247` left four
# modified paths, and because `factory_halted()` is read before triage, 22 units and 15h57m of queue
# went past printing one true sentence into a journal nobody was watching. `factory_tree_stop` is the
# response now -- mirror the tree, clean it, let the rest of the queue run -- and the halt is what is
# left for the cases where that cannot be done for certain.
#
# The legs below drive that function over planted dirt and assert the two things the halt could never
# assert: that the work still exists afterwards *somewhere readable*, and that somebody is told when
# the queue really does stop. Each one has its opposite planted beside it, because an assertion that
# cannot say the other word is not measuring anything:
#
#   the mirror is complete      a tree with one edit and one untracked file has to produce a patch
#                               naming BOTH; the untracked-only leg is the case a `git diff` loses
#                               entirely, so a mirror written from the working tree passes the first
#                               leg and fails that one.
#   a refusal touches nothing   an uncreatable mirror directory must leave the tree exactly as dirty
#                               as it was and halt anyway. This is the arm that proves the cleaner
#                               cannot eat work, and it is the only reason the cleaner is allowed.
#   the streak halts            a second quarantine with no tick between them stops the queue, and the
#                               leg after it shows `TICK-START` bringing the counter back down -- so
#                               the streak leg is not a leg that simply always halts.
#   a rehearsal rehearses       `--dry-run` returns the halt's answer while touching nothing at all,
#                               including the marker. A dry run that wrote `factory/HALT` would halt
#                               the real queue from a demonstration.
#   a halt speaks               the notice posts, is throttled, and says so when the post fails --
#                               with the failure leg asserting the ledger is NOT stamped, because a
#                               stamped failure is a halt that never tells anyone twice.
#
# FACTORY_AT_RISK is redirected to the fixture before the first quarantine and never left at its
# default: the default is a real directory holding the only copies of real work, and a probe that
# wrote there would be a probe that silently tidied the thing it exists to describe.
FACTORY_AT_RISK=$work/at-risk
mkdir -p "$FACTORY_AT_RISK"

q_gh=$work/qbin
q_rec=$work/gh-calls
mkdir -p "$q_gh"
cat >"$q_gh/gh" <<'QGHS'
#!/usr/bin/env bash
# Fixture gh for the halt-notice legs. It records the call, keeps a copy of the body it was handed,
# and exits as $Q_GH_RC says. Anything that is not `issue comment` exits 9: a shim that answers `[]`
# to a call nobody planned for turns a leg green without exercising anything (CLAIMSHIM's rule, and
# the same reason).
set -u
rec=${Q_GH_REC:?Q_GH_REC names the record file}
printf '%s\n' "$*" >>"$rec"
if [ "${1:-}" = issue ] && [ "${2:-}" = comment ]; then
	prev=""
	for a in "$@"; do
		if [ "$prev" = --body-file ]; then
			cp -- "$a" "$rec.body" 2>/dev/null || true
		fi
		prev=$a
	done
	exit "${Q_GH_RC:-0}"
fi
exit 9
QGHS
chmod +x "$q_gh/gh"

q_state() { # tree -> clean tree, no marker, no stale stash, empty journal; the LEDGER IS LEFT ALONE
	local tree=$1
	rm -f -- "$FACTORY_HALT"
	reset_tree "$tree"
	# The exclude-file legs above leave `core.excludesFile` pointing at a symlink loop, and since #232
	# a read that prints `warning: unable to access` is an incomplete read: every verdict in this tree
	# answers UNKNOWN from there on. Measured -- every quarantine leg below then reported
	# `quarantine refused: git stash exited 0 and the tree cannot be read back clean`, which is the
	# harness being right and the fixture being poisoned. These legs are about a tree with work in it, so
	# the config the other legs planted is taken back. (It is also a fact worth knowing on its own: the
	# quarantine refuses rather than stashing into a tree git will not read back, so a unit whose halt
	# says "cannot be read back clean" has an exclude-file problem, not a dirty-tree problem.)
	git -C "$tree" config --unset core.excludesFile >/dev/null 2>&1 || true
	git -C "$tree" stash clear >/dev/null 2>&1 || true
	mkdir -p "$FACTORY_LOG"
	: >"$FACTORY_LOG/supervisor.log"
}

q_reset() { # tree [unit] -> q_state plus that unit's ledger, for a leg that starts from nothing
	local tree=$1 unit=${2:-selftest}
	q_state "$tree"
	factory_ledger_clear "$unit" quarantine-count
	factory_ledger_clear "$unit" halt-notice
}

q_dirty() { # tree -> plant one edit and one untracked file, the pair a mirror has to survive
	printf 'quarantine me\n' >>"$tree/tracked.txt"
	printf 'nobody else has this\n' >"$tree/scratch-notes.txt"
}

q_dirt() { # tree -> how many paths git calls dirty (the fixture's own reading, never a verdict)
	local n=0
	n=$(git -C "$1" status --porcelain 2>/dev/null | grep -c .) || n=0
	printf '%s\n' "$n"
}

q_stash_is_ours() { # tree unit -> 0 when refs/stash exists and carries our own subject
	local s subj
	s=$(git -C "$1" rev-parse -q --verify refs/stash 2>/dev/null) || return 1
	subj=$(git -C "$1" log -1 --format=%s "$s" 2>/dev/null)
	# Same substring rule as the guard: git writes the subject as `On <branch>: <message>`.
	case "$subj" in *"supervisor quarantine $2 "*) return 0 ;; esac
	return 1
}

# The mirror path, taken from the journal line the quarantine wrote (`… stash=<sha> mirror=<path>`).
# The first version of this helper took the newest file in the box, and that is not the same thing: the
# names sort as `<tree>-quarantine-<second>-<stash sha>.patch`, so two quarantines in one second sort
# by stash sha and a leg could grep a previous leg's patch and call it a pass. Asking the journal is
# also the better contract -- it asserts the harness told the reader where the copy is.
q_mirror_of() { # -> path from the newest TREE-QUARANTINED journal line, empty when it names none
	local line="" p=""
	line=$(grep -F 'TREE-QUARANTINED' "$FACTORY_LOG/supervisor.log" 2>/dev/null | tail -n 1) || true
	[ -n "$line" ] || {
		printf '\n'
		return 0
	}
	p=$(printf '%s\n' "$line" | sed -n 's/.*mirror=\([^ ]*\).*/\1/p')
	[ -n "$p" ] || printf '\n'
	printf '%s\n' "$p"
}

# How many mirrors exist, for the legs that have to say "no new file". An existence test on "a patch
# in the box" cannot tell a fresh mirror from one an earlier leg wrote, and that is exactly the
# difference a dry run is being asked about.
q_mirror_count() {
	local n=0
	n=$(find "$FACTORY_AT_RISK" -name '*-quarantine-*.patch' 2>/dev/null | grep -c .) || n=0
	printf '%s\n' "$n"
}

q_journal_has() { # needle -> 0 when the fixture journal carries it
	[ -s "$FACTORY_LOG/supervisor.log" ] || return 1
	grep -qF -- "$1" "$FACTORY_LOG/supervisor.log"
}

# expect_quarantine LABEL TREE WANT [UNIT] [NEEDLES] [ATTEMPT] [WHY]
#   WANT is what the stop cost: `QUARANTINE` (attempt 1, the unit keeps its turn), `STREAK` (attempt 2
#   with FACTORY_STREAK_HALT=1 -- the pre-#341 queue-wide halt the knob still buys), `SKIP` (attempt 2
#   on the default: exit 6, the unit loses its turn, NO halt file and the pass carries on -- #341
#   demand 3), `HALT` (a quarantine that was refused), `UNREADABLE`, `PROCEED`, `DRYRUN`.
#   NEEDLES is a comma-separated list of paths the mirror has to contain -- the edit-and-untracked leg
#   asks for both, the untracked-only leg for one. Hard-coding both in the arm made that leg fail for
#   the wrong reason: it is the leg whose whole subject is a tree with nothing tracked to diff.
#   ATTEMPT is the value the streak counter is expected to hold afterwards.
#   WHY is for the HALT expectation only: a comma-separated list of substrings the journal's
#   `TREE-QUARANTINE-REFUSED` line has to carry, and therefore the name of the ARM that refused. With
#   nothing here a HALT leg asserts only that some refusal happened, and five of the six refusal arms
#   in `factory_tree_quarantine` catch each other's fall -- measured 10 Nov: making the
#   `cannot be created` arm inert left `no mirror, so no clean` printing ok, because the render arm two
#   lines below refused instead. Commas split, not spaces: the sentences carry spaces on purpose.
expect_quarantine() { # label tree want [unit] [needles] [attempt] [why]
	local label=$1 tree=$2 want=$3 unit=${4:-selftest} needles=${5:-tracked.txt} want_n=${6:-1}
	local why=${7:-}
	local rc=0 out="" before="" after_mirrors=0 before_mirrors=0 bad="" m="" want_rc=0 needle rest=""

	before=$(q_dirt "$tree")
	before_mirrors=$(q_mirror_count)
	out=$(factory_tree_stop TICK-HALTED "$unit" "$tree" 2>&1) || rc=$?
	after_mirrors=$(q_mirror_count)
	m=$(q_mirror_of)

	case "$want" in
	QUARANTINE)
		want_rc=0
		[ "$rc" = 0 ] || bad="the unit was stopped (exit $rc)"
		[ "$(q_dirt "$tree")" = 0 ] || bad="${bad:+$bad; }the tree is still dirty, so the pass could not have continued"
		[ ! -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }a HALT file was written, so every other unit stopped too"
		q_stash_is_ours "$tree" "$unit" || bad="${bad:+$bad; }nothing is in refs/stash under our own subject"
		# Not "one more file in the box": the patch is named `<tree>-quarantine-<second>-<stash>.patch`,
		# and re-quarantining identical bytes produces the same stash commit, so the honest second write
		# lands on the same path. Nothing is lost -- identical content, and the journal names the file
		# that exists -- so the arm asserts the named file is there, is not empty, and carries this leg's
		# own dirt. Counting files is kept for the arms whose claim is that NOTHING was written.
		[ -n "$m" ] || bad="${bad:+$bad; }the journal names no mirror path, so a reader cannot find the copy"
		if [ -n "$m" ]; then
			[ -f "$m" ] || bad="${bad:+$bad; }the mirror it names, $m, is not a file"
			[ -s "$m" ] || bad="${bad:+$bad; }the mirror $m is zero bytes -- a rescue that is an empty file"
			for needle in ${needles//,/ }; do
				grep -q -- "$needle" "$m" || bad="${bad:+$bad; }the mirror $m does not contain $needle"
			done
		fi
		q_journal_has "TREE-QUARANTINED $unit" || bad="${bad:+$bad; }the journal never says the tree was quarantined"
		q_journal_has "attempt=$want_n" ||
			bad="${bad:+$bad; }the journal never prints attempt=$want_n; the counter reads $(factory_ledger_get "$unit" quarantine-count)"
		[ "$(factory_ledger_get "$unit" quarantine-count)" = "$want_n" ] ||
			bad="${bad:+$bad; }the streak counter reads $(factory_ledger_get "$unit" quarantine-count), want $want_n"
		;;
	HALT)
		want_rc=4
		[ "$rc" = "$want_rc" ] || bad="the tick left $rc, want $want_rc"
		[ -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }no HALT file, so factory_halted() would not stop the pass"
		q_journal_has 'TREE-QUARANTINE-REFUSED' ||
			bad="${bad:+$bad; }the journal never says the quarantine was refused, so the halt looks like the old one"
		# Which arm refused, in its own words. The generic marker above says only that the function
		# stopped, and five of the six refusal arms refuse with the same shape -- so without this the
		# leg cannot tell that the arm it was written for was deleted and a later one caught the fall.
		rest=$why
		while [ -n "$rest" ]; do
			needle=${rest%%,*}
			if [ "$needle" = "$rest" ]; then rest=''; else rest=${rest#*,}; fi
			q_journal_has "$needle" ||
				bad="${bad:+$bad; }the refusal line names no '$needle', so any refusal would satisfy this leg"
		done
		[ "$after_mirrors" = "$before_mirrors" ] ||
			bad="${bad:+$bad; }it wrote a mirror anyway, so a refusal is not the honest arm"
		[ "$(q_dirt "$tree")" = "$before" ] ||
			bad="${bad:+$bad; }a refusal changed the tree: $before path(s) before, $(q_dirt "$tree") after -- the arm that cannot save the work must not move it"
		;;
	STREAK)
		want_rc=4
		[ "$rc" = "$want_rc" ] || bad="the tick left $rc, want $want_rc -- a halt that re-asks whether the tree is dirty after cleaning it evaporates here"
		[ -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }the second accident did not halt the queue"
		q_journal_has 'TREE-STREAK' || bad="${bad:+$bad; }the journal does not name the streak as the reason"
		q_journal_has 'TREE-QUARANTINED' || bad="${bad:+$bad; }the second quarantine was not journaled either"
		q_journal_has "attempt=$want_n" ||
			bad="${bad:+$bad; }the journal never counted this as attempt $want_n, so the streak is not being counted"
		[ "$(q_dirt "$tree")" = 0 ] || bad="${bad:+$bad; }the tree was left dirty while the queue was halted"
		# The work is in a stash AND named by the journal, so the halt is not the only copy.
		[ -n "$m" ] && [ -s "$m" ] || bad="${bad:+$bad; }the halt names no usable mirror, so the work is only in a stash"
		;;
	SKIP)
		# #341 demand 3. The streak is still read at attempt 2; what changed is its SCOPE, so this arm is
		# the STREAK arm with the two queue-wide consequences inverted -- a marker written and a pass
		# stopped are precisely what a preserved second accident may no longer cost. Exit 6 is the
		# dispatcher's word for "this unit keeps its row and loses this turn" (`factory.sh`'s
		# `TICK-SKIPPED`/`CONFLICT-DEFERRED` arms), and nothing here may satisfy itself on the STREAK
		# arm's sentences: the knob's line is asserted by the knob's own leg below.
		want_rc=6
		[ "$rc" = "$want_rc" ] ||
			bad="the tick left $rc, want $want_rc -- an attempt that still stops the queue is the outage this demand was filed against"
		[ ! -e "$FACTORY_HALT" ] ||
			bad="${bad:+$bad; }a mirrorable second quarantine wrote the halt marker, so every other unit stopped with it"
		q_journal_has 'UNIT-QUARANTINED' ||
			bad="${bad:+$bad; }the journal never says the unit lost its turn, so a pass that ran nothing here left no trace of it"
		q_journal_has 'others-continue' ||
			bad="${bad:+$bad; }the skip line does not say the queue carried on, which is the claim its reader needs"
		if q_journal_has 'TREE-STREAK'; then
			bad="${bad:+$bad; }the default printed the queue-wide escalation line -- that sentence belongs to FACTORY_STREAK_HALT=1"
		fi
		q_journal_has 'TREE-QUARANTINED' || bad="${bad:+$bad; }the second quarantine was not journaled either"
		q_journal_has "attempt=$want_n" ||
			bad="${bad:+$bad; }the journal never counted this as attempt $want_n, so the streak is not being counted"
		[ "$(factory_ledger_get "$unit" quarantine-count)" = "$want_n" ] ||
			bad="${bad:+$bad; }the streak counter reads $(factory_ledger_get "$unit" quarantine-count), want $want_n"
		[ "$(q_dirt "$tree")" = 0 ] || bad="${bad:+$bad; }the tree was left dirty while its unit was skipped"
		# The work is in a stash AND named by the journal. This is the precondition the whole scope change
		# rests on: narrowing the escalation to one unit is only honest when that unit kept its bytes.
		q_stash_is_ours "$tree" "$unit" || bad="${bad:+$bad; }nothing is in refs/stash under our own subject"
		[ -n "$m" ] && [ -s "$m" ] || bad="${bad:+$bad; }the skip names no usable mirror, so the work is only in a stash"
		;;
	UNREADABLE)
		# #267's third arm: `factory_tree_dirt` could not answer the halt, answered the action, and the
		# action said clean. Nothing was quarantined and nothing may be -- but NEITHER sentence this arm
		# used to own is true of the state, which is the whole defect. "was found dirty" claims a verdict
		# that never happened; "nothing was dirty" claims a clean nobody read.
		want_rc=0
		[ "$rc" = 0 ] || bad="the unit was stopped (exit $rc)"
		[ ! -e "$FACTORY_HALT" ] ||
			bad="${bad:+$bad; }an unreadable verdict beside a clean action halted the queue"
		[ "$after_mirrors" = "$before_mirrors" ] ||
			bad="${bad:+$bad; }it wrote a mirror for a tree the action called clean"
		[ "$(q_dirt "$tree")" = "$before" ] ||
			bad="${bad:+$bad; }it changed a tree it could not read: $before path(s) before, $(q_dirt "$tree") after"
		q_journal_has 'cause=verdict-unreadable' ||
			bad="${bad:+$bad; }the journal took no arm, so a pass that could not read the tree left no trace of it"
		q_journal_has 'cause=never-dirty' &&
			bad="${bad:+$bad; }an unreadable verdict journalled as 'nothing was dirty' -- a clean verdict from a tree nobody read"
		q_journal_has 'cause=verdict-disagreed' &&
			bad="${bad:+$bad; }an unreadable verdict journalled as a disagreement -- the line claims a dirty verdict it never got"
		# And the reason has to be IN the line: an arm name with nothing behind it is #267's second
		# unestablished point in its own words, "the line reports a cause it does not know". The needle is
		# the VERDICT's own sentence, the one this leg planted -- not a word from this file. Measured the
		# first time this leg ran: the check searched for "could not be read", the shipped sentence says
		# "the dirt verdict was unreadable and the action found nothing", and so the check passed with the
		# reason deleted from the line -- a leg satisfied by its own prose, which is the exact thing every
		# HALT leg here names its arm to avoid. `its state could not be read` appears nowhere else.
		case "$(grep -F 'cause=verdict-unreadable' "$FACTORY_LOG/supervisor.log" | tail -n 1)" in
		*'its state could not be read'*) : ;;
		*) bad="${bad:+$bad; }the line names no reason from the verdict, so the journal still cannot be read for its cause" ;;
		esac
		;;
	PROCEED)
		want_rc=0
		[ "$rc" = 0 ] || bad="the unit was stopped (exit $rc)"
		[ ! -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }a HALT file was written for a tree with nothing in it"
		[ "$after_mirrors" = "$before_mirrors" ] || bad="${bad:+$bad; }a clean tree still produced a mirror"
		# Both halves, because the missing one was the bug (#267). One `TREE-CLEAN` search was
		# satisfied by the DISAGREEMENT arm, and this leg's tree -- the leg is literally labelled
		# "nothing was dirty" -- is the tree that used to take it. So the ok below read "the journal
		# never says which arm it took" as satisfied while the journal was saying a rescue had
		# happened. `cause=` names the ARM, so the prose above it can be reworded without this leg
		# silently going green or red.
		q_journal_has 'cause=never-dirty' ||
			bad="${bad:+$bad; }the healthy path took no arm the journal names, so nothing here says which one it took"
		q_journal_has 'cause=verdict-disagreed' &&
			bad="${bad:+$bad; }a tree that was never dirty journalled a disagreement -- the rescue log claims a rescue nobody performed"
		;;
	DRYRUN)
		want_rc=4
		[ "$rc" = "$want_rc" ] || bad="a dry run let the unit through (exit $rc, want $want_rc)"
		[ "$(q_dirt "$tree")" = "$before" ] ||
			bad="${bad:+$bad; }it changed the tree: $before path(s) before, $(q_dirt "$tree") after"
		[ ! -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }it wrote $FACTORY_HALT, halting the real queue from a rehearsal"
		q_stash_is_ours "$tree" "$unit" && bad="${bad:+$bad; }it stashed real work"
		[ "$after_mirrors" = "$before_mirrors" ] ||
			bad="${bad:+$bad; }it wrote a mirror: $before_mirrors before, $after_mirrors after"
		q_journal_has 'DRY-RUN TREE-QUARANTINE' || bad="${bad:+$bad; }the journal never says it was a rehearsal"
		;;
	*)
		fail=$((fail + 1))
		printf '  FAIL  %-34s no such expectation: %s\n' "$label" "$want"
		return 0
		;;
	esac

	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s (want %s)\n' "$label" "$bad" "$want"
		[ -z "$out" ] || printf '          it said: %s\n' "$(printf '%s' "$out" | tr '\n' ' ' | cut -c1-500)"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s %-10s exit=%s dirt=%s %s\n' "$label" "$want" "$rc" "$(q_dirt "$tree")" \
		"${m:+mirror=$(basename -- "$m")}"
	return 0
}

# A refusal arm, planted rather than hoped for. `shim_install` (near the top of this file, written for
# #228's five unreadable reads) answers exactly one git invocation and hands every other argument list
# to the real binary. Three of `factory_tree_quarantine`'s refusal arms have no on-disk shape that
# reaches them -- git will `stash push` into any tree a fixture can build -- so the failure is made
# rather than searched for. The plant is inside the helper on purpose: a leg that asserts a refusal
# must not be able to pass on the dirt the previous leg left behind.
#
# `want` routes NEEDLES twice: HALT asks the journal for the refusing arm's own words, QUARANTINE asks
# the mirror for the paths the patch has to carry. The control is the same helper with a match naming
# nothing git ever runs, because three refusals prove nothing unless an inert shim is shown quarantining
# -- otherwise every one of them is satisfied by a shim that stops everything it sees.
# A ONE-SHOT shim: it refuses the first matching git invocation and lets every later one through.
# `shim_install` above is stateless, and statelessness is exactly what will not reach #267's third arm.
# That arm's state is "the verdict the halt read could not be read, the verdict the action read said
# clean" -- a difference between TWO reads of one tree, which no on-disk fixture can hold still. A
# stateless shim fails both reads, the quarantine then refuses, and the pass takes the refusal arm
# instead. So the counter lives beside the shim and one install owns it.
shim_install_first() { # match [exit] -> a bin dir to put first on PATH
	local match=$1 code=${2:-128} dir=$work/arm-shim-one real
	real=$(command -v git)
	# Wiped, not `mkdir -p`d over. The counter is the whole difference between this shim and
	# `shim_install`, so a marker left by the previous install silently turns the NEXT leg's plant into
	# an inert shim -- measured the first time this ran: the primary tree took `cause=verdict-unreadable`
	# and the worktree copy of the same leg answered `cause=never-dirty`, because the leg before it had
	# already spent the refusal. Same rule as `q_arm`'s plant-inside-the-helper, one mechanism over.
	rm -rf -- "$dir"
	mkdir -p "$dir"
	cat >"$dir/git" <<SHIM
#!/bin/sh
# Answers the FIRST matching invocation only; every later call is the real binary, untouched.
case " \$* " in
*" $match "*)
	if [ ! -e "$dir/answered" ]; then
		: >"$dir/answered"
		printf 'shim: %s said something and exited %s\n' '$match' '$code' >&2
		exit $code
	fi
	;;
esac
exec '$real' "\$@"
SHIM
	chmod +x "$dir/git"
	printf '%s' "$dir"
}

# q_unreadable LABEL TREE WANT MATCH
#   WANT is UNREADABLE for the plant and PROCEED for the inert control, and both go through the same
#   helper for the reason `q_arm`'s control states: five refusals prove nothing until an inert shim is
#   shown NOT refusing. Here it is sharper still -- an inert one-shot shim must land on
#   `cause=never-dirty`, or the unreadable arm above would be a property of the fixture rather than of
#   the failing read.
q_unreadable() { # label tree want match
	local label=$1 tree=$2 want=$3 match=$4 shim="" saved=$PATH
	q_reset "$tree"
	shim=$(shim_install_first "$match")
	PATH="$shim:$PATH"
	hash -r
	expect_quarantine "$label" "$tree" "$want"
	PATH=$saved
	hash -r
	return 0
}

q_arm() { # label tree want match exit needles
	local label=$1 tree=$2 want=$3 match=$4 code=$5 needles=$6 shim="" saved=$PATH
	q_reset "$tree"
	q_dirty "$tree"
	shim=$(shim_install "$match" "$code")
	PATH="$shim:$PATH"
	hash -r
	case "$want" in
	HALT) expect_quarantine "$label" "$tree" HALT selftest '' 1 "$needles" ;;
	*) expect_quarantine "$label" "$tree" QUARANTINE selftest "$needles" 1 ;;
	esac
	PATH=$saved
	hash -r
	return 0
}

echo "factory/selftest.sh: the quarantine that replaced the halt, and the notice the halt never sent"
q_dry_saved=$DRY_RUN

for tree in "$repo" "$wt"; do
	where=primary
	if [ "$tree" = "$wt" ]; then
		where=worktree
	fi

	# One accident, honestly absorbed: the tree is clean again, the work is in a stash AND in a patch,
	# the queue kept running, and the journal says so with a count. Both paths are named in the mirror
	# because a `git diff` alone would have lost the untracked file, and the untracked file is the
	# category of work that has no other copy anywhere.
	# One accident, honestly absorbed: the tree is clean again, the work is in a stash AND in a patch,
	# the queue kept running, and the journal says so with a count. Both paths are named in the mirror
	# because a `git diff` alone would have lost the untracked file, and the untracked file is the
	# category of work that has no other copy anywhere.
	q_reset "$tree"
	q_dirty "$tree"
	expect_quarantine "[$where] edit + untracked" "$tree" QUARANTINE selftest "tracked.txt,scratch-notes.txt" 1

	# The second accident on the unit that has just had one, with the ledger deliberately left alone: two
	# accidents in a row on the same unit is the pattern that means a person should look -- and since
	# #341 demand 3 what it costs is THAT UNIT'S TURN, not the queue's pass. The read is unchanged; the
	# scope is the whole difference, and the precondition for narrowing it is in the SKIP arm: by the
	# time the streak fires, the work is in a stash AND a mirror, so a queue-wide stop over it is what
	# froze the repository on #302 (14h34m, 34 idle units behind one unit's 2 files). This is also the
	# only place the escalation can be shown to fire at all, because a streak that re-asked whether the
	# tree was dirty after cleaning it evaporated before it could count anything.
	q_state "$tree"
	q_dirty "$tree"
	expect_quarantine "[$where] the same unit again" "$tree" SKIP selftest tracked.txt 2

	# The knob, on the tree and the counter the leg above just made: one thing changed -- `FACTORY_STREAK_HALT`
	# -- so what the two legs print differently is the knob and not the fixture. This is the pre-#341
	# escalation and the escape hatch an operator keeps: the marker gets written, every other unit stops,
	# and the re-probe legs of #405 (#341's first two demands) have a halt to re-ask. The counter is at 2,
	# so this is attempt 3. Restored under its own name because bash leaves an assignment that precedes a
	# function call in the shell afterwards, and the legs below belong to the shipped default.
	q_dirty "$tree"
	q_knob_saved=$FACTORY_STREAK_HALT
	FACTORY_STREAK_HALT=1
	expect_quarantine "[$where] knob=1 halts the queue" "$tree" STREAK selftest tracked.txt 3
	FACTORY_STREAK_HALT=$q_knob_saved

	# The control for the leg above, and it is a real control: a tick entering the unit clears the
	# streak, so after it the very same shape is absorbed again instead of halting. Without this the
	# streak leg would only be demonstrating that the function always halts -- precisely the behaviour
	# #248 was filed against, where one dirty tree stopped twenty-two other units for 15h57m.
	q_reset "$tree"
	factory_ledger_set selftest quarantine-count 2
	factory_quarantine_reset selftest
	q_dirty "$tree"
	expect_quarantine "[$where] a tick ends the streak" "$tree" QUARANTINE selftest tracked.txt 1

	q_reset "$tree"
	expect_quarantine "[$where] nothing was dirty" "$tree" PROCEED

	q_reset "$tree"
	q_dirty "$tree"
	# Saved and restored, NOT `DRY_RUN=1 expect_quarantine …`. Bash leaves an assignment that precedes a
	# *function* call in effect after the function returns, so the prefix form silently left the whole
	# rest of the run in dry-run mode -- and because `factory_ledger_clear` and `factory_notice_halt` are
	# both dry-run no-ops, the notice legs downstream then posted nothing and the ledger never cleared.
	# Measured: two legs simply stopped printing. A rehearsal flag that leaks past the rehearsal is the
	# same class as a dry run that writes: it changes what the run believes it was.
	DRY_RUN=1 expect_quarantine "[$where] dry run touches nothing" "$tree" DRYRUN
	DRY_RUN=$q_dry_saved

	# A tree whose only work is untracked: `git diff` and `git diff --cached` are both empty here, so
	# this is the shape where a mirror written from the working tree is worth nothing and the mirror's
	# content is the only proof the harness captured what it moved.
	q_reset "$tree"
	printf 'only ever untracked\n' >"$tree/never-committed.txt"
	expect_quarantine "[$where] untracked only" "$tree" QUARANTINE selftest never-committed.txt 1

	q_reset "$tree"
	q_dirty "$tree"
	# A regular file where the mirror directory has to be created: `mkdir -p` over a plain non-existent
	# path simply succeeds, and that is what this leg first planted -- it reported a quarantine that
	# worked and proved nothing about the refusal arm.
	: >"$work/blocker"
	FACTORY_AT_RISK=$work/blocker/underneath \
		expect_quarantine "[$where] no mirror, so no clean" "$tree" HALT selftest '' 1 'cannot be created'
	q_reset "$tree"
	FACTORY_AT_RISK=$work/at-risk

	# --------------------------------------------- the refusal arms no on-disk state can reach (H-0079)
	#
	# Two measurements, both taken on 10 Nov against the code as shipped, both of them the reason these
	# legs exist rather than those.
	#
	# (1) With the `git stash failed` guard taken out and the `git stash push` call left in place -- the
	# exact deletion this repository's own rule calls a retired arm (the condition became `… && false`,
	# so the push still ran and only the refusal went blind) -- the suite reported `344 passed, 0 failed`
	# at `450a628` plus this commit. Issue #248's second acceptance leg, "make the stash fail… and assert
	# BOTH halves: the tree is still dirty AND the halt is written", had never been written at all:
	# nothing in the file reaches an arm whose failure only git can produce. That is what the shim is for,
	# and the three legs below are the three arms it plants. The first run of this measurement reported
	# `286 passed, 0 failed` on the tree the fix was written in, which was 22 commits behind `main`; the
	# number here is the one this branch reproduces, and a measurement nobody can re-run on the delivered
	# base is not a measurement.
	#
	# (2) With the `cannot be created` arm above made inert, that leg still printed `ok`, because the
	# render arm two lines below caught the fall and refused with its own sentence. A HALT leg that
	# asserts only `TREE-QUARANTINE-REFUSED` therefore measures "something refused", not "the arm I came
	# for refused" -- which is why every leg here, including the one above, now names its arm.
	#
	# `git refuses to stash` is the leg #248 asked for by name, and the one measurement (1) above is
	# what says it was missing: it is the only leg that plants a failing `git stash push`, and the push
	# arm is the one that decides whether the queue halts with the work still in the tree. The two render
	# legs are also the pair that pins the refusal's REASON. The arm used to run
	# `git stash show -p … >"$tmp" 2>&1` inside a capture: stderr pointed at the file the arm deletes,
	# the captured variable was always empty, and every mirror refusal printed `… :: ` and nothing after
	# the colon (measured against the shipped function: `no mirror could be written to
	# /…/repo-quarantine-….patch :: `). The first leg asks for git's own sentence in the journal line and
	# goes red the day the redirect order is put back; the second distinguishes the half where git
	# SUCCEEDED and produced no bytes, which is a different cause and was reported with one sentence.
	q_arm "[$where] git refuses to stash" "$tree" HALT 'stash push' 128 \
		'git stash failed,shim: stash push'
	q_arm "[$where] git refuses to render" "$tree" HALT 'stash show -p' 128 \
		'rendering stash,shim: stash show -p'
	q_arm "[$where] the render comes back empty" "$tree" HALT 'stash show -p' 0 \
		'rendered an empty mirror'
	q_arm "[$where] an inert shim still quarantines" "$tree" QUARANTINE 'definitely-not-a-git-subcommand' 128 \
		'tracked.txt,scratch-notes.txt'

	# The two reads of ONE tree, disagreeing in the direction no refusal arm can reach (#267).
	# `update-index --refresh` is the read that turns an unreadable tree into `rc 2` (`common.sh`'s
	# `its state could not be read`), so failing it exactly once leaves the halt's verdict unknown and
	# the action's verdict readable and clean -- the only state that reaches `cause=verdict-unreadable`.
	# The tree is deliberately left CLEAN: dirty it and the second read finds work, the quarantine
	# runs, and the pass is on the ordinary rescue path again rather than here.
	q_unreadable "[$where] verdict unreadable, action clean" "$tree" UNREADABLE 'update-index --refresh'
	q_unreadable "[$where] an inert one-shot shim says nothing was dirty" "$tree" PROCEED \
		'definitely-not-a-git-subcommand'
done

# --------------------------------- the merge rescue seen from the dispatcher (#347, the halt path)
#
# The shipped mid-merge lineage (H-0183, commit b614207) owns the mechanism: `factory_tree_unmerged`
# names the operation a tree is sitting in, `factory_tree_mirror_merge` copies it, and
# `factory_tree_quarantine` aborts a merge -- mirroring first -- and refuses every other shape. Its
# own twenty-leg `mm_*` suite drives `factory_tree_quarantine` directly and pins the mirror's
# contents, its self-named directory, and the restore recipes, running each MANIFEST recipe verbatim
# in a second worktree. This branch first wrote that round trip as `merge_mirror_puts_the_tree_back`
# and retired it at H-0224 in favour of `mm_round_trip` / `mm_wq_recipe_*`, which run main's real
# recipe text rather than this file's transcription of the old one; the same retirement covers
# `merge_names_cannot_collide` (witnesses `mm_mirror_collision_refused`, `mm_control_self_name_refuses`
# and `mm_control_both_gones_accepts_the_decoy`), the cherry-pick refusal (witness
# `mm_cherry_pick_halts`), and `merge_rescue_control_ordinary_dirt_is_not_a_merge` (witness
# `mm_control_plain_stash`, plus the `q_arm` legs above, which pin the ordinary journal line).
# One first-cut claim is retired WITHOUT a witness because it is no longer true: stages with no
# operation marker answer `none` to main's detector and take the stash arm -- git's own refusal,
# which main's comment says the halt then names -- where the first-cut predicate had promised its own
# refusal sentence.
#
# What remains here is the question the `mm_*` suite never asks, because every one of its legs calls
# the quarantine and none calls the dispatcher: what a TICK does with a tree caught mid-merge.
# `factory_tree_stop` is the only path that writes the halt marker, returns the halt's exit code to
# `factory_tick`, and composes the journal line from the refusal's FIRST stderr line -- the three
# things #347's queue-wide outage was actually about.
#
#   the merge alone, via stop   rc 0, no HALT file, queue runs again; `kind=merge merge=<sha>` in the
#                               journal, and the `mirror=` it ends with is a directory that names
#                               itself in its own MANIFEST.
#   a merge and a draft         the composition still holds under the shipped arm: one line carrying
#                               a stash sha AND a mirror, and the draft is provably IN the stash
#                               entry (a listed path is identity; an existing stash is not).
#   no box, no abort            an uncreatable mirror box refuses with the merge STILL IN PROGRESS:
#                               rc 4, HALT file, and the mirror's own reason -- not a generic
#                               refusal -- in the journal line.
#   rebase and revert, via stop main's detector refuses both (`mm_cherry_pick_halts` is the direct
#                               witness at rc 2 for a cherry-pick); through the dispatcher each must
#                               become rc 4 + HALT + a journal line naming its shape, marker files
#                               untouched and no mirror written for a tree this harness never ends.
#   the detector's polarities   clean answers `none` with rc 1, a stopped merge answers `merge` with
#                               rc 0 -- one polarity alone is satisfied by a detector that always
#                               says `merge`, which is the failure that would abort every dirty tree.
q_merge_plant() { # tree -> a merge that stopped, the way the harness leaves one
	local tree=$1
	git -C "$tree" merge --no-commit --no-ff side >/dev/null 2>&1 && return 1
	git -C "$tree" rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1 || return 1
	[ -n "$(git -C "$tree" diff --name-only --diff-filter=U)" ] || return 1
	return 0
}

# The mirror the journal named, read through the SAME last-field contract the shipped caller uses.
# The name is never opened by globbing: the mirror directory is named to the second, so two quarantines
# of one tree inside one second collide, and the shipped guard refuses the second with
# `already exists` -- a real refusal with no directory of its own (`mm_mirror_collision_refused`
# witnesses it). A leg that wants the copy therefore takes the `mirror=` field from the newest
# `TREE-QUARANTINED` line and asserts about THAT path, which is what the journal promises a reader.
q_mm_of() { # -> the mirror path the newest TREE-QUARANTINED line ends with, or nothing
	local line=""
	line=$(grep -F 'TREE-QUARANTINED' "$FACTORY_LOG/supervisor.log" 2>/dev/null | tail -n 1)
	printf '%s\n' "${line##*mirror=}"
}

# expect_merge LABEL TREE WANT -- the dispatcher's view of the shipped merge arm. WANT is RESCUE
# (merge-only tree: mirror, abort, clean, `stash=none`) or RESCUE_STASH (the same merge with work
# beside it the merge does not own: `stash=<9hex>` AND a mirror). The preconditions this leg owns:
# `refs/stash` cleared (it is repo-global -- H-0107 -- so an earlier leg's quarantine would otherwise
# be read as this merge's stash), and `MERGE_HEAD` present, which the plant promised.
expect_merge() { # label tree want
	local label=$1 tree=$2 want=$3
	local rc=0 out="" bad="" mm="" mh="" line="" st9=""
	mh=$(git -C "$tree" rev-parse -q --verify MERGE_HEAD 2>/dev/null) || mh=""
	if [ -z "$mh" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s called with no merge in progress, so nothing below can fail\n' "$label"
		return 0
	fi
	git -C "$tree" stash clear >/dev/null 2>&1 || true
	# The mirror box is part of the starting state. The shipped name is to the second
	# (`<tree>-merge-quarantine-<%Y%m%dT%H%M%SZ>`), and the shipped guard refuses a second mirror
	# into a same-named directory rather than nesting -- so two quarantines of one tree inside one
	# second answer `already exists`, which is correct harness behaviour and would otherwise make
	# this leg's verdict depend on how fast the previous leg ran.
	find "$FACTORY_AT_RISK" -maxdepth 1 -name '*-merge-quarantine-*' -exec rm -rf -- {} + 2>/dev/null || true
	out=$(factory_tree_stop TICK-HALTED selftest "$tree" 2>&1) || rc=$?

	[ "$rc" = 0 ] || bad="the unit was stopped (exit $rc): $(printf '%s' "$out" | cut -c1-120)"
	[ -e "$FACTORY_HALT" ] && bad="${bad:+$bad; }a HALT file was written, so every other unit stopped too"
	git -C "$tree" rev-parse -q --verify MERGE_HEAD >/dev/null 2>&1 &&
		bad="${bad:+$bad; }MERGE_HEAD is still there -- the merge was not taken out of the tree"
	[ -z "$(git -C "$tree" diff --name-only --diff-filter=U)" ] ||
		bad="${bad:+$bad; }index stages are left behind: $(git -C "$tree" diff --name-only --diff-filter=U | tr '\n' ' ')"
	q_dirt "$tree" | grep -qx 0 ||
		bad="${bad:+$bad; }the tree is still dirty, so the pass could not have continued"
	q_journal_has "TREE-QUARANTINED selftest" ||
		bad="${bad:+$bad; }the journal never says the tree was quarantined"
	q_journal_has 'kind=merge' ||
		bad="${bad:+$bad; }the journal does not say WHICH arm ran -- a reader cannot tell an abort from a stash"
	line=$(grep -F 'TREE-QUARANTINED selftest' "$FACTORY_LOG/supervisor.log" | tail -n 1)
	case "$line" in
	*"merge=$mh"*) : ;;
	*) bad="${bad:+$bad; }the line does not name the side commit $mh, so the rescue is unattributable" ;;
	esac
	mm=$(q_mm_of)
	[ -n "$mm" ] || bad="${bad:+$bad; }the journal names no mirror directory"
	if [ -n "$mm" ]; then
		[ -d "$mm" ] || bad="${bad:+$bad; }the mirror $mm is not a directory"
		[ -s "$mm/MANIFEST" ] || bad="${bad:+$bad; }$mm/MANIFEST is missing or empty -- a copy with no instructions and no self-name is a rumour"
		# The self-name is the guard against `mv -f A B` putting the new copy INSIDE an older mirror
		# of the same name (measured: `B/A/inside.txt`), which would leave the journal pointing at
		# another run's copy. It has to name THIS directory, not merely exist.
		grep -qxF -- "mirror:    $mm" "$mm/MANIFEST" 2>/dev/null ||
			bad="${bad:+$bad; }the MANIFEST does not name its own directory, so a nested mirror would pass every size guard here"
		grep -qF -- "$mh" "$mm/MANIFEST" 2>/dev/null ||
			bad="${bad:+$bad; }the MANIFEST does not carry the side commit $mh the journal named"
	fi
	case "${line:-}" in
	*mirror="$mm") : ;;
	*)
		if [ -n "$mm" ]; then
			bad="${bad:+$bad; }the line does not END with the mirror path, so the caller's \${line##*mirror=} read would capture a field with it"
		fi
		;;
	esac
	case "$want" in
	RESCUE)
		# No stash: the merge owned every byte the tree held, so anything the arm stashed would be
		# the conflict itself -- the thing that must be aborted, not hidden. `stash=none` is the
		# field that says the abort happened rather than a stale entry being credited.
		case "$line" in
		*' stash=none '*) : ;;
		*) bad="${bad:+$bad; }a merge-only tree's line is not stash=none -- $(printf '%s' "${line:-}" | cut -c1-90)" ;;
		esac
		q_stash_is_ours "$tree" selftest &&
			bad="${bad:+$bad; }refs/stash carries a quarantine entry after a merge-only tree, so a stash ran"
		;;
	RESCUE_STASH)
		st9=$(printf '%s\n' "${line:-}" | sed -n 's/.* stash=\([0-9a-f]\{9\}\) mirror=.*/\1/p')
		[ -n "$st9" ] || bad="${bad:+$bad; }no stash sha between stash= and mirror= -- $(printf '%s' "${line:-}" | cut -c1-90)"
		q_stash_is_ours "$tree" selftest ||
			bad="${bad:+$bad; }the work the merge did not own is not in refs/stash -- it was dropped with the merge"
		# Identity in the two places the shipped arm actually puts the two kinds of leftover.
		# The arm mirrors first, then aborts, then stashes -- so the UNTRACKED note must be in the
		# entry's untracked parent, and the tracked edit, which `merge --abort` resets out of the
		# tree, must be in the mirror's diff-HEAD.patch. Both are byte claims, not existence claims:
		# an existing stash and an existing patch file are each satisfiable by another leg's work.
		git -C "$tree" show --name-only --format= 'stash@{0}^3' 2>/dev/null | grep -qx scratch-notes.txt ||
			bad="${bad:+$bad; }stash $st9's untracked parent does not carry scratch-notes.txt -- the note's only copy is nowhere"
		[ -n "$mm" ] && [ -s "$mm/diff-HEAD.patch" ] ||
			bad="${bad:+$bad; }the mirror holds no diff-HEAD.patch, so nothing recorded the tracked edit the abort resets away"
		grep -qF -- 'quarantine me' "$mm/diff-HEAD.patch" 2>/dev/null ||
			bad="${bad:+$bad; }the mirror's diff-HEAD.patch does not carry the tracked draft's bytes -- the abort destroyed it unrecorded"
		;;
	esac

	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s %s\n' "$label" "$out"
	fi
	return 0
}

# A shape the detector refuses, seen through the dispatcher. The refusal must (a) halt -- rc 4 and
# the marker -- because a refusal that proceeds is the #328 outage replayed, (b) name the shape in
# the journal's first line, which is what the reader at 3 a.m. acts on, (c) leave the tree, the
# marker files and the box exactly as found -- no mirror of a state this harness refuses to end, and
# (d) be attributable: the detector's own verdict is read here so the leg cannot be satisfied by
# some later arm's unrelated refusal.
merge_rescue_stop_halts() { # label tree kind
	local label=$1 tree=$2 kind=$3
	local rc=0 out="" bad="" st_before="" mh_before="" m_before=0 m_after=0 gd="" wd="" urc=0
	st_before=$(git -C "$tree" status --porcelain)
	mh_before=$(git -C "$tree" rev-parse -q --verify MERGE_HEAD 2>/dev/null || printf '')
	m_before=$(find "$FACTORY_AT_RISK" -type d -name '*-merge-quarantine-*' 2>/dev/null | grep -c . 2>/dev/null || true)
	gd=$(git -C "$tree" rev-parse --absolute-git-dir 2>/dev/null) || gd=""
	out=$(factory_tree_stop TICK-HALTED selftest "$tree" 2>&1) || rc=$?
	[ "$rc" = 4 ] || bad="the tick left $rc, want 4 -- a refusal that does not halt is a refusal that proceeds"
	[ -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }no HALT file, so factory_halted() would not stop the pass"
	q_journal_has "the tree is in a $kind" ||
		bad="${bad:+$bad; }the refusal does not name the $kind -- '$(printf '%s' "${out:-}" | head -n 1 | cut -c1-90)'"
	q_journal_has 'no verb that returns it to this HEAD' ||
		bad="${bad:+$bad; }the line does not say WHY it refuses, which is the sentence that tells a person not to retry"
	wd=$(factory_tree_unmerged "$tree" 2>/dev/null) && urc=0 || urc=$?
	[ "$wd" = "halt-$kind" ] && [ "$urc" = 2 ] ||
		bad="${bad:+$bad; }the detector now answers [$wd] rc $urc, not halt-$kind rc 2 -- the halt did not come from this arm"
	case "$kind" in
	rebase)
		{ [ -d "$gd/rebase-merge" ] || [ -d "$gd/rebase-apply" ]; } ||
			bad="${bad:+$bad; }the refusal cleared the rebase state -- an operator has conflicted files with no record of the rebase"
		;;
	revert)
		[ -e "$gd/REVERT_HEAD" ] ||
			bad="${bad:+$bad; }the refusal cleared REVERT_HEAD -- an operator has a conflicted index with no record of the revert"
		;;
	esac
	[ "$(git -C "$tree" status --porcelain)" = "$st_before" ] ||
		bad="${bad:+$bad; }the halt moved the tree -- refusing means touching nothing"
	[ "$(git -C "$tree" rev-parse -q --verify MERGE_HEAD 2>/dev/null || printf '')" = "$mh_before" ] ||
		bad="${bad:+$bad; }MERGE_HEAD changed under a refusal that promised to touch nothing"
	m_after=$(find "$FACTORY_AT_RISK" -type d -name '*-merge-quarantine-*' 2>/dev/null | grep -c . 2>/dev/null || true)
	[ "$m_after" = "$m_before" ] ||
		bad="${bad:+$bad; }it mirrored a $kind anyway ($m_before -> $m_after), filling the at-risk box with states it never cleared"
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s %s\n' "$label" "$(printf '%s' "$out" | cut -c1-96)"
	fi
	reset_tree "$tree"
	git -C "$tree" revert --quit >/dev/null 2>&1 || true
	git -C "$tree" stash clear >/dev/null 2>&1 || true
	rm -f -- "$FACTORY_HALT"
	return 0
}

for tree in "$repo" "$wt"; do
	where=primary
	if [ "$tree" = "$wt" ]; then
		where=worktree
	fi
	# Top of the loop, not inside an `if`: bash accepts `local` anywhere in a function and refuses it in
	# the file body, and this loop is the file body.
	mh_before="" st_before="" mr_rc=0 mr_bad="" wd="" urc=0

	# The halt marker is global and releasing it through the ledger takes more than one clean pass
	# (`FACTORY_HALT_RELEASES`), so a leg that asserts "no HALT was written" has to start without one
	# and mean it -- the same discipline as clearing `refs/stash` inside `expect_merge`.
	rm -f -- "$FACTORY_HALT"

	q_reset "$tree"
	if q_merge_plant "$tree"; then
		expect_merge "[$where] a merge left half-done" "$tree" RESCUE
	else
		printf '  SKIP  %-34s the merge resolved itself, so there is nothing to rescue\n' \
			"[$where] a merge left half-done"
	fi

	# The same merge with a draft beside it that the merge does not own. The composition is the claim:
	# `git stash` refuses the first state and succeeds on the second, so the shipped arm stashes the
	# leftover inside the merge arm and the tree ends clean with two copies rather than halting.
	q_reset "$tree"
	if q_merge_plant "$tree"; then
		q_dirty "$tree"
		expect_merge "[$where] a merge and an unrelated draft" "$tree" RESCUE_STASH
	else
		printf '  SKIP  %-34s the merge resolved itself\n' "[$where] a merge and an unrelated draft"
	fi

	# ------------------------------------------------- the shapes only a person creates
	#
	# The supervisor merges and nothing else, so an interrupted rebase or revert in a tree the timer
	# owns is somebody's work-in-progress: the harness names it and leaves it alone. Each leg guards
	# its own fixture precondition -- a plant that stopped -- and SKIPs loudly when it did not,
	# because a refusal leg whose plant silently succeeded would assert nothing.
	q_reset "$tree"
	git -C "$tree" rebase side >/dev/null 2>&1 || true
	mr_rc=0
	{ [ -d "$(git -C "$tree" rev-parse --absolute-git-dir 2>/dev/null)/rebase-merge" ] ||
		[ -d "$(git -C "$tree" rev-parse --absolute-git-dir 2>/dev/null)/rebase-apply" ]; } && mr_rc=1
	if [ "$mr_rc" = 1 ]; then
		merge_rescue_stop_halts "[$where] a rebase is not mirrorable" "$tree" rebase
	else
		printf '  SKIP  %-34s the rebase did not stop, so there was nothing to refuse\n' \
			"[$where] a rebase is not mirrorable"
		reset_tree "$tree"
		git -C "$tree" stash clear >/dev/null 2>&1 || true
		rm -f -- "$FACTORY_HALT"
	fi

	q_reset "$tree"
	git -C "$tree" revert --no-commit HEAD >/dev/null 2>&1 || true
	if [ -e "$(git -C "$tree" rev-parse --absolute-git-dir 2>/dev/null)/REVERT_HEAD" ]; then
		merge_rescue_stop_halts "[$where] a revert is someone's work" "$tree" revert
	else
		printf '  SKIP  %-34s the revert applied cleanly, so REVERT_HEAD was never set\n' \
			"[$where] a revert is someone's work"
		reset_tree "$tree"
		git -C "$tree" stash clear >/dev/null 2>&1 || true
		rm -f -- "$FACTORY_HALT"
	fi

	# The predicate's own two polarities, on the trees these legs actually have: a clean tree answers
	# nothing with rc 1 (so the merge arm cannot fire on a tree with no operation), and a stopped
	# merge answers `merge` with rc 0. One polarity alone is also satisfied by a detector that always
	# answers `merge` -- the failure that would abort every dirty tree the loop owns.
	q_reset "$tree"
	wd=$(factory_tree_unmerged "$tree" 2>/dev/null) && urc=0 || urc=$?
	if [ "$wd" != none ] || [ "$urc" != 1 ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s answered [%s] rc %s; want [none] rc 1 -- every rescue below would fire on nothing\n' \
			"[$where] control: clean is not in progress" "${wd:-nothing}" "$urc"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s nothing in progress on a clean tree\n' "[$where] control: clean is not in progress"
	fi
	q_reset "$tree"
	if q_merge_plant "$tree"; then
		wd=$(factory_tree_unmerged "$tree" 2>/dev/null) && urc=0 || urc=$?
		if [ "$wd" = merge ] && [ "$urc" = 0 ]; then
			pass=$((pass + 1))
			printf '  ok    %-34s a stopped merge answers merge, rc 0\n' "[$where] control: a merge answers"
		else
			fail=$((fail + 1))
			printf '  FAIL  %-34s answered [%s] rc %s; want [merge] rc 0\n' \
				"[$where] control: a merge answers" "${wd:-nothing}" "$urc"
		fi
	else
		printf '  SKIP  %-34s the merge resolved itself\n' "[$where] control: a merge answers"
	fi
	reset_tree "$tree"

	# An uncreatable box, and the merge left exactly where it was found. The ordinary `no mirror, so
	# no clean` leg counts dirty paths; on a merge that count is the same before and after an ABORT,
	# so the count cannot tell "refused" from "aborted" and this leg asks for the state itself. The
	# journal line is the mirror's own first stderr line -- `mirror refused: <path> cannot be
	# created` -- because `factory_git_said` takes line 1 of what the quarantine printed, and the
	# reason has to survive that trip: an earlier wording put the arm's sentence first and lost the
	# cause to the 200-char cap (measured 12 Nov, the same failure #267 files against lines that name
	# a cause they do not know).
	q_reset "$tree"
	if q_merge_plant "$tree"; then
		mh_before=$(git -C "$tree" rev-parse MERGE_HEAD)
		st_before=$(git -C "$tree" ls-files -u | sort)
		: >"$work/blocker-m"
		FACTORY_AT_RISK=$work/blocker-m/underneath \
			factory_tree_stop TICK-HALTED selftest "$tree" >"$work/mr-out" 2>&1 || mr_rc=$?
		FACTORY_AT_RISK=$work/at-risk
		[ "$mr_rc" = 4 ] || mr_bad="the tick left $mr_rc, want 4"
		[ -e "$FACTORY_HALT" ] || mr_bad="${mr_bad:+$mr_bad; }no HALT file for a merge that could not be mirrored"
		q_journal_has 'TREE-QUARANTINE-REFUSED selftest' ||
			mr_bad="${mr_bad:+$mr_bad; }the refusal was never journaled, so the pass stopped silently"
		q_journal_has 'mirror refused' ||
			mr_bad="${mr_bad:+$mr_bad; }the line does not say the mirror is why, so it reads as any other refusal"
		q_journal_has 'cannot be created' ||
			mr_bad="${mr_bad:+$mr_bad; }the line drops the mirror's own reason, which is the half a reader acts on"
		[ "$(git -C "$tree" rev-parse -q --verify MERGE_HEAD 2>/dev/null || printf '')" = "$mh_before" ] ||
			mr_bad="${mr_bad:+$mr_bad; }MERGE_HEAD is gone -- the arm that cannot copy the merge aborted it anyway"
		[ "$(git -C "$tree" ls-files -u | sort)" = "$st_before" ] ||
			mr_bad="${mr_bad:+$mr_bad; }the index sides changed: the merge was half-taken, which is worse than either answer"
		if [ -n "$mr_bad" ]; then
			fail=$((fail + 1))
			printf '  FAIL  %-34s %s\n' "[$where] no box, so no abort" "$mr_bad"
		else
			pass=$((pass + 1))
			printf '  ok    %-34s %s\n' "[$where] no box, so no abort" \
				"$(sed -n 's/.*TREE-QUARANTINE-REFUSED[^|]*/&/p' "$work/mr-out" | cut -c1-90)"
		fi
	else
		printf '  SKIP  %-34s the merge resolved itself\n' "[$where] no box, so no abort"
	fi
	FACTORY_AT_RISK=$work/at-risk
	reset_tree "$tree"
	git -C "$tree" stash clear >/dev/null 2>&1 || true
	rm -f -- "$FACTORY_HALT"
done

# The mirror has to land in the fixture box and nowhere else. `FACTORY_AT_RISK` defaults to a real
# directory whose whole contents are work that exists nowhere else, so a leg that inherited the
# default would tidy the thing it is describing -- and would do it quietly, because the file it moves
# is by definition a file nobody was watching.
# at_risk_diff <before> <after> -> one line per patch that appeared (`+`, with its mtime) or vanished
# (`-`) between two listings of the mirror box. Its own function because the leg needs a control, and a
# control needs something to hand a doctored input: the box itself cannot be doctored without moving real
# work, which is the one thing this suite exists to forbid. A file the box is hiding -- unreadable, or
# gone between the listing and the question -- prints `mtime unreadable` rather than nothing, so the
# line never disappears from the report. The `- ` half needs `printf --`: without the separator bash
# reads the format string as an option and prints nothing at all (`printf: - : invalid option`, to
# stderr, and an empty string where the whole point of the line was the vanished file) -- found by the
# control below on the first run, which is the argument for it.
at_risk_diff() {
	local before=$1 after=$2 f
	printf '%s\n' "$after" | while IFS= read -r f; do
		[ -n "$f" ] || continue
		printf '%s\n' "$before" | grep -qxF -- "$f" ||
			printf '+ %s (mtime %s)\n' "$f" "$(date -u -r "$f" +%Y-%m-%dT%TZ 2>/dev/null || printf 'unreadable')"
	done
	printf '%s\n' "$before" | while IFS= read -r f; do
		[ -n "$f" ] || continue
		printf '%s\n' "$after" | grep -qxF -- "$f" || printf -- '- %s (gone)\n' "$f"
	done
	return 0
}

quarantine_stays_in_the_fixture() {
	local label="the mirror box is the fixture's" stray real by_mark where now changed
	# `|| true` on every count in this function and the one below it, and it is load-bearing rather
	# than tidy: `find` exits 1 on a directory it cannot open, a command substitution propagates the
	# pipeline's status under `pipefail`, and an assignment that fails under `set -e` ends the script
	# -- no tally, the trap eats the fixture, and the CI symptom this comment block is about. Measured
	# on this box with the marker missing, the shipped shape: `rc=1` and every line after the
	# assignment never ran. What the insulation buys is not nothing, though: it turns "the suite dies"
	# into "the count comes back 0", and 0 is the GREEN answer here. That trade is only affordable
	# because `at_risk_predicate_provable` below asks the same expression to separate two files it can
	# see, and requires 2/1/1 -- a masked 0 there goes red, so a masked 0 here means something.
	stray=$(find "$FACTORY_AT_RISK" -name '*-quarantine-*.patch' 2>/dev/null | wc -l | tr -d '[:space:]') || true
	# Ask whether the box is there before counting what is in it. Two reasons, one of which this line
	# paid for: a GitHub runner has no ~/prj/at-risk, and `find` exits 1 on a directory that does not
	# exist, so the assignment below -- a command substitution whose pipeline is under
	# `set -euo pipefail` at the top of this file, not at a line number somebody has to re-derive --
	# took the whole suite down with it. Measured on the runner at
	# this commit: the last quarantine leg printed at 17:08:12.47Z, `Makefile:103: verify] Error 1`
	# followed 30ms later, and no `N passed, M failed` summary was ever reached, while the same commit
	# here read 242 passed / 0 failed because this machine has the directory. It is the same trap this
	# file already documents twice (see the `|| true is load-bearing` note), and I wrote it in again.
	# The other reason is honesty: where the box does not exist the second half of this assertion
	# cannot fail, so the line says which of the two it checked rather than claiming both.
	if [ -d "$HOME/prj/at-risk" ]; then
		# NOT "the box is empty". The box is the machine's, and this suite is not the only thing that
		# writes into it: `factory/factory.sh` mirrors a second dirty stop there for real, and the timer
		# that runs `factory/factory.sh` is installed on the same box this gate runs on. Measured 10 Nov:
		# `make verify` went red with `1 quarantine patch(es) in /home/rodney/prj/at-risk -- this file has
		# written to the directory that holds the only copies of real work`, about a patch named
		# `issue-263-quarantine-20261110T151215Z-2008e6100.patch` -- written at 15:12:15Z by the
		# supervisor quarantining a real unit, 37 minutes before this file's first run at 15:49Z, with
		# nothing in the box newer than that. Two failures at once: the sentence blamed this suite for an
		# event it did not cause, and the gate became unpassable on exactly the machines where the loop is
		# live -- which is every machine the loop matters on. So the assertion is the one it always meant:
		# THIS RUN did not touch the box, compared against the snapshot taken before any leg could write.
		# It is the stronger claim as well. A box this suite emptied is as much a bug as one it littered,
		# and "empty" passed that while "unchanged" goes red on both directions.
		#
		# Two mechanisms ask about the box here and only one of them decides. The list comparison below
		# is the verdict, and it is the arm main brought: it is mtime-blind, so it sees a patch appear
		# whether or not its stamp moved. `-newer` the marker taken at the top of this file is kept as the
		# cross-check, because it answers something the diff cannot -- of what is in the box, what carries
		# a stamp from after this run started. Neither of them asks the box whether it is EMPTY, which is
		# the question H-0081 records as unanswerable on any machine where the loop is live. See the
		# marker's own note above `cleanup()`.
		#
		# What `-newer` cannot see, priced: it compares mtimes, so its count is only as honest as the
		# stamps. The shipped writer creates the patch with a fresh `>`, so a rescue this run made is
		# always newer than the marker. A rescue carried in some other way -- `cp -p`, `tar -x` without
		# `-m`, a restore out of the box itself -- keeps its ORIGINAL mtime and the marker counts it as
		# "already there, left alone". That is the case the comparison is the verdict FOR: it sees the
		# file appear with the old stamp and goes red. So the priced hole is closed by the arm beside it
		# rather than left to the reader, and the marker's own failure mode -- a stamp newer than the
		# marker on a file that predates the run -- is printed below instead of failed on.
		now=$(find "$HOME/prj/at-risk" -name '*-quarantine-*.patch' 2>/dev/null | sort) || true
		where="$HOME/prj/at-risk"
		changed=$(at_risk_diff "$at_risk_at_start" "$now")
		if [ -n "$changed" ]; then
			fail=$((fail + 1))
			printf '  FAIL  %-34s the real box changed while this file ran:\n' "$label"
			printf '%s\n' "$changed" | sed 's#^#          #'
			printf '          A `+` this suite did not write means the supervisor mirrored real work\n'
			printf '          during the gate. The command that names the unit is:\n'
			printf '            grep -h TREE-QUARANTINE ~/prj/*/factory/log/supervisor.log | tail\n'
			return 0
		fi
		real=$(printf '%s\n' "$now" | grep -c . || true)
		# The cross-check, not the verdict: what in the box is stamped from after this run started?
		by_mark=$(find "$HOME/prj/at-risk" -name '*-quarantine-*.patch' -newer "$at_risk_mark" 2>/dev/null | wc -l | tr -d '[:space:]') || true
	else
		real=0
		by_mark=0
		where="$HOME/prj/at-risk (no box on this host)"
	fi
	if [ "$stray" -lt 1 ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s no mirror was ever written to %s, so the legs above never\n' "$label" "$FACTORY_AT_RISK"
		printf '          proved a mirror exists -- their ok means nothing.\n'
	elif [ "$real" != 0 ]; then
		pass=$((pass + 1))
		printf '  ok    %-34s %s patch(es) in the fixture; the %s already in %s are the\n' "$label" "$stray" "$real" "$where"
		printf '          same set this file started with, so none of them came from this run.\n'
	else
		pass=$((pass + 1))
		printf '  ok    %-34s %s patch(es) in the fixture, none in %s\n' "$label" "$stray" "$where"
	fi
	# The two ways of asking, required to agree. The verdict above is the list comparison; this is
	# the mtime question. They disagree when a patch predates the run yet carries a stamp from after
	# the marker -- so the marker leg alone would have called someone else's rescue this suite's
	# work, the false blame H-0084 was filed for. Printed, not failed on: a weaker signal may
	# annotate the report, it may not decide when enforcement stops. Silence is agreement.
	if [ "${by_mark:-0}" != 0 ]; then
		printf '        note: the marker says %s patch(es) in %s are newer than this run\n' "$by_mark" "$where"
		printf '        started, and the snapshot says the box never changed -- so they were already\n'
		printf '        there with a later stamp, and `-newer` alone would have blamed this file.\n'
	fi
	# The control on the comparison itself, on synthetic lists so it runs on a runner with no
	# ~/prj/at-risk as well. Every `ok` above is a claim about `at_risk_diff`, and an ok from a
	# comparison that cannot see a change is the check being blind -- the failure mode this file already
	# names in its own comments more than any other. Three independent arms, not an if/elif chain: an
	# `elif` after the first failure skips the other two, so a single mutant hid two of the three
	# directions (measured 10 Nov, blinding the comparator: `356 passed, 1 failed` with only the
	# `appeared` arm reported, the `gone` arm never reached).
	if [ -n "$(at_risk_diff '/a/one.patch' '/a/one.patch')" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s an unchanged box was reported as changed:\n' 'control: the diff sees a change'
		printf '          %s\n' "$(at_risk_diff '/a/one.patch' '/a/one.patch')"
	fi
	if [ "$(at_risk_diff '' '/a/two.patch')" != '+ /a/two.patch (mtime unreadable)' ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a patch that appeared was not named:\n' 'control: the diff sees a change'
		printf '          %s\n' "$(at_risk_diff '' '/a/two.patch')"
	fi
	if [ "$(at_risk_diff '/a/three.patch' '')" != '- /a/three.patch (gone)' ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s a patch that vanished was not named:\n' 'control: the diff sees a change'
		printf '          %s\n' "$(at_risk_diff '/a/three.patch' '')"
	fi
	return 0
}
quarantine_stays_in_the_fixture

# The predicate the leg above now rests on, tried on a box this file owns. It has to be run: with the
# box empty by definition on a runner, the only way `real` can come back wrong is by coming back 0 from
# a `find` that matched nothing -- a mistyped marker path does exactly that, and 0 is the green answer.
# So this plants one rescue from before the run and one written during it, dated a decade apart on
# either side of the marker so no clock granularity is involved, and asks the same expression to tell
# them apart. If it cannot separate two files it can see, its silence about the real box means nothing.
at_risk_predicate_provable() {
	local label='the box check can say the other word' box wrote kept total
	box=$(mktemp -d "$work/at-risk-predicate-XXXX")
	printf 'rescued before this run started\n' >"$box/issue-1-quarantine-20000101T000000Z-aaa.patch"
	touch -d '2000-01-01 00:00:00' "$box/issue-1-quarantine-20000101T000000Z-aaa.patch"
	touch -d '2010-01-01 00:00:00' "$box/marker"
	printf 'written by the run itself\n' >"$box/issue-2-quarantine-20200101T000000Z-bbb.patch"
	touch -d '2020-01-01 00:00:00' "$box/issue-2-quarantine-20200101T000000Z-bbb.patch"
	# Same `|| true` as the box leg, and here it costs nothing to be uniform: this leg requires
	# 2 / 1 / 1, so a `find` that was stopped from looking returns 0 and goes RED. That is the asymmetry
	# the box leg's insulation leans on -- an ignored failure is safe where the expected answer is
	# non-zero, and dangerous where it is zero.
	wrote=$(find "$box" -name '*-quarantine-*.patch' -newer "$box/marker" 2>/dev/null | wc -l | tr -d '[:space:]') || true
	kept=$(find "$box" -name '*-quarantine-*.patch' ! -newer "$box/marker" 2>/dev/null | wc -l | tr -d '[:space:]') || true
	total=$(find "$box" -name '*-quarantine-*.patch' 2>/dev/null | wc -l | tr -d '[:space:]') || true
	if [ "$total" = 2 ] && [ "$wrote" = 1 ] && [ "$kept" = 1 ]; then
		pass=$((pass + 1))
		printf '  ok    %-34s planted 2, the check counts %s as this run and %s as earlier, so\n' "$label" "$wrote" "$kept"
		printf '          the ok above is the predicate answering and not a find that matched nothing.\n'
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s planted 2 (one dated 2000, one 2020, marker 2010); the check\n' "$label"
		printf '          answered total=%s this-run=%s earlier=%s. The leg above reads that as clean.\n' \
			"$total" "$wrote" "$kept"
	fi
	return 0
}
at_risk_predicate_provable

# The insulation, asked whether it does anything. Every count in the two legs above ends in `|| true`,
# which the last paragraph explains as the difference between "the suite dies mid-file" and "the count
# comes back 0". An `ok` on the insulated arm alone would prove nothing -- a `find` that simply
# succeeded would print the same 0 -- so this leg runs both arms, the same assignment with and without
# the `|| true`, against the same two absent paths: a box that is not there and a marker that was never
# created. The insulated arm has to return 0 and stay alive; the uninsulated one has to die. If the
# second arm ever comes back alive, the first arm's 0 has stopped meaning that `|| true` saved it, and
# the note printed by the failure is the same one this file prints everywhere else: the ok is the check
# working, not the check being blind.
the_insulation_is_load_bearing() {
	local label='a count survives a box it cannot open' w2 alive dead
	w2=$(mktemp -d "$work/insulation-XXXX")
	alive=$(bash -c 'set -euo pipefail
		x=$(find "$1" -name "*-quarantine-*.patch" -newer "$2" 2>/dev/null | wc -l | tr -d "[:space:]") || true
		printf "%s" "$x"' _ "$w2/no-such-box" "$w2/no-such-marker") || alive='(died)'
	dead=$(bash -c 'set -euo pipefail
		x=$(find "$1" -name "*-quarantine-*.patch" -newer "$2" 2>/dev/null | wc -l | tr -d "[:space:]")
		printf "%s" "$x"' _ "$w2/no-such-box" "$w2/no-such-marker") || dead='(died)'
	if [ "$alive" = 0 ] && [ "$dead" = '(died)' ]; then
		pass=$((pass + 1))
		printf '  ok    %-34s insulated: rc=0 and the count is 0, and the shell lives; the\n' "$label"
		printf '          same assignment without `|| true` dies right there (rc non-zero, nothing\n'
		printf '          printed), which is what makes the 0 above an answer and not a rescue.\n'
	else
		fail=$((fail + 1))
		printf '  FAIL  %-34s insulated=%s uninsulated=%s. Expected 0 and (died): if the bare\n' "$label" "$alive" "$dead"
		printf '          form survives too, the `|| true` above is decoration and the counts may be\n'
		printf '          silently 0 for a reason nobody is testing for.\n'
	fi
	rm -rf "$w2"
	return 0
}
the_insulation_is_load_bearing

# The leg the review of #250 asked for by name -- "whatever lands, please add the leg that composes the
# two calls" -- and the reason it exists: the streak legs above call `factory_tree_stop` twice with
# nothing between them, which is a shape the shipped pass never has. Between the two calls the shipped
# pass puts a TICK-START and a session, and the reset that used to sit there made `attempt=2`
# unreachable for every tick unit: five abandoned ticks in one tree counted `attempt=1` five times and
# halted nothing. This drives the order the pass actually runs -- quarantine, tick, verdict, next
# pass -- and never calls the increment itself.
streak_composed_with_a_tick() { # tree where -> the counter and the tick that follows it
	local tree=$1 where=$2 label bad="" rc=0 v=""
	label="a streak survives its tick ($where)"

	# Pass 1: the tree is dirty from a dead tick, so this pass quarantines it and starts a tick. The
	# tick then dies the same way the last one did -- leaving work in the tree -- and the pass ends by
	# asking the tree what it thinks.
	q_reset "$tree" selftest
	q_dirty "$tree"
	rc=0
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || rc=$?
	[ "$rc" = 0 ] || bad="the first pass stopped the unit (exit $rc) instead of quarantining it"
	printf 'the next tick died here too\n' >>"$tree/tracked.txt"
	factory_quarantine_after_tick selftest "$tree"
	[ "$(factory_ledger_get selftest quarantine-count)" = 1 ] ||
		bad="${bad:+$bad; }the tick that left the tree dirty cleared the streak to $(factory_ledger_get selftest quarantine-count); it has to stay at 1"
	q_journal_has 'TREE-AFTER-TICK selftest streak=armed' ||
		bad="${bad:+$bad; }the journal never says the streak stayed armed after the tick"

	# Pass 2: exactly the same opening -- the tree is dirty, nobody cleaned it, this is what the dead
	# tick left -- and this is the pass that has to decide what a unit that keeps killing ticks costs.
	# Since #341 demand 3 the answer is its own turn, not the queue's pass: the mirror line has already
	# been written, so nothing is being guessed about the work any more, and the 14h34m #302 outage is
	# what the old scope cost. Exit 6, no marker, every other unit still ticked.
	rc=0
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || rc=$?
	[ "$rc" = 6 ] || bad="${bad:+$bad; }the second pass left $rc, want 6: 4 is the queue-wide halt demand 3 removed from this shape, and 0 means the streak cannot fire at all"
	[ ! -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }the second accident wrote the marker, so a unit that stopped short twice still freezes every other unit"
	q_journal_has 'UNIT-QUARANTINED' || bad="${bad:+$bad; }the journal does not name the unit's own skip as what happened"
	q_journal_has 'TREE-STREAK' &&
		bad="${bad:+$bad; }the shipped default printed the queue-wide escalation line"
	q_journal_has 'attempt=2' ||
		bad="${bad:+$bad; }the journal never counted attempt=2; the counter reads $(factory_ledger_get selftest quarantine-count)"
	# The armed line has to promise the scope this configuration actually produces, or the journal tells
	# the next operator a lie about what the next accident costs. Both tails are pinned, one per mode.
	q_journal_has "takes that unit's turn, not the queue's pass" ||
		bad="${bad:+$bad; }the armed line did not name the unit's turn as the price, so a reader of the journal cannot tell skip from halt"

	# The control, and it is the same shape with one thing changed: the tick finishes and leaves the
	# tree clean. Without it every assertion above is satisfied by a function that always halts -- the
	# exact behaviour #248 was filed against.
	q_reset "$tree" selftest
	q_dirty "$tree"
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || true
	factory_quarantine_after_tick selftest "$tree"
	q_journal_has 'TREE-AFTER-TICK selftest streak=cleared' ||
		bad="${bad:+$bad; }a tick that left the tree clean did not clear the streak"
	q_dirty "$tree"
	rc=0
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || rc=$?
	[ "$rc" = 0 ] || bad="${bad:+$bad; }a clean tick followed by an honest accident halted anyway (exit $rc)"
	[ "$(factory_ledger_get selftest quarantine-count)" = 1 ] ||
		bad="${bad:+$bad; }the streak after the clean tick reads $(factory_ledger_get selftest quarantine-count), want 1"
	[ ! -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }the control wrote a HALT file"

	# The third arm, planted rather than argued: a tree git will not read back is not evidence that the
	# tree is fine. The exclude-file loop at `$work/excludes-is-a-loop` is the shape #228 measured; on a
	# git that drops the patterns saying nothing it is simply DIRTY, which arms the streak for the other
	# reason, so the wording is only demanded when the verdict really is UNKNOWN.
	q_reset "$tree" selftest
	q_dirty "$tree"
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || true
	git -C "$tree" config core.excludesFile "$work/excludes-is-a-loop"
	v=$(verdict "$tree")
	factory_quarantine_after_tick selftest "$tree"
	[ "$(factory_ledger_get selftest quarantine-count)" = 1 ] ||
		bad="${bad:+$bad; }a tree reading ${v%%$'\t'*} cleared the streak to $(factory_ledger_get selftest quarantine-count); neither UNKNOWN nor DIRTY is a clean verdict"
	case "$v" in
	UNKNOWN*)
		q_journal_has 'streak=armed the tree could not be read' ||
			bad="${bad:+$bad; }the verdict was UNKNOWN and the journal did not say so -- it printed the dirty sentence instead, which is the wrong reason"
		;;
	esac
	git -C "$tree" config --unset core.excludesFile >/dev/null 2>&1 || true
	q_state "$tree"

	# The knob's control, and it re-runs the COMPOSITION rather than a bare pair of calls, because a
	# shape the shipped pass never has is what let `attempt=2` go unreachable on the tick path once
	# already. With `FACTORY_STREAK_HALT=1` these same two passes must produce the pre-#341 escalation:
	# marker written, exit 4, `TREE-STREAK` -- the shape #405's re-probe legs (this issue's first two
	# demands) drive, and the escape hatch an operator keeps. One variable separates this from the two
	# passes above, so the two halves of this leg differ by the knob and by nothing else.
	q_dirty "$tree"
	q_knob_saved=$FACTORY_STREAK_HALT
	FACTORY_STREAK_HALT=1
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || true
	printf 'the next tick died here too\n' >>"$tree/tracked.txt"
	factory_quarantine_after_tick selftest "$tree"
	q_journal_has 'the next quarantine of this unit is the second and halts' ||
		bad="${bad:+$bad; }with the knob on, the armed line still promised the unit's turn -- a journal that names the wrong scope is the defect this file is about"
	rc=0
	factory_tree_stop TICK-HALTED selftest "$tree" >/dev/null 2>&1 || rc=$?
	FACTORY_STREAK_HALT=$q_knob_saved
	[ "$rc" = 4 ] || bad="${bad:+$bad; }knob=1 left $rc, want 4: the queue-wide halt an operator asked for did not fire"
	[ -e "$FACTORY_HALT" ] || bad="${bad:+$bad; }knob=1 wrote no marker, so #405's re-probe has nothing to re-ask"
	q_journal_has 'TREE-STREAK' || bad="${bad:+$bad; }knob=1 did not print the queue-wide sentence"
	q_journal_has 'attempt=2' ||
		bad="${bad:+$bad; }knob=1 did not count attempt=2; the counter reads $(factory_ledger_get selftest quarantine-count)"
	q_state "$tree"

	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s quarantine, tick, verdict, next pass -> attempt=2 takes the unit, not the queue\n' \
		"$label"
	return 0
}

for q_tree in "$repo" "$wt"; do
	q_where=primary
	[ "$q_tree" = "$wt" ] && q_where=worktree
	streak_composed_with_a_tick "$q_tree" "$q_where"
done

# A streak is only fair if it can end. The counter is what makes "halt on the second accident" safe,
# and a counter that only ever grows turns that safety rule into the #248 outage with a delay built in:
# any unit that has been quarantined once in its life halts the queue forever on its next accident,
# however long ago the first was and however many ticks ran in between. So the clearing of the streak
# is a shipped-text fact the same way the halt call sites are -- the behaviour is exercised by the legs
# above, the call site is what nothing else would notice.
streak_reset_after_tick_end() { # dir -> 0 when the tick's streak is cleared once the session has run
	awk '
		/TICK-START \$unit tree=/ { start = NR }
		/timeout --signal=TERM --kill-after=/ { ran = NR }
		/factory_quarantine_after_tick "\$unit" "\$tree"/ { if (ran && NR > ran && start) found = 1 }
		END { exit found ? 0 : 1 }
	' "$1/factory/factory.sh" 2>/dev/null
}

streak_reset_gated_on_the_tree() { # dir -> 0 when that clear sits behind the tree's own verdict
	awk '
		/^factory_quarantine_after_tick\(\)/ { f = 1 }
		f && /verdict=\$\(factory_tree_dirt "\$tree"\)/ { asked = NR }
		f && /factory_quarantine_reset "\$unit"/ { if (asked) found = 1 }
		END { exit found ? 0 : 1 }
	' "$1/factory/common.sh" 2>/dev/null
}

streak_reset_after_conflict() { # dir -> 0 when a resolved conflict clears the pr unit's streak
	awk '
		/CONFLICT-RESOLVED pr:\$pr/ { hit = NR }
		/factory_quarantine_reset "pr:\$pr"/ { if (hit && NR - hit <= 6) found = 1 }
		END { exit found ? 0 : 1 }
	' "$1/factory/factory.sh" 2>/dev/null
}

streak_reset_wired() {
	local label="a tick ends the streak" root=$HERE/.. bad=""
	streak_reset_after_tick_end "$root" ||
		bad="no factory_quarantine_after_tick of \"\$unit\" \"\$tree\" after the session has run"
	streak_reset_gated_on_the_tree "$root" ||
		bad="${bad:+$bad; }the clear is not behind factory_tree_dirt, so a tick clears the streak whatever its tree looks like"
	streak_reset_after_conflict "$root" || bad="${bad:+$bad; }no reset follows CONFLICT-RESOLVED"
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s, so the quarantine counter only ever rises and the\n' "$label" "$bad"
		printf '          second honest accident of any unit halts every other unit forever.\n'
	else
		pass=$((pass + 1))
		printf '  ok    %-34s cleared after the tick on a clean tree, and at CONFLICT-RESOLVED\n' "$label"
	fi

	# The controls: the same scans over copies with the thing each scan looks for taken out. A scan that
	# still says yes is matching something else -- here, matching the function's own definition in
	# common.sh, which is exactly how the previous version of this leg could read "wired" at a call site
	# that made the streak unreachable.
	mkdir -p "$work/streak/factory"
	sed '/factory_quarantine_after_tick "\$unit" "\$tree"/d' "$root/factory/factory.sh" >"$work/streak/factory/factory.sh"
	cp "$root/factory/common.sh" "$work/streak/factory/common.sh"
	if streak_reset_after_tick_end "$work/streak"; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s still finds the call after deleting it, so the scan\n' "control: $label"
		printf '          matches something else and the ok above means nothing.\n'
	else
		printf '        control: deleting the call after the session is refused, so the ok above is\n'
		printf '        the scan working and not the scan matching a definition.\n'
	fi
	sed '/verdict=\$(factory_tree_dirt "\$tree")/d' "$root/factory/common.sh" >"$work/streak/factory/common.sh"
	if streak_reset_gated_on_the_tree "$work/streak"; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s still finds the gate after deleting the verdict, so the\n' "control: $label"
		printf '          clear is not pinned to the tree and an unreadable tree would end the streak.\n'
	else
		printf '        control: taking the verdict out of the function is refused too -- the clear is\n'
		printf '        pinned to the tree, not merely to a tick having been attempted.\n'
	fi
	return 0
}
streak_reset_wired

# ------------------------------------------------------------- the mirror's other half: the bytes
#
# `#250`'s mirror is rendered out of the stash, and for a binary path that rendering declines by
# default: `git stash show -p` prints `Binary files a/shot.png and b/shot.png differ` and no payload,
# so the mirror is 45 bytes of refusal, the `[ ! -s ]` guard passes, the tree is cleaned, and the
# journal advertises `mirror=<absolute path>` that restores nothing. The legs above count paths and so
# cannot see it -- they plant text. These plant bytes and ask the only question that matters: does the
# mirror, applied to a fresh clone of the base, put the original digests back?
q_mkbin_repo() { # where -> a throwaway repo holding one committed binary and one committed text file
	local d="$work/binrepo-$1"
	mkdir -p "$d"
	git init -q "$d"
	git -C "$d" config user.email selftest@invalid
	git -C "$d" config user.name selftest
	printf 'SHOT\210\000\001\002OLD\000\377\n' >"$d/shot.png"
	printf 'before\n' >"$d/notes.md"
	git -C "$d" add -A
	git -C "$d" commit -qm 'the committed capture'
	printf '%s\n' "$d"
}

q_stash_of() { # -> the stash the newest TREE-QUARANTINED journal line names, empty when it names none
	local line=""
	line=$(grep -F 'TREE-QUARANTINED' "$FACTORY_LOG/supervisor.log" 2>/dev/null | tail -n 1) || true
	printf '%s\n' "$line" | sed -n 's/.*stash=\([^ ]*\).*/\1/p'
}

mirror_carries_its_binary() { # where -> apply the shipped mirror to a fresh clone and compare digests
	local where=$1 label bad="" rc=0 qout="" d="" clone="" want_a="" want_b="" want_c="" m="" s=""
	label="the mirror carries its binary ($where)"
	d=$(q_mkbin_repo "$where")
	# The unit ledger, not just the tree: the streak legs above leave `selftest` armed at 1 on purpose,
	# and a quarantine that inherits that count halts on its first accident -- which is the new arm
	# working, but is not what this leg is asking about.
	factory_ledger_clear selftest quarantine-count
	factory_ledger_clear selftest halt-notice
	mkdir -p "$FACTORY_LOG"
	: >"$FACTORY_LOG/supervisor.log"
	printf 'SHOT\210\000\001\002NEW\000\377\376\n' >"$d/shot.png"
	printf 'SHOT\210\000\001\002ORPHAN\000\n' >"$d/orphan.png"
	printf 'after\n' >>"$d/notes.md"
	want_a=$(sha256sum "$d/shot.png" | cut -d' ' -f1)
	want_b=$(sha256sum "$d/orphan.png" | cut -d' ' -f1)
	want_c=$(sha256sum "$d/notes.md" | cut -d' ' -f1)

	rc=0
	qout=$(factory_tree_stop TICK-HALTED selftest "$d" 2>&1) || rc=$?
	[ "$rc" = 0 ] || bad="the unit was stopped (exit $rc): $(printf '%s' "$qout" | tr '\n' ' ' | cut -c1-300)"
	m=$(q_mirror_of)
	s=$(q_stash_of)
	[ -n "$m" ] && [ -s "$m" ] || bad="${bad:+$bad; }the journal named no usable mirror"

	# The mirror must contain the payload, and the text edit in the same tree has to survive with it:
	# `git apply` refuses a whole patch when one binary hunk has no header, so a mirror that carries
	# only the sentence takes the notes.md edit down with it.
	if [ -n "$m" ]; then
		grep -q 'GIT binary patch' "$m" ||
			bad="${bad:+$bad; }the mirror has no 'GIT binary patch' block -- it is the rendering that declines"
		grep -q 'Binary files' "$m" &&
			bad="${bad:+$bad; }the mirror carries the sentence git prints instead of the bytes"
		clone="$work/binclone-$where"
		if git clone -q "$d" "$clone" 2>/dev/null && (cd "$clone" && git apply "$m" 2>/dev/null); then
			[ "$(sha256sum "$clone/shot.png" | cut -d' ' -f1)" = "$want_a" ] ||
				bad="${bad:+$bad; }applying the mirror did not restore shot.png byte for byte"
			[ "$(sha256sum "$clone/orphan.png" | cut -d' ' -f1)" = "$want_b" ] ||
				bad="${bad:+$bad; }applying the mirror did not restore the untracked orphan.png"
			[ "$(sha256sum "$clone/notes.md" | cut -d' ' -f1)" = "$want_c" ] ||
				bad="${bad:+$bad; }applying the mirror did not restore the text edit"
		else
			bad="${bad:+$bad; }the mirror would not apply to a fresh clone of the base at all"
		fi
		# The opposite polarity, measured off the same stash rather than argued: the rendering without
		# `--binary` is non-empty AND unusable, which is the pair the size guard cannot tell apart. An
		# assertion that cannot say "refused" here is an assertion that never applied anything.
		if [ -n "$s" ] && git -C "$d" stash show -p --include-untracked "$s" >"$work/nobin-$where.patch" 2>/dev/null; then
			[ -s "$work/nobin-$where.patch" ] || bad="${bad:+$bad; }control: the flagless rendering was empty, so nothing here isolates the flag"
			clone="$work/binclone2-$where"
			if git clone -q "$d" "$clone" 2>/dev/null && (cd "$clone" && git apply "$work/nobin-$where.patch" 2>/dev/null); then
				bad="${bad:+$bad; }control: the flagless mirror applied, so the ok above does not rest on the flag"
			else
				printf '        control: the same stash rendered without --binary is a non-empty patch that\n'
				printf '        `git apply` refuses outright -- which is what the size guard could not see.\n'
			fi
		else
			bad="${bad:+$bad; }control: the stash could not be re-rendered, so the flagless arm never ran"
		fi
	fi

	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s mirror applies to a fresh clone; all three digests match\n' "$label"
	return 0
}

mirror_carries_its_binary capture

# `refs/stash` is repo-global across linked worktrees, so the stack a rescue pops is not its own. The
# two legs below were the review's non-blocking findings, and both are the class the whole file is
# about: one restores somebody else's work into this unit's tree, the other leaves a file behind that
# tells the next reader about a process that no longer exists.
unstash_does_not_reach_past_its_own_entry() {
	local label="a rescue undoes its own stash" d="" sha1="" sha2="" out="" bad=""
	d=$(q_mkbin_repo unstash)
	printf 'mine\n' >>"$d/notes.md"
	git -C "$d" stash push -u -qm "supervisor quarantine selftest x"
	sha1=$(git -C "$d" rev-parse -q --verify refs/stash)
	printf 'theirs\n' >>"$d/notes.md"
	git -C "$d" stash push -u -qm "supervisor quarantine other-unit y"
	sha2=$(git -C "$d" rev-parse -q --verify refs/stash)
	[ -n "$sha1" ] && [ -n "$sha2" ] && [ "$sha1" != "$sha2" ] ||
		bad="the fixture did not produce two stash entries; it produced '${sha1:-none}' and '${sha2:-none}'"
	# Ours is under someone else's now. The pop must stop and name the entry, not take the top one.
	out=$(factory_tree_unstash "$d" "$sha1")
	[ -z "$(git -C "$d" status --porcelain)" ] ||
		bad="${bad:+$bad; }it popped the stack anyway, restoring the top entry into a tree that never held it"
	printf '%s' "$out" | grep -q 'was NOT put back' ||
		bad="${bad:+$bad; }it did not say the work was left in stash: ${out:-it said nothing}"
	printf '%s' "$out" | grep -qF -- "${sha1:0:9}" ||
		bad="${bad:+$bad; }the sentence does not name the sha the work is actually in"
	# The control: with its own entry on top, the same call must still do the rescue.
	out=$(factory_tree_unstash "$d" "$sha2")
	git -C "$d" status --porcelain | grep -q 'notes.md' ||
		bad="${bad:+$bad; }control: with its own entry on top it restored nothing (said: ${out:-nothing})"
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s refuses a stack it does not own, names stash %s\n' "$label" "${sha1:0:9}"
	return 0
}

rescue_leaves_no_temporary_behind() {
	local label="a rescue leaves no temp behind" d="" before=0 after=0 bad=""
	leak_probe() {
		find "$FACTORY_RUN" -name 'quarantine-error.*' 2>/dev/null | grep -c . || true
	}
	d=$(q_mkbin_repo leak)
	printf 'dirt from a dead tick\n' >>"$d/notes.md"
	factory_ledger_clear selftest quarantine-count
	before=$(leak_probe)
	factory_tree_stop TICK-HALTED selftest "$d" >/dev/null 2>&1 || true
	after=$(leak_probe)
	[ "$after" = "$before" ] ||
		bad="a successful quarantine left $((after - before)) quarantine-error file(s) in $FACTORY_RUN"
	# The control: one planted file has to move the number, or the ok above is a count of nothing.
	printf '' >"$FACTORY_RUN/quarantine-error.999999"
	after=$(leak_probe)
	[ "$after" != "$before" ] || bad="control: a planted quarantine-error.999999 was not counted"
	rm -f -- "$FACTORY_RUN/quarantine-error.999999"
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "$label" "$bad"
		return 0
	fi
	pass=$((pass + 1))
	printf '  ok    %-34s the run directory is the same size after a rescue as before\n' "$label"
	return 0
}
unstash_does_not_reach_past_its_own_entry
rescue_leaves_no_temporary_behind

# ---------------------------------------------------------------- the notice a halt never sent
#
# `factory_maybe_notice` is the only thing in the harness that speaks to a human, and it returns early
# for any unit that is not `pr:` -- so the halt of 9 Nov, on `unclaimed:247`, said nothing to anyone
# for 15h57m. These legs drive the halt itself with a fixture `gh` on PATH and assert the four things
# that make a notice real: it goes on the unit's own issue, it carries the marker's sentence, it is
# throttled, and a failed post is journaled without stamping the throttle.
notice_legs() {
	local label unit=unclaimed:247 tree=$repo n=0 body=""
	q_reset "$tree" "$unit"
	q_dirty "$tree"
	: >"$q_rec"
	mkdir -p "$FACTORY_LOG"
	: >"$FACTORY_LOG/supervisor.log"

	# The halt path, not factory_tree_stop: the notice belongs to the halt, so a leg that reached it
	# through a refused quarantine would be asserting the refusal's plumbing instead.
	if ! (PATH="$q_gh:$PATH" Q_GH_REC=$q_rec Q_GH_RC=0 factory_tree_halt TICK-HALTED "$unit" "$tree") >"$work/notice.out" 2>&1; then
		: # exit 4 is the halt's answer and the point of the call
	fi
	n=$(grep -c . "$q_rec" 2>/dev/null || true)
	body=$(cat "$q_rec.body" 2>/dev/null || printf '')

	if [ "$n" != 1 ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s the halt posted %s comments, want exactly one (record: %s)\n' "$label" "${n:-0}" "$(tr '\n' '|' <"$q_rec" 2>/dev/null)"
		return 0
	fi
	case "$body" in
	*'halted the whole queue'*) : ;;
	*)
		fail=$((fail + 1))
		printf '  FAIL  %-34s the comment does not say the queue stopped: %s\n' "$label" "${body:0:120}"
		return 0 ;;
	esac
	case "$body" in
	*"$tree"*) : ;;
	*)
		fail=$((fail + 1))
		printf '  FAIL  %-34s the comment never names the tree, which is the one thing a reader\n' "$label"
		printf '          cannot guess: %s\n' "${body:0:120}"
		return 0 ;;
	esac
	q_journal_has "HALT-NOTICED $unit #$unit" || q_journal_has "HALT-NOTICED $unit" || {
		fail=$((fail + 1))
		printf '  FAIL  %-34s the journal never records the notice, so a pass that spoke to a human\n' "$label"
		printf '          leaves no trace of having done it.\n'
		return 0
	}
	[ -n "$(factory_ledger_get "$unit" halt-notice)" ] || {
		fail=$((fail + 1))
		printf '  FAIL  %-34s the throttle was not stamped, so the next pass posts the same comment.\n' "$label"
		return 0
	}
	pass=$((pass + 1))
	printf '  ok    %-34s one comment on #%s, carrying the marker sentence\n' "a halt comments on its unit" "${unit##*:}"

	# The throttle: the same halt again, an hour of silence away, must not speak twice.
	rm -f -- "$q_rec" "$q_rec.body"
	: >"$FACTORY_LOG/supervisor.log"
	(PATH="$q_gh:$PATH" Q_GH_REC=$q_rec Q_GH_RC=0 factory_tree_halt TICK-HALTED "$unit" "$tree") >"$work/notice2.out" 2>&1 || true
	if [ -s "$q_rec" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s it posted again inside the throttle window:\n' "control: the notice is throttled"
		while IFS= read -r line; do printf '            %s\n' "$line"; done <"$q_rec"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s the second halt within the hour is silent\n' "control: the notice is throttled"
	fi

	# A post that fails has to be said AND left unstamped, or the harness believes it told someone.
	q_reset "$tree" "$unit"
	q_dirty "$tree"
	: >"$q_rec"
	rm -f -- "$q_rec.body"
	(PATH="$q_gh:$PATH" Q_GH_REC=$q_rec Q_GH_RC=1 factory_tree_halt TICK-HALTED "$unit" "$tree") >"$work/notice3.out" 2>&1 || true
	bad=""
	q_journal_has 'HALT-NOTICE-FAILED' ||
		bad="a refused post left no trace, so a halt nobody was told about reads in the journal like one everybody was"
	[ -z "$(factory_ledger_get "$unit" halt-notice)" ] ||
		bad="${bad:+$bad; }it stamped the throttle anyway, so the failure is never retried"
	if [ -n "$bad" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s %s\n' "a failed notice is said" "$bad"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s journaled as a failure, throttle left clear for the next pass\n' "a failed notice is said"
	fi

	# A unit that names no issue -- the shape `expect_halt` above uses -- must not reach for gh at all.
	q_reset "$tree" "$unit"
	q_dirty "$tree"
	: >"$q_rec"
	rm -f -- "$q_rec.body"
	(PATH="$q_gh:$PATH" Q_GH_REC=$q_rec Q_GH_RC=0 factory_tree_halt TICK-HALTED selftest "$tree") >"$work/notice4.out" 2>&1 || true
	if [ -s "$q_rec" ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-34s it commented on something for a unit that names no number:\n' "control: no number, no comment"
		while IFS= read -r line; do printf '            %s\n' "$line"; done <"$q_rec"
	else
		pass=$((pass + 1))
		printf '  ok    %-34s a unit with no issue number posts nothing\n' "control: no number, no comment"
	fi
	return 0
}
notice_legs

# --------------------------------------- the pass, run as a process, past the quarantine (#263)
#
# Every leg above drives a *function*. `expect_quarantine` calls `factory_tree_stop`, the mirror legs
# call `factory_tree_quarantine`, `stop_wiring` greps `factory.sh` for its call sites. None of them
# starts `factory/factory.sh`, and #263 measured what that costs: 54 mentions of `factory.sh` in this
# file at the tip this section was written against, every one of them a read of the text, and
#
#   asked of this file at 450a628, the tip this section was written against:
#     grep -c 'factory\.sh'                                                →  54
#     grep -cE '(bash|sh|exec|env)[[:space:]]+"?\$[A-Za-z_/]*factory\.sh'  →  0
#
# With the section in, the second one answers 1 once its own comments are out of the count
# (`grep -v '^[[:space:]]*#'`), and the one row is the `bash "$proc_dir/factory.sh"` inside `proc_run`
# below -- the thing this section adds. Asked with comments it answers 2, because the sentence you are
# reading quotes the pattern; that is why the honest form is written here rather than the bare grep.
# Every claim of the shape "factory.sh does X" was a claim about source text. The one property
# #248 was filed for is exactly such a claim -- a dirty tree is mirrored and the *pass carries on*,
# rather than writing `$FACTORY_HALT` and freezing 22 units for 15h57m -- and it lives in one line,
# `factory_tree_stop TICK-HALTED "$unit" "$tree" || return $?` above the `TICK-START` it lets happen.
#
# `--dry-run` cannot stand in for this, which is why the dry-run legs in the ask section do not
# already cover it: the dispatcher prints `DRY-RUN  tick unit=` and `continue`s before `factory_tick`
# is ever called, so a rehearsal never reaches `factory_tree_stop` at all. `factory_tree_stop`'s own
# `--dry-run` arm says the same thing from the other side -- it refuses to rehearse a rescue. The
# property is a property of the process, so it takes a process to test it.
#
# The fixture is the smallest queue that can express it: a throwaway trunk carrying the three shipped
# scripts, a clone of it (the supervisor fetches `origin` and cuts unit trees from `origin/main`, so
# it needs a real origin), issue 900 with a worktree planted dirty the way a killed tick leaves one,
# and issue 901 clean behind it. `gh` is a shim answering from payload files and refusing every write
# with 77; `opencode` is a stub that records which unit it was started for and exits 0, which is the
# state every post-tick arm was written for. Everything the run can reach is redirected into `$work`:
# `FACTORY_AT_RISK` included, because its default is the operator's real box holding the only copies
# of real work, and a leg that mirrored fixture dirt in there would be a leg that tidied the thing it
# exists to describe.
#
# Then the same fixture with one line of `common.sh` changed, twice over, because a green here is
# worth nothing unless the same fixture can be made red: the halt restored to its pre-#248 shape, and
# a quarantine that succeeds but reports failure. What those two measure is written where they run,
# and one of them contradicts #263's own account of the blast radius -- said there, not here, so the
# sentence is next to the number.
#
# What it costs, and on which machine it costs it. This is the first leg in the file to run the loop,
# so it pays for a fetch, three `git worktree add`, and a supervisor process per activation -- seven
# activations and three mutants. Two timed runs at each base, six at this head; every number below is
# a whole `bash selftest.sh`, on the host named beside it, because the one variable that decides
# whether a quoted cost means anything is the box it was taken on (H-0048's rule, and this paragraph is
# the case it was written for):
#
#   rodney-9950x, btrfs, ~/prj/at-risk present with 20 entries -- measured 10 Nov. The two base rows
#     were timed in a throwaway clone checked out at each sha (a base has to be timed in a tree that
#     holds a base's files, and this worktree holds none of them); the head row is this checkout:
#       450a628 (the section's base) . 338 legs, 337 passed 1 failed ... 10.67-10.71 s
#       adbe6e3 (origin/main) ........ 346 legs, 345 passed 1 failed ... 11.45-11.54 s
#       this head .................... 358 legs, all passed ........... 13.13-13.32 s, six runs
#     This head is twelve legs above main -- 358 minus 346, not 358 minus 345 -- and about +1.73 s
#     over it, so 0.14 s a leg. Eleven of those twelve are the section and the twelfth is `H-0087`'s
#     control, and the subtraction is over TOTALS because both bases carry a red leg: reading the two
#     `passed` columns against each other is how an eleven-leg section gets written down as twelve,
#     which is precisely what this paragraph said until `H-0089` corrected it. The spread between two
#     runs of the same tree is 0.2 s here, an eighth of the effect being claimed, so these are ranges
#     on purpose: a difference quoted to three decimals is a difference nobody measured. The one
#     failure at both bases is `the mirror box is the fixture's` reading the real 15:12Z rescue as this
#     file's crime -- the leg `H-0081` exists to fix, and it can only fail on a host that has the box.
#   the #264 reviewer's host, btrfs, no ~/prj/at-risk (one run each side, not two):
#       450a628 ......... 337 legs, none failed ... 28.8 s
#       that branch tip . 348 legs, none failed ... 34.9 s   (+6.1 s for the section's 11)
#       its base total sits one leg below this box's -- the same fs-dependent split #238 and #257
#       recorded on other legs, where the box leg has nothing to be red about -- and its branch tip
#       predates three commits of review fixes, so its head row is not this head's row.
#
# 0.14 s a leg here against 0.55 s there, the same fixture: four times the cost per leg, on top of a
# whole-suite run 2.7 times slower. Neither pair is the other's and neither is wrong, so the sentence
# that quotes one has to say which. Where the section
# came from: the tick before this one wrote it in 16 minutes and was stopped at its ceiling with the
# file still uncommitted, and `factory_tree_quarantine` mirrored it to
# `~/prj/at-risk/issue-263-quarantine-20261110T151215Z-2008e6100.patch` at 15:12:15Z; this is that file,
# `git apply`-ed onto the same blob it was cut from (`89687df`) plus the third control below and the
# numbers re-measured here. The mirror is the reason the paragraph says what it costs.

proc_work=$work/supervisor
proc_bin=$proc_work/bin
proc_fix=$proc_work/fixture
proc_rec=$proc_work/gh-calls
proc_up=$proc_work/up
mkdir -p "$proc_bin" "$proc_fix"

# One trunk, one commit, holding the shipped scripts, the decision log and a file a leg can dirty.
# The scripts are committed (not copied in afterwards) so the clone is clean the way a real checkout is: an untracked
# file here would put `dirty=1` in every `SUPERVISOR-AT` line and make the pass look like it was
# working in a tree somebody had left half-finished -- the very state the quarantine exists to refuse.
mkdir -p "$proc_up/factory"
git init -q "$proc_up"
git -C "$proc_up" config user.email fixture@invalid
git -C "$proc_up" config user.name fixture
git -C "$proc_up" checkout -qb main
cp "$HERE/common.sh" "$HERE/factory.sh" "$HERE/triage.sh" "$HERE/next-decision-id.sh" "$proc_up/factory/"
chmod +x "$proc_up/factory/factory.sh" "$proc_up/factory/triage.sh" "$proc_up/factory/next-decision-id.sh"
# The allocator and the decision log joined the trunk for #345's wiring legs: the subject there is
# the dispatch leaving the SESSION an environment in which `factory/next-decision-id.sh` journals its
# answer, and that is only observable if the session's own hands can run the real script against the
# real log inside the tree the pass gave it. A trunk without these two could only fake the call --
# and a fake call proves nothing about an export.
printf '# Decisions\n## D-0001 · the trunk entry every allocation reads past\nbody\n' >"$proc_up/DECISIONS.md"
printf 'alpha\nbeta\ngamma\n' >"$proc_up/tracked.txt"
git -C "$proc_up" add -A
git -C "$proc_up" commit -qm 'fixture harness: the shipped scripts, and a file to leave uncommitted'

# The queue, as the shim serves it: two open issues, no pull request in any state, nothing merged. So
# `triage.sh` answers exactly two `unclaimed` rows, and the unit behind the quarantined one is a row
# the pass has to reach on its own -- not a row this file planted as an expectation.
#
# Both connections carry `pageInfo.hasNextPage: false` because the shipped query asks for it: a page
# that does not answer the bound reads as a page that stopped short (H-0103), and the refusal takes
# the whole issue half with it -- which is how this fixture came to print `PASS units=0` and eleven
# red legs the day the two changes met. A fake that answers less than the code asks for is not a
# smaller GitHub; it is a different one.
printf '{"login":"supervisor"}\n' >"$proc_fix/user.json"
printf '{"data":{"repository":{"pullRequests":{"pageInfo":{"hasNextPage":false},"nodes":[]},"issues":{"pageInfo":{"hasNextPage":false},"nodes":[{"number":900,"stateReason":"NONE","labels":{"nodes":[]}},{"number":901,"stateReason":"NONE","labels":{"nodes":[]}}]}}}}\n' >"$proc_fix/graphql.json"
# The label list the tick's classifier sees. The escalation name comes from its one home rather
# than being spelled, because a leg that hardcodes it goes stale the day #311 renames it (the
# census is esc_one_home).
printf '[{"name":"bug"},{"name":"%s"}]\n' "$(bash "$HERE/escalation-label.sh")" >"$proc_fix/labels.json"
printf '[]\n' >"$proc_fix/pr-open.json"
printf '[]\n' >"$proc_fix/pr-bodies.json"
printf '[]\n' >"$proc_fix/pr-merged.json"
printf '[{"number":900,"title":"unit A: the tree a dead tick left dirty","updatedAt":"2026-11-10T00:00:00Z"},{"number":901,"title":"unit B: the clean unit behind it","updatedAt":"2026-11-10T00:00:01Z"}]\n' >"$proc_fix/issues.json"
# The tick's delivery read (`gh pr list --head <branch>`). It is not what any leg below asserts; it
# is answered so a tick ends the way a delivered tick ends, and the journal carries only the property
# under test rather than `TICK-UNDELIVERED` and a bundle write for a unit that never existed.
printf '[{"number":9001}]\n' >"$proc_fix/pr-head.json"
# (#370) The trunk's newest push run, as every fixture activation reads it. GREEN and shaped the
# way gh 2.46.0's `run list --json` actually answers (lowercase status/conclusion, measured): a
# fixture pass must not print TRUNK-RED for a reason unrelated to its own legs, and the shape a
# fixture serves should be the measured one. Legs of the trunk family repoint PROC_TRUNK_CI.
printf '[{"databaseId":44240957485,"headSha":"d4559fd5de2646e6ae4ad13755e81a50289c17d3","status":"completed","conclusion":"success","createdAt":"2026-11-18T04:58:25Z"}]\n' >"$proc_fix/run-list.json"

# `--json` is a field list, and a fixture that ignores it answers a question nobody asked.
#
# `gh pr list --json a,b` replies with exactly `a` and `b`, and refuses a name the payload has not
# got. Both fixture shims used to parse `--json` for one thing only -- telling two payloads apart --
# and then hand over the whole file. So a shipped read that STOPPED asking for a field kept receiving
# it, and every leg that asserts something about that field stayed green while the read went blind.
# This is the inverse of the hazard this file's own header names ("a change to what triage.sh asks
# for ... changes what these legs see"), and #279 measured the sentence false at this commit:
#
#   `--json number,title,updatedAt` at factory/triage.sh:563 reduced to `--json number,title`,
#   `bash factory/selftest.sh` -> `387 passed, 0 failed`, identical to the unpunctured run, while the
#   debug rows still printed `issue 232 delivered` -- a verdict `delivered_claim` (triage.sh:509)
#   refuses to render on an empty `updatedAt`. The field arrived from the fixture, not from the read.
#
# One heredoc, installed into both payload directories, because the rule being fixed here is one that
# lived in a single branch of one shim and nowhere else: H-0108 (PR #278) projected the merged
# payload at its own dispatch site, and #279 counted six payload sites still served blind. A rule
# written at a call site is a rule for that call site.
install_gh_fields() { # install_gh_fields <payload-dir> -> the --json semantics both fixture shims obey
	[ -d "$1" ] || {
		printf 'selftest: no payload directory at %s, so the field list would go unenforced\n' "$1" >&2
		return 1
	}
	cat >"$1/fields.sh" <<'GHFIELDS'
# fields.sh -- what `gh --json` does to a payload, for the fixture `gh` in factory/selftest.sh.
# Installed by `install_gh_fields`, sourced by both fixture shims, never run directly.
#
# `jq -n` in the projection is not decoration: `--slurpfile` binds the payload and leaves the input
# empty, so a filter written against `.` runs zero times and writes nothing at exit 0 (H-0108's
# discovery, written out because it fails silently and in exactly the direction that reads as green).
gh_json_payload() { # <payload-file> <field-list> -> that payload as `gh --json` answers it
	local file=$1 want=${2:-} carry missing field
	# No `--json` means the caller asked for the endpoint's own document -- `gh api user`,
	# `gh api graphql` -- which has no field list to obey. Verbatim, as before.
	if [ -z "$want" ]; then
		cat "$file"
		return 0
	fi
	# `--json` answers a list of rows. Anything else behind it means the dispatch above served the
	# wrong payload to this call, which is the failure that makes a claim list silently empty.
	if ! jq -e 'type == "array"' "$file" >/dev/null 2>&1; then
		printf '%s: --json was asked of a payload that is not a list of rows: %s\n' \
			"${0##*/}" "$file" >&2
		return 9
	fi
	carry=$(jq -r '[.[] | keys[]] | unique | join(",")' "$file") || return 9
	# A field no row carries is refused out loud, the way `gh` refuses it, rather than answered with
	# an empty column. Silence is how a fixture quietly becomes the specification: a read that asks
	# for something the repository holds and the fixture does not would get nothing back and every
	# leg beside it would call that a pass. An EMPTY payload carries nothing by definition, so it
	# says nothing about the field list -- `gh` checks a name against its own schema, not against the
	# rows that happen to be in the window, and the unlegged reads run against `[]` every pass.
	missing=$(jq -rn --arg j "$want" --arg c "$carry" '
		($j | split(",")) as $want | ($c | split(",")) as $have
		| if $c == "" then "" else (($want - $have) | join(",")) end') || return 9
	if [ -n "$missing" ]; then
		local IFS=,
		for field in $missing; do
			printf 'Unknown JSON field: "%s"\n' "$field" >&2
		done
		printf 'Available fields: %s\n' "$carry" >&2
		return 1
	fi
	jq -c --arg j "$want" '
		($j | split(",")) as $f
		| [.[] | with_entries(select(.key as $k | $f | index($k)))]' "$file"
}
GHFIELDS
}
install_gh_fields "$proc_fix"

cat >"$proc_bin/gh" <<'PROCGH'
#!/usr/bin/env bash
# Fixture gh for the process legs. One recorded line per call, payloads from $PROC_FIXTURE, and two
# refusals: an unhandled read exits 9 (a shim that shrugs and prints `[]` turns a leg green without
# exercising anything -- CLAIMSHIM's rule), and a write to the queue exits 77 except the two verbs a
# supervisor uses to *talk* rather than to change state.
#
# `issue comment` is allowed and recorded rather than refused, and it is allowed only because this
# `gh` is a file: it cannot reach GitHub. The halt control below needs the notice to succeed, because
# the halt-notice legs already own what a failed notice does, and a control whose journal reads
# `HALT-NOTICE-FAILED` is measuring the shim instead of measuring the halt.
set -eu
here=${PROC_FIXTURE:?PROC_FIXTURE names the payload directory}
rec=${PROC_GH_REC:?PROC_GH_REC names the record file}
# shellcheck disable=SC1090 -- installed by install_gh_fields, beside the payloads it projects
. "$here/fields.sh"
printf '%s\n' "$*" >>"$rec"
# A `--body-file` payload is deleted by its producer the moment this fake returns, so a leg
# that pins what a notice actually SAID can only take the bytes at call time. Content names
# the file: `$rec` is one path shared by every box in this family and `proc_new` truncates
# it per box, so ordinal names would collide and a later fixture would silently overwrite an
# earlier box's payload -- the same trap the `cp` of the record below exists for. #432: the
# transport line proves a comment was ASKED FOR; these copies are what let a leg pin the
# attempt count, the stash sha and the mirror path inside it.
case "$*" in
*--body-file*)
	_bfprev=''
	_bfile=''
	for _barg in "$@"; do
		[ "$_bfprev" = '--body-file' ] && _bfile=$_barg
		_bfprev=$_barg
	done
	if [ -n "$_bfile" ] && [ -f "$_bfile" ]; then
		mkdir -p -- "$rec.bodies" 2>/dev/null || true
		cp -- "$_bfile" "$rec.bodies/$(cksum <"$_bfile" | cut -d' ' -f1)" 2>/dev/null || true
	fi ;;
esac

case "$1:$2" in
'pr:merge' | 'pr:review' | 'pr:edit' | 'pr:request-reviewers' | 'issue:close' | 'issue:reopen' | 'issue:edit')
	printf 'proc-shim: a leg tried to CHANGE THE QUEUE: %s\n' "$*" >&2
	exit 77 ;;
esac

jqprog=''
state=''
jsonf=''
head=''
args=("$@")
i=0
while [ "$i" -lt "${#args[@]}" ]; do
	case "${args[$i]}" in
	--jq) jqprog=${args[$((i + 1))]} ;;
	--state) state=${args[$((i + 1))]} ;;
	--json) jsonf=${args[$((i + 1))]} ;;
	--head) head=${args[$((i + 1))]} ;;
	esac
	i=$((i + 1))
done

emit() { # emit <payload> -> the fields the caller named, then its own --jq, both run by the real jq
	local file=$1 src
	if [ ! -f "$file" ]; then
		printf 'proc-shim: no payload for this call: %s\n' "$file" >&2
		exit 8
	fi
	# The field list is obeyed, not merely parsed to choose a payload. gh_json_payload is the same
	# file CLAIMSHIM sources, because #279 is a fix that existed in one shim and not the other.
	src=$(gh_json_payload "$file" "$jsonf") || exit 1
	if [ -n "$jqprog" ]; then
		printf '%s\n' "$src" | jq -r "$jqprog"
	else
		printf '%s\n' "$src"
	fi
}

case "$1 $2" in
'auth status') exit 0 ;;
'api user') emit "$here/user.json" ;;
'api graphql') emit "$here/graphql.json" ;;
'issue list') emit "$here/issues.json" ;;
# #313: triage.sh reads the repository's label list whenever nothing is parked, so a fake that does not
# answer it would put a read-failure sentence in every tick leg's stderr. Same doctrine as the header
# above: a fake that answers less than the code asks for is a different GitHub, not a smaller one.
'label list') emit "$here/labels.json" ;;
'issue comment') exit 0 ;;
'issue view')
	# (#362) `gh issue view <n> --json state,closedAt --jq <expr>`, addressed per number the way
	# `issue comment <n>` is. The projection is ONE OBJECT here, not a list of rows: `gh issue view`
	# answers a single issue and hands `--jq` that object, so routing this through `emit` -- which
	# builds the array the `list` reads need -- would hand the shipped filter an array, and it would
	# read a jq index error as a gh that refused. The field list is still obeyed, by wrapping the
	# object for `gh_json_payload` and unwrapping the row it returns: asking for `stateReason`, which
	# the shipped gh 2.46.0 refuses outright, fails HERE the way it fails THERE -- `Unknown JSON
	# field` at exit 1. No payload for the number is no answer: exit 8, as `emit` refuses.
	_num=${3:-}
	_obj="$here/issue-$_num.json"
	if [ ! -f "$_obj" ]; then
		printf 'proc-shim: no payload for this call: %s\n' "$_obj" >&2
		exit 8
	fi
	_wrap=$(mktemp)
	printf '[%s]\n' "$(cat "$_obj")" >"$_wrap"
	_rows=$(gh_json_payload "$_wrap" "$jsonf") || { rm -f "$_wrap"; exit 1; }
	rm -f "$_wrap"
	if [ -n "$jqprog" ]; then
		printf '%s\n' "$_rows" | jq -r ".[0] | ($jqprog)"
	else
		printf '%s\n' "$_rows" | jq -c '.[0]'
	fi
	exit 0 ;;
'pr list')
	# One read, three payloads, told apart by the flag that differs between them -- the same rule
	# CLAIMSHIM records and for the same reason: a shim that serves the body payload to the field
	# read makes a claim list silently empty.
	if [ -n "$head" ]; then emit "$here/pr-head.json"; exit 0; fi
	case "$state" in
	open)
		case "$jsonf" in
		*body*) emit "$here/pr-bodies.json" ;;
		*) emit "$here/pr-open.json" ;;
		esac ;;
	merged) emit "$here/pr-merged.json" ;;
	*)
		printf 'proc-shim: unhandled pr list --state %s\n' "$state" >&2
		exit 9 ;;
	esac ;;
'run list')
	# #370: the trunk's own verdict, read once per activation by `factory_trunk_ci_lines`. Seeded
	# GREEN in the shape measured on gh 2.46.0 (lowercase status and conclusion), so no pass in
	# any family prints TRUNK-RED for a reason unrelated to its own legs. A leg that wants red,
	# empty or an off-contract body repoints PROC_TRUNK_CI at its own file; a missing file makes
	# `emit` refuse at 8, which is what an integration leg aims at to exercise the UNKNOWN arm
	# through a real activation.
	emit "${PROC_TRUNK_CI:-$here/run-list.json}" ;;
*)
	printf 'proc-shim: unhandled call: %s\n' "$*" >&2
	exit 9 ;;
esac
PROCGH
chmod +x "$proc_bin/gh"

# The model runtime. `factory_preflight` asks for `$FACTORY_OPENCODE` on PATH and `factory_tick` execs
# it through `timeout … env PWD=…`, so this stub is the thing the tick's exit status comes from. It
# records the unit it was started for -- which is the second, independent proof that a tick started:
# the journal line says the supervisor decided to, this file says a session was actually opened.
cat >"$proc_bin/opencode" <<'PROCRT'
#!/usr/bin/env bash
set -eu
title=''
prev=''
for a in "$@"; do
	[ "$prev" = --title ] && title=$a
	prev=$a
done
tree=$(printf '%s' "$*" | sed -n 's/.*Work only in this directory: \([^ ]*\).*/\1/p')
printf 'tick title=%s tree=%s\n' "${title:-none}" "${tree:-none}" >>"${PROC_TICKS:?PROC_TICKS names the tick record}"
# A control needs a session that FAILS. The title carries the unit (`factory unclaimed:900`), the same
# string the journal's TICK-START names, so this refuses one named unit's session and not a coin flip.
if [ -n "${PROC_TICK_FAILS:-}" ] && printf '%s' "$title" | grep -qF -- "$PROC_TICK_FAILS"; then
	printf 'fixture tick: %s fails, which is what the dispatcher is being asked about\n' "$PROC_TICK_FAILS"
	exit 1
fi
# #383 needs a session that IGNORES SIGTERM and outlives its ceiling. `timeout` without
# `--kill-after` waits forever for such a child, so the shipped harness escapes it only through
# the escalation this file has never exercised: `trap '' TERM` is what a wedged CLI with a signal
# handler is from the supervisor's side. Measured on this box before these arms were written, with
# `timeout --signal=TERM --kill-after=2 5` nested exactly as `factory_tick` nests it: the trapped
# stub died at 7s with 137 (128+SIGKILL, the escalation); the same stub without the trap died at
# 5s with 124. The sleep is 45s: long enough to outlive the 5s ceiling the legs set and the 20s
# pass bound of the no-kill-after control, short enough that the orphan a control leaves behind
# (the sleep, reparented when the outer TERM takes the pass but cannot cross into timeout's child
# group) expires by itself inside one suite run rather than sitting on the box for minutes.
if [ -n "${PROC_TICK_STALLS:-}" ] && printf '%s' "$title" | grep -qF -- "$PROC_TICK_STALLS"; then
	printf 'fixture tick: %s traps TERM and outlives its ceiling\n' "$PROC_TICK_STALLS"
	trap '' TERM
	sleep 45
	exit 0
fi
# The 124 arm of the same ceiling: no trap, so TERM at the deadline lands and the tick dies of it.
# Both arms exist because TICK-FAILED now tells 124 and 137 apart in words, and a fixture that can
# only produce one of the two lets the sentence about the other one rot untested -- which is the
# exact condition #383 was filed against.
if [ -n "${PROC_TICK_HANGS:-}" ] && printf '%s' "$title" | grep -qF -- "$PROC_TICK_HANGS"; then
	printf 'fixture tick: %s sleeps under default TERM handling\n' "$PROC_TICK_HANGS"
	sleep 45
	exit 0
fi
# #341 needs the `#302` shape: a session that exits 0 with finished, verified, UNCOMMITTED work in
# its tree -- that is the trigger the quarantine streak arms on. Only when PROC_DIRTY names the
# unit, so every other fixture sees exactly the stub it always saw.
if [ -n "${PROC_DIRTY:-}" ] && [ "${tree:-none}" != none ] && printf '%s' "$title" | grep -qF -- "$PROC_DIRTY"; then
	printf 'finished, verified, uncommitted\n' >>"$tree/undelivered-work.txt"
fi
# A leg that needs the session to run something INSIDE the tick's own environment (#345's wiring
# legs): the exports those legs pin (`FACTORY_LOG`, `FACTORY_TICK_UNIT`, `FACTORY_TICK_BRANCH`) are
# only observable from inside the session, so the stub executes the leg's script against the tree
# the prompt names. The variable is unset for every other leg in this file, and the stub's shipped
# behaviour is identical with the arm absent -- the two W-controls below prove the arm is reachable
# and the exports are what make it reach.
if [ -n "${PROC_TICK_ALLOC:-}" ]; then
	if [ -z "$tree" ]; then
		printf 'fixture tick: PROC_TICK_ALLOC is set but the prompt carried no tree to work in\n' >&2
		exit 1
	fi
	bash "$PROC_TICK_ALLOC" "$tree"
fi
exit 0
PROCRT
chmod +x "$proc_bin/opencode"

# systemd's journal, for the reaping read every activation now makes (#246). Without this the fixture
# would read the OPERATOR's real journal: the leg's verdict would change whenever a real pass held, and
# a check whose answer comes from the machine rather than from what was planted discriminates nothing --
# the same objection `H-0125` raises about a `journalctl` stub that honours its own flags. `PROC_REAP`
# picks the transcript so one stub serves both the shipped run (`clean`, the default, so an ordinary
# activation looks ordinary) and a planted hold (`held`). The transcripts are the box's own 11 Nov
# activations with the unit renamed, and they terminate on `Deactivated.` rather than `Finished <unit>`
# on purpose: nothing exports `$FACTORY_SERVICE_UNIT` only on a fresh box -- under a supervisor tick
# the unit's own Environment= assignment is inherited, so only the name-blind arms may be load-bearing.
cat >"$proc_bin/journalctl" <<'PROCJ'
#!/usr/bin/env bash
case "${PROC_REAP:-clean}" in
held)
	printf '%s\n' \
		'2026-11-11T08:44:08.869637+00:00 h factory.sh[1969281]: 2026-11-11T08:44:08Z END rc=0 ticks_started=1' \
		'2026-11-11T08:45:08.999972+00:00 h systemd[4485]: fixture.service: State '"'"'stop-sigterm'"'"' timed out. Killing.' \
		'2026-11-11T08:45:09.000077+00:00 h systemd[4485]: fixture.service: Killing process 1971081 (winedevice.exe) with signal SIGKILL.' \
		'2026-11-11T08:45:09.002985+00:00 h systemd[4485]: fixture.service: Deactivated.'
	;;
none) : ;;
clean)
	printf '%s\n' \
		'2026-11-10T17:09:10.131057+00:00 h factory.sh[828665]: 2026-11-10T17:09:10Z END rc=0 ticks_started=1' \
		'2026-11-10T17:09:10.131574+00:00 h systemd[4485]: fixture.service: Deactivated.'
	;;
esac
# The journal-location read of #260 asks the same backend a different question -- which directory did
# the pass BEFORE this one write to -- and gets the same answer, so the same stub serves it. The window
# it is handed holds no `LOG-AT` line by default, which is the unknown arm and also the honest state of
# a fixture box whose unit has no earlier activation. `PROC_LOG_PREV` plants one, because both
# polarities have to be plantable: "the loop moved trees" and "the loop stayed put" are two fixtures,
# and the machine's own journal can only ever be one of them.
if [ -n "${PROC_LOG_PREV:-}" ]; then
	printf '%s\n' \
		'2026-11-10T17:09:09.000000+00:00 h factory.sh[828000]: 2026-11-10T17:09:09Z LOG-AT '"$PROC_LOG_PREV"
fi
exit 0
PROCJ
chmod +x "$proc_bin/journalctl"

# proc_new <name> -> a fresh clone of the fixture trunk in its own box, with every FACTORY_* path
# beside it. A fixture per activation set, because the control has to be the same fixture as the
# shipped run with ONE line different -- not a different queue, a different tree, a different shim.
proc_repo=''
proc_dir=''
proc_trees=''
proc_risk=''
proc_log=''
proc_stash=''
proc_rundir=''
proc_halt=''
proc_ticks=''
proc_out=''
proc_journal=''
proc_rc=0
# Set by `proc_kill_enable` (#364) and read by `proc_run` as the pass's `BASH_ENV`: a file that SIGKILLs
# the supervisor at a named sentence. Empty means no trap, which is every fixture but two.
proc_kill=''
proc_new() {
	local name=$1
	proc_repo=$proc_work/$name
	proc_dir=$proc_repo/factory
	proc_trees=$proc_work/trees-$name
	proc_risk=$proc_work/at-risk-$name
	proc_log=$proc_work/log-$name
	proc_stash=$proc_work/ledger-$name
	proc_rundir=$proc_work/run-$name
	proc_halt=$proc_work/HALT-$name
	proc_ticks=$proc_work/ticks-$name.log
	git clone -q "$proc_up" "$proc_repo"
	git -C "$proc_repo" config user.email fixture@invalid
	git -C "$proc_repo" config user.name fixture
	mkdir -p "$proc_trees" "$proc_risk" "$proc_log" "$proc_stash" "$proc_rundir"
	: >"$proc_ticks"
	: >"$proc_rec"
}

# Unit A's tree, planted the way the outage was found: a tree that exists, on its own branch, with a
# tracked edit and an untracked file nobody else holds. It exists before the pass so `factory_worktree`
# returns it instead of cutting a clean one -- that is the state, and the ledger of the pass is that it
# must be mirrored and cleaned, not that this file gets to say it is clean.
proc_plant() { # -> the planted tree, and $proc_planted counts the paths git agrees are dirty
	local tree=$proc_trees/issue-900
	git -C "$proc_repo" worktree add -q -b issue-900 "$tree" origin/main
	printf 'the work a tick died with\n' >>"$tree/tracked.txt"
	printf 'untracked and nowhere else\n' >"$tree/scratch-notes.txt"
	proc_planted=$(git -C "$tree" status --porcelain 2>/dev/null | grep -c . || true)
}

# proc_run <tag> -> the shipped supervisor, as a process, over the fixture. `timeout` because a hung
# pass must arrive as a failed leg, not as a wedged suite: this is the first leg here that can hang,
# and the file has a trap and a tally that a wedged run never reaches.
proc_run() {
	local tag=$1
	: >"$proc_log/supervisor.log"
	# One tick record per activation. Both activations of a fixture append to one file otherwise, and a
	# leg that counts sessions for "the pass" would then be counting two passes.
	proc_ticks=$proc_work/ticks-$tag.log
	: >"$proc_ticks"
	proc_rc=0
	# `BASH_ENV` reaches the pass only when a kill is armed (#364's two fixtures). An empty value is
	# ignored by bash, but it is a variable this suite did not set before #364 and every other leg here
	# starts its pass with exactly the environment it started with before, so the variable is added to
	# the call rather than set to nothing.
	local pass_kill=()
	[ -z "$proc_kill" ] || pass_kill=(BASH_ENV="$proc_kill")
	# #383's two knobs, and the pass bound, added only when a leg asks: every other proc_run in this
	# file then keeps the shipped defaults it has always used -- including `FACTORY_TICK_KILL_AFTER`,
	# whose value belongs to common.sh alone and must not be re-spelled here as a literal. Later env
	# assignments win in `env`, so a leg's FACTORY_TICK_TIMEOUT overrides the 30 below.
	local pass_knobs=()
	[ -z "${proc_tick_timeout:-}" ] || pass_knobs+=(FACTORY_TICK_TIMEOUT="$proc_tick_timeout")
	[ -z "${proc_tick_kill_after:-}" ] || pass_knobs+=(FACTORY_TICK_KILL_AFTER="$proc_tick_kill_after")
	env PATH="$proc_bin:$PATH" "${pass_kill[@]}" \
		PROC_FIXTURE="$proc_fix" PROC_GH_REC="$proc_rec" PROC_TICKS="$proc_ticks" \
		PROC_TICK_FAILS="${proc_tick_fails:-}" \
		PROC_DIRTY="${proc_dirty:-}" \
		PROC_TICK_ALLOC="${proc_tick_alloc:-}" \
		PROC_TICK_STALLS="${proc_tick_stalls:-}" \
		PROC_TICK_HANGS="${proc_tick_hangs:-}" \
		FACTORY_DIR="$proc_dir" FACTORY_ROOT="$proc_repo" FACTORY_HARNESS="$proc_repo" \
		FACTORY_REPO=example/repo FACTORY_REVIEWER=someoneelse \
		FACTORY_OPENCODE=opencode FACTORY_AGENT=factory \
		FACTORY_LOG="$proc_log" FACTORY_LEDGER="$proc_stash" FACTORY_RUN="$proc_rundir" \
		FACTORY_TREES="$proc_trees" FACTORY_AT_RISK="$proc_risk" FACTORY_HALT="$proc_halt" \
		FACTORY_BASE=main FACTORY_MAX_TICKS=4 FACTORY_BUDGET=120 \
		FACTORY_TICK_TIMEOUT=30 FACTORY_FETCH_TIMEOUT=10 "${pass_knobs[@]}" \
		timeout --signal=TERM --kill-after=10 "${proc_pass_timeout:-180}" bash "$proc_dir/factory.sh" \
		>"$proc_work/$tag.out" 2>&1 || proc_rc=$?
	proc_journal=$proc_work/$tag.journal
	cp -- "$proc_log/supervisor.log" "$proc_journal" 2>/dev/null || : >"$proc_journal"
	proc_out=$proc_work/$tag.out
}

# proc_mutate <anchor> <line> -> the fixture's common.sh with one line after the shipped one. It
# refuses unless the anchor occurs exactly once: a mutant planted on the wrong line measures nothing.
# Anchor and line arrive through ENVIRON, never `awk -v`, which eats backslashes (H-0196, gawk 5.2.1).
proc_mutate() {
	local anchor=$1 line=$2 hits
	hits=$(PMUT_ANCHOR=$anchor awk 'index($0, ENVIRON["PMUT_ANCHOR"]) { c++ } END { print c + 0 }' "$HERE/common.sh")
	[ "$hits" = 1 ] || {
		printf '            the mutant anchor occurs %s time(s) in factory/common.sh, so it would\n' "$hits" >&2
		printf '            not be planted where it is described. Anchor:\n              %s\n' "$anchor" >&2
		return 1
	}
	PMUT_ANCHOR=$anchor PMUT_LINE=$line awk '{ print } index($0, ENVIRON["PMUT_ANCHOR"]) { print ENVIRON["PMUT_LINE"] }' \
		"$HERE/common.sh" >"$proc_dir/common.sh" || return 1
	grep -qF -- "$line" "$proc_dir/common.sh" || {
		printf '            the mutant line is not in the copy, so the control ran shipped code\n' >&2
		return 1
	}
	return 0
}

proc_journal_line() { # <journal> <needle> -> the first line carrying needle, empty when there is none
	awk -v n="$2" 'index($0, n) { print; exit }' "$1"
}

# The legs. Each one asks about the shipped run: fixture `shipped`, activation 1 with unit A dirty.
#
# A leg prints what it REQUIRES, not the name of the function that asked. The first version printed
# `$*`, so every one of these lines ended in `proc_did_run` and the sentences lived only in the pull
# request -- the wrong artifact for the thing a person reads at 3 a.m., which is this output. A name
# says a function ran; it does not say two units had to be ticked. The name is still one line above
# every sentence in the source, and a failing predicate prints its own detail under the FAIL line, so
# nothing became harder to find; what was impossible to find from the log was the promise.
proc_leg() { # proc_leg <label> <requires> command...
	local label=$1 requires=$2
	shift 2
	if [ "$#" -eq 0 ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-36s %s\n' "$label" 'no command given, so this leg asked nothing at all'
		return 0
	fi
	if "$@"; then
		pass=$((pass + 1))
		printf '  ok    %-36s %s\n' "$label" "$requires"
	else
		fail=$((fail + 1))
		printf '  FAIL  %-36s %s\n' "$label" "$requires"
	fi
	return 0
}

proc_new shipped
proc_plant
proc_p1=$proc_planted
proc_run shipped-1
proc_j1=$proc_journal
proc_t1=$proc_ticks
proc_rc1=$proc_rc
proc_out1=$proc_out
proc_run shipped-2
proc_j2=$proc_journal

# The legs name the activation they read, because the second activation sees the tree the first one
# rescued: by then it is clean, and a leg that asks that pass whether a quarantine happened is asking
# the wrong pass. The first version of this section did exactly that and printed five failures over a
# run in which activation one had quarantined, mirrored and carried on correctly -- the journal of the
# activation *after* the accident says nothing about the accident, which is the same trap the section
# exists to keep the harness out of, arriving at the fixture instead of the production code.
proc_did_run() {
	local sessions
	# The fixture before the mutant. `proc_plant` asks git how many paths it left dirty, so this is a
	# second opinion and not the leg restating its own wish. It used to carry a second reason -- that a
	# tree nobody dirtied reached the same `TREE-CLEAN` as the failure being controlled for and the
	# journal could not tell the two apart. #267 fixed that sentence, so the count is now only what it
	# always primarily was: proof there was work here for a rescue to describe. The arm itself is pinned
	# by the two legs that read this fixture's journal below, not by this count.
	if [ "${proc_p1:-0}" != 2 ]; then
		printf '            the fixture tree has %s dirty path(s), not the two this section plants, so
' "${proc_p1:-nothing}" >&2
		printf '            every line below describes a clean tree instead of the state under test.
' >&2
		return 1
	fi
	sessions=$(grep -c '^tick ' "$proc_t1" 2>/dev/null || true)
	[ "$proc_rc1" = 0 ] || {
		printf '            the supervisor exited %s rather than 0 (124 is the timeout refusing to\n' "$proc_rc1" >&2
		printf '            let a hung pass wedge this suite). Its output:\n' >&2
		tail -n 12 "$proc_out1" | sed 's/^/              /' >&2
		return 1
	}
	[ -s "$proc_j1" ] || {
		printf '            no journal at all, which is the quietest failure in this harness and the\n' >&2
		printf '            one the tally above would have printed as an ok three legs down.\n' >&2
		return 1
	}
	case "$(proc_journal_line "$proc_j1" ' PASS ')" in
	*'units=2'*) : ;;
	*) printf '            the queue was not two units, so a TICK-START for 901 below would prove\n' >&2
		printf '            nothing about a queue this pass was actually walking:\n              %s\n' \
			"$(proc_journal_line "$proc_j1" ' PASS ')" >&2
		return 1 ;;
	esac
	[ "${sessions:-0}" = 2 ] || {
		printf '            %s session(s) were opened for a 2-unit queue, so the runtime stub and the\n' "${sessions:-0}" >&2
		printf '            journal disagree about whether a tick ran:\n' >&2
		sed 's/^/              /' "$proc_t1" >&2
		return 1
	}
	return 0
}
proc_leg 'the pass runs, over two units' 'two units dispatched, one session opened for each' proc_did_run

proc_quarantined_and_mirrored() {
	local line mirror
	line=$(proc_journal_line "$proc_j1" 'TREE-QUARANTINED unclaimed:900')
	[ -n "$line" ] || {
		printf '            unit A was never quarantined. That activation'"'"'s journal:\n' >&2
		sed 's/^/              /' "$proc_j1" | cut -c1-150 >&2
		return 1
	}
	case "$line" in
	*'attempt=1'*) : ;;
	*) printf '            the first quarantine of a unit that has never been quarantined is not\n' >&2
		printf '            attempt=1, so the streak arithmetic the halt depends on is wrong here:\n' >&2
		printf '              %s\n' "$line" >&2
		return 1 ;;
	esac
	# The journal's finding is the sentence an operator acts on, so it has to name what was planted --
	# the verdict's own words, not a count (#228's rule about asking git the stat-cache question).
	case "$line" in
	*'modified: tracked.txt'*'scratch-notes.txt'*) : ;;
	*) printf '            the finding does not name both planted paths, so it sends a reader looking\n' >&2
		printf '            for one file where the tree left two:\n              %s\n' "$line" >&2
		return 1 ;;
	esac
	mirror=${line##*mirror=}
	[ -s "$mirror" ] || {
		printf '            the journal names a mirror that is not there: %s\n' "${mirror:-nothing}" >&2
		printf '            A `mirror=` that restores nothing is the #250 failure, and it is the one\n' >&2
		printf '            thing that makes this pass allowed to clean the tree at all.\n' >&2
		return 1
	}
	# The rescue has to land in the box this leg owns. `FACTORY_AT_RISK`'s default is the operator's
	# real `~/prj/at-risk`, holding the only copies of work that is not this suite's to duplicate.
	case "$mirror" in
	"$proc_risk"/*) : ;;
	*) printf '            the mirror left the fixture: %s is not under %s\n' "$mirror" "$proc_risk" >&2
		return 1 ;;
	esac
	# And the mirror is the dirt, not a file git wrote and emptied: one edited path and one new path
	# render two hunks in `stash show -p --include-untracked`, measured. A mirror of one of the two is
	# a half rescue that journals as a whole one.
	if [ "$(grep -c '^diff --git' "$mirror")" != 2 ]; then
		printf '            the mirror holds %s file(s); the tree left two behind, so it is a half\n' \
			"$(grep -c '^diff --git' "$mirror")" >&2
		printf '            rescue: %s\n' "$mirror" >&2
		return 1
	fi
	return 0
}
proc_leg 'quarantines A, mirrors both paths' 'A at attempt=1, both paths named, the mirror on disk' proc_quarantined_and_mirrored

proc_no_halt() {
	[ ! -e "$proc_halt" ] || {
		printf '            the pass wrote %s: %s\n' "$proc_halt" "$(tr -d '\n' <"$proc_halt")" >&2
		printf '            That file is read before triage, so writing it is how one dirty unit\n' >&2
		printf '            becomes every other unit'"'"'s outage -- the 15h57m #248 was filed for.\n' >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_j1" 'TICK-HALTED ')" ]; then
		printf '            it halted without writing the marker, which halts nothing and reads as\n' >&2
		printf '            a halt in every later reading of the journal:\n              %s\n' \
			"$(proc_journal_line "$proc_j1" 'TICK-HALTED ')" >&2
		return 1
	fi
	return 0
}
proc_leg '…and leaves no halt file' 'no halt marker, and no TICK-HALTED line either' proc_no_halt

# The clause #262's acceptance leg has been carrying unpinned since it was written: "still starts a
# tick for unit B". Two observables, because the journal line alone is #263's text scan one level up --
# the supervisor's own word for its decision. The stub's record is that decision's effect.
proc_ticked_b() {
	local started
	started=$(proc_journal_line "$proc_j1" 'TICK-START unclaimed:901')
	[ -n "$started" ] || {
		printf '            no TICK-START for the clean unit behind the quarantined one. Journal:\n' >&2
		sed 's/^/              /' "$proc_j1" | cut -c1-150 >&2
		return 1
	}
	case "$(cat "$proc_t1")" in
	*issue-901*) : ;;
	*) printf '            the journal says a tick started and no session was opened for it:\n' >&2
		printf '              %s\n' "$started" >&2
		sed 's/^/              /' "$proc_t1" >&2
		return 1 ;;
	esac
	# TICK-START has to come after the quarantine, or "past the quarantine" is a story about two
	# unrelated lines -- a pass that quarantined A last week would print both.
	awk '
		index($0, "TREE-QUARANTINED unclaimed:900") { q = NR }
		index($0, "TICK-START unclaimed:901") { t = NR }
		END { exit (q && t && t > q) ? 0 : 1 }' "$proc_j1" || {
		printf '            the TICK-START is not after the TREE-QUARANTINED, so the pass did not go\n' >&2
		printf '            past anything: quarantine at line %s, tick at line %s.\n' \
			"$(awk 'index($0,"TREE-QUARANTINED unclaimed:900"){print NR; exit}' "$proc_j1")" \
			"$(awk 'index($0,"TICK-START unclaimed:901"){print NR; exit}' "$proc_j1")" >&2
		return 1
	}
	return 0
}
proc_leg '…then starts a tick for unit B' 'B ticked after the quarantine, with a session for it' proc_ticked_b

# The other half of "the pass continued", and the half #263 did not ask for. A first quarantine
# returns 0 -- the tree is mirrored and clean, so the unit whose tree was rescued gets its turn in the
# same pass. Make `factory_tree_stop` report that success as a failure, which is the mutation #263 names
# first, and this is the assertion that notices.
proc_quarantined_unit_got_its_turn() {
	awk '
		index($0, "TREE-QUARANTINED unclaimed:900") { q = NR }
		index($0, "TICK-START unclaimed:900") { t = NR }
		END { exit (q && t && t > q) ? 0 : 1 }' "$proc_j1" || {
		printf '            unit A was rescued and then left without a turn: the quarantine is at\n' >&2
		printf '            line %s and its TICK-START is at line %s (0 means never).\n' \
			"$(awk 'index($0,"TREE-QUARANTINED unclaimed:900"){print NR; exit}' "$proc_j1")" \
			"$(awk 'index($0,"TICK-START unclaimed:900"){print NR; exit}' "$proc_j1")" >&2
		return 1
	}
	return 0
}
proc_leg '…and gives the rescued unit its turn' 'A ticked again, after its own quarantine' proc_quarantined_unit_got_its_turn

# A quarantine that survives its own activation and then freezes the queue tomorrow is the same outage
# wearing a delay, so the second activation is part of the claim rather than a bonus. Its tree is clean
# by now -- activation one rescued it -- so what this pass proves is that nothing was left armed: no
# halt file, no streak, and both units ticked again.
proc_next_activation_runs() {
	if [ "$proc_rc" != 0 ]; then
		printf '            the second activation exited %s, not 0.\n' "$proc_rc" >&2
		return 1
	fi
	if [ -n "$(proc_journal_line "$proc_journal" 'HALTED ')" ]; then
		printf '            the second activation halted: %s\n' \
			"$(proc_journal_line "$proc_journal" 'HALTED ')" >&2
		return 1
	fi
	if [ -n "$(proc_journal_line "$proc_journal" 'TREE-STREAK ')" ]; then
		printf '            a clean second activation, with a tick between them, armed the streak:\n' >&2
		printf '              %s\n' "$(proc_journal_line "$proc_journal" 'TREE-STREAK ')" >&2
		return 1
	fi
	awk '/TICK-START unclaimed:900/ { a = 1 } /TICK-START unclaimed:901/ { b = 1 }
		END { exit (a && b) ? 0 : 1 }' "$proc_journal" || {
		printf '            the queue was alive but no tick ran for both units on the next activation.\n' >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	}
	if [ "$(cat "$proc_stash/unclaimed:900.quarantine-count" 2>/dev/null)" != 0 ]; then
		printf '            the streak is still armed at %s after a tick that ended clean, so the\n' \
			"$(tr -d '\n' <"$proc_stash/unclaimed:900.quarantine-count" 2>/dev/null || printf 'nothing')" >&2
		printf '            next honest accident halts every unit for a counter nobody reset.\n' >&2
		return 1
	fi
	return 0
}
proc_leg 'the next activation still works' 'exits 0, both units ticked, streak cleared to 0' proc_next_activation_runs

# ---------------- a tree left mid-merge gets cleared; every other mid-operation tree still halts (#328)

# `factory_tree_quarantine` could not clear a conflicted tree: `git stash push -u` refuses a half-merged
# index, and the refusal was the end of the story. #328 measured the cost, and these are its numbers, not
# a paraphrase -- `TREE-QUARANTINE-REFUSED pr:307 … quarantine refused: git stash failed :: error: could
# not write index factory/DECISIONS.md: needs merge`, then `CONFLICT-HALTED pr:307 … has uncommitted work
# (staged-but-uncommitted: AGENTS.md DECISIONS.md docs/factory.md (+13 more, 16 in all)`, then 54
# consecutive halted activations from `2026-11-12T04:22:36Z` to `14:36:08Z` = 10 h 13 min 32 s, with 37
# units queued throughout -- one of them an `APPROVED / CLEAN` pull request with 5/5 checks green.
#
# These legs plant the state in a LINKED WORKTREE, the shape the outage was found in. A unit's tree comes
# from `git worktree add`, which writes `.git` as a FILE reading `gitdir: <repo>/.git/worktrees/<name>`,
# and the operation's files live in that gitdir -- measured on a fresh `worktree add` with a planted
# conflict: `git rev-parse --git-dir` answers `<repo>/.git/worktrees/wt`, `$tree/.git/MERGE_HEAD` is
# ABSENT, `<gitdir>/MERGE_HEAD` EXISTS, `ls-files -u` has 3 entries. A guard written against the first path
# is dead in the field and green on a primary checkout, which is how an arm can exist in the file and
# still leave the queue halted. One leg below asserts the fixture's own shape for that reason: a planted
# state nobody verifies is a leg that passes on an empty tree (H-0043).
#
# They are in-process rather than a supervisor run like the `proc_*` section above: the thing under test
# is one function's verdict and its two arms, and the process-level claim ("the queue got past it")
# belongs to the legs above, which already pin `TREE-QUARANTINED`, the streak and the halt file. What
# this section adds is the shape the function is called on and the bytes the mirror must hold.

mm=$work/midmerge
mm_risk=$FACTORY_AT_RISK
mkdir -p "$mm"

mm_leg() { # mm_leg <label> <requires> command...
	local label=$1 requires=$2
	shift 2
	if [ "$#" -eq 0 ]; then
		fail=$((fail + 1))
		printf '  FAIL  %-38s %s\n' "$label" 'no command given, so this leg asked nothing at all'
		return 0
	fi
	if "$@"; then
		pass=$((pass + 1))
		printf '  ok    %-38s %s\n' "$label" "$requires"
	else
		fail=$((fail + 1))
		printf '  FAIL  %-38s %s\n' "$label" "$requires"
	fi
	return 0
}

mm_repo_new() { # mm_repo_new <dir> -> a repo whose main AND side write the same two paths, so a merge conflicts
	local r=$1
	mkdir -p "$r/sub"
	git init -q "$r"
	git -C "$r" config user.email selftest@example.invalid
	git -C "$r" config user.name selftest
	git -C "$r" config commit.gpgsign false
	printf 'base\n' >"$r/keepme.txt"
	printf 'other\n' >"$r/other.txt"
	printf 'deep\n' >"$r/sub/deep.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm base
	git -C "$r" branch -m main 2>/dev/null || git -C "$r" branch -m
	git -C "$r" checkout -qb side
	printf 'SIDE\n' >"$r/keepme.txt"
	printf 'side deep\n' >"$r/sub/deep.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm side-writes-both
	git -C "$r" checkout -q main
	printf 'MAIN\n' >"$r/keepme.txt"
	printf 'main deep\n' >"$r/sub/deep.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm main-writes-both
}

mm_wt_new() { # mm_wt_new <name> -> a fresh detached linked worktree at main, merge NOT yet started
	git -C "$mm_repo" worktree add -q --detach "$mm/$1" main 2>/dev/null
	printf '%s' "$mm/$1"
}

mm_merge() { # mm_merge <tree> -> start the conflict and say nothing
	git -C "$mm/$1" merge --no-commit --no-ff side >/dev/null 2>&1 || true
}

mm_repo=$mm/repo
mm_repo_new "$mm_repo"
mm_side=$(git -C "$mm_repo" rev-parse side)

# The tree the ticket describes: a conflicted merge, a resolution typed in by hand and never committed,
# one untracked file, and an edit to a path the merge did not touch.
mm_plant_full() { # mm_plant_full <name> -> conflicted tree with hand bytes, a staged path, scratch, an edit
	local t
	t=$(mm_wt_new "$1")
	mm_merge "$1"
	printf 'hand resolved, never committed\n' >"$t/keepme.txt"
	printf 'scratch\n' >"$t/notes.md"
	printf 'edited while conflicted\n' >>"$t/other.txt"
	# The tree #328 was reported in is `staged-but-uncommitted: … (+13 more, 16 in all)` -- resolutions
	# `git add`ed and never committed. `git add` of a path that is not itself unmerged is legal mid-merge
	# (measured: status `UU keepme.txt|M  staged.txt|`), so this tree holds a stage-0 entry ahead of HEAD
	# beside the three stages -- the half a worktree-vs-HEAD patch cannot tell from an unstaged write.
	printf 'added, never committed\n' >"$t/staged.txt"
	git -C "$t" add -- staged.txt
	printf '%s' "$t"
}

mm_wt=$(mm_plant_full wt)

# The fixture's own shape, before anything is believed about it. `git worktree add` writes `.git` as a
# one-line FILE, so the relative read this function replaces could not have seen the operation.
mm_fixture_is_linked() {
	[ -f "$mm_wt/.git" ] || {
		printf '            %s/.git is not a file, so this is not the tree shape #328 names and the\n' "$mm_wt" >&2
		printf '            detector below would pass on a primary checkout where it is not being asked.\n' >&2
		return 1
	}
	[ -e "$mm_wt/.git/MERGE_HEAD" ] && {
		printf '            %s/.git/MERGE_HEAD exists, so the relative read WOULD find it and the\n' "$mm_wt" >&2
		printf '            negative control below is not controlling anything.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'fixture: .git is a file, not a dir' 'the relative read cannot see MERGE_HEAD here' mm_fixture_is_linked

mm_detector_says_merge() {
	local got rc=0
	got=$(factory_tree_unmerged "$mm_wt") || rc=$?
	[ "$got" = merge ] || {
		printf '            factory_tree_unmerged said "%s", not merge. The tree has %s stage entries\n' \
			"${got:-nothing}" "$(git -C "$mm_wt" ls-files -u | wc -l | tr -d '[:space:]')" >&2
		printf '            and %s/.git/MERGE_HEAD is what MERGE_HEAD is called through the gitdir file.\n' "$mm_wt" >&2
		return 1
	}
	# rc 0, not 2: the detector's exit is the quarantine arm's switch, and 2 means "halt" there.
	[ "$rc" = 0 ] || {
		printf '            it said merge and then exited %s; 0 is the arm that clears, 2 is the halt.\n' "$rc" >&2
		return 1
	}
	return 0
}
mm_leg 'the detector names a mid-merge tree' 'merge, rc 0, from a gitdir FILE' mm_detector_says_merge

# The mechanism the ticket was filed against, pinned rather than trusted: this is why the merge arm sits
# before the stash instead of inside its failure handler. A tree where `git stash` starts WORKING again
# is a tree where this arm is redundant, and the leg says so out loud.
mm_still_refuses() {
	local t out rc=0
	t=$(mm_wt_new refuse)
	mm_merge refuse
	out=$(git -C "$t" stash push -u -m "supervisor quarantine unclaimed:909 x" 2>&1) || rc=$?
	if [ "$rc" = 0 ]; then
		printf '            `git stash push -u` SUCCEEDED on a conflicted tree (git %s), so the merge\n' "$(git --version | sed 's/^git version //')" >&2
		printf '            arm is no longer the only way out and this leg should be retired, not\n' >&2
		printf '            patched: %s\n' "$(printf '%s' "$out" | tr '\n' ' ' | cut -c1-140)" >&2
		return 1
	fi
	case "$out" in
	*could\ not\ write\ index* | *needs\ merge*) : ;;
	*) printf '            it refused, but not with the sentence the ticket recorded (%s), so the\n' \
		"$(printf '%s' "$out" | tr '\n' ' ' | cut -c1-140)" >&2
		printf '            failure being routed here is a different one:\n' >&2
		printf '              %s\n' "$(git -C "$t" status --porcelain | tr '\n' ' ')" >&2
		return 1 ;;
	esac
	# The part that made it an outage rather than an error message: the refusal changes nothing, so the
	# tree is still mid-merge and the caller had no way to know which operation to end.
	git -C "$t" rev-parse -q --verify MERGE_HEAD >/dev/null || {
		printf '            the failed stash removed MERGE_HEAD, which is not what #328 measured and\n' >&2
		printf '            would mean the old arm was leaving trees in a state nobody described.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'git stash still refuses this tree' 'rc != 0, "needs merge", MERGE_HEAD left' mm_still_refuses

mm_quarantine_clears() {
	local out rc=0 dirt_rc=0
	out=$(factory_tree_quarantine 'unclaimed:910' "$mm_wt" 2>"$mm/q.err") || rc=$?
	if [ "$rc" != 0 ]; then
		printf '            quarantine of a mid-merge tree exited %s instead of clearing it.\n' "$rc" >&2
		printf '            stdout: %s\n' "${out:-nothing}" >&2
		printf '            stderr: %s\n' "$(tr '\n' ' ' <"$mm/q.err" | cut -c1-200)" >&2
		return 1
	fi
	# The journal line, field by field. `kind=` says which arm ran -- a reader triaging at 3 a.m. cannot
	# tell "the merge was aborted" from "the tree was stashed" without it. `merge=` is the side commit
	# #328 asked for by name, and it is the only way to re-offer the conflict from the journal alone.
	# `mirror=` is last because the caller reads it with `${line##*mirror=}`.
	case "$out" in
	"kind=merge merge=$mm_side stash="*" mirror="*) : ;;
	*) printf '            the journal line is %s, not "kind=merge merge=%s stash=<sha|none> mirror=<dir>".\n' \
		"${out:-nothing}" "${mm_side:0:9}" >&2
		if printf '%s' "$out" | grep -q "kind=merge"; then
			printf '            It says kind=merge, so the arm ran and the field it owes is the one missing here:\n' >&2
			printf '              merge= is read before the abort, which is what destroys MERGE_HEAD.\n' >&2
		fi
		return 1 ;;
	esac
	# `case`, not `test`: `"$mm_risk"/*` inside `[ ]` is a word the SHELL glob-expands before `test` ever
	# sees it, so with one file in the box it compares two equal paths and passes, and with two it hands
	# `test` too many arguments and fails -- which is exactly how this assertion went red in the full suite
	# and stayed green run alone. A case pattern is matched, not expanded.
	case "${out##*mirror=}" in
	"$mm_risk"/*) : ;;
	*) printf '            the journal line does not END with the mirror path (%s), so the caller'"'"'s\n' "${out##*mirror=}" >&2
		printf '            the `mirror=` read the caller uses -- ${line##*mirror=} -- would capture a\n' >&2
		printf '            field along with the path, and the journal would name an unusable directory.\n' >&2
		return 1 ;;
	esac
	case "$out" in
	*"$mm_risk"/*) : ;;
	*) printf '            the mirror left the fixture box: %s\n            It belongs under %s -- the\n' "${out:-nothing}" "$mm_risk" >&2
		printf '            default of FACTORY_AT_RISK is the operator'"'"'s real at-risk directory.\n' >&2
		return 1 ;;
	esac
	if git -C "$mm_wt" rev-parse -q --verify MERGE_HEAD >/dev/null; then
		printf '            the tree is still mid-merge: MERGE_HEAD is %s.\n' \
			"$(git -C "$mm_wt" rev-parse MERGE_HEAD)" >&2
		return 1
	fi
	# rc 1, not merely clean: rc 0 is `factory_tree_dirt`'s "yes there is dirt" and rc 2 is "I could not
	# read this tree". The caller's arms are written against all three.
	factory_tree_dirt "$mm_wt" >/dev/null || dirt_rc=$?
	[ "$dirt_rc" = 1 ] || {
		printf '            after a reported success the tree reads %s (rc %s); 1 is the word the\n' \
			"$(factory_tree_dirt "$mm_wt" 2>&1 | tr '\n' ' ' | cut -c1-120)" "$dirt_rc" >&2
		printf '            caller clears a streak on, and anything else leaves the unit halted.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'quarantine clears the merge' 'kind=merge, tree clean at rc 1, no MERGE_HEAD' mm_quarantine_clears

# Where the mirror went. Read back from the at-risk box rather than handed down from the leg above: a
# leg that inherits its fixture from a shell variable cannot be run alone, and this suite gets re-run
# one section at a time more often than any plan admits.
mm_dir() { # mm_dir -> the mid-merge mirror this section produced
	local d
	d=$(find "$mm_risk" -maxdepth 1 -type d -name 'wt-merge-quarantine-*' | sort | tail -n 1)
	[ -n "$d" ] || return 1
	printf '%s' "$d"
}

mm_mirror_holds_the_state() {
	local d
	d=$(mm_dir) || {
		printf '            no `wt-merge-quarantine-*` directory under %s, so the rescue has no copy.\n' "$mm_risk" >&2
		return 1
	}
	[ -s "$d/MANIFEST" ] || {
		printf '            %s has no MANIFEST, and a mirror nobody can interpret is bytes, not a copy.\n' "$d" >&2
		return 1
	}
	grep -q -- "$mm_side" "$d/MANIFEST" || {
		printf '            the MANIFEST does not name the side commit %s, so `git merge <sha>` -- the\n' "${mm_side:0:9}" >&2
		printf '            only verb that reproduces this conflict -- cannot be run from it.\n' >&2
		return 1
	}
	# All three stages, by content. Existence is not identity (#1703): a directory of empty stage files
	# is the same shape and restores nothing.
	local stage want
	for stage in 1 2 3; do
		case $stage in
		1) want=base ;;
		2) want=MAIN ;;
		3) want=SIDE ;;
		esac
		[ "$(cat "$d/unmerged/$stage/keepme.txt" 2>/dev/null)" = "$want" ] || {
			printf '            stage %s of keepme.txt holds "%s", not "%s" -- the index had base/ours/\n' \
				"$stage" "$(cat "$d/unmerged/$stage/keepme.txt" 2>/dev/null || printf 'nothing')" "$want" >&2
			printf '            theirs at the moment the tree was cleared.\n' >&2
			return 1
		}
	done
	[ "$(cat "$d/worktree/keepme.txt" 2>/dev/null)" = 'hand resolved, never committed' ] || {
		printf '            worktree/keepme.txt does not hold the bytes somebody typed in (%s), which is\n' \
			"$(cat "$d/worktree/keepme.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            the one copy of that work: `merge --abort` writes stage 2 over it and no stage\n' >&2
		printf '            entry contains it. This is the file the whole arm exists for.\n' >&2
		return 1
	}
	[ "$(cat "$d/untracked/notes.md" 2>/dev/null)" = scratch ] || {
		printf '            the untracked scratch file is not in the mirror, and `merge --abort` does not\n' >&2
		printf '            remove untracked files -- the stash that follows it is what takes them.\n' >&2
		return 1
	}
	# The staged half. `diff-HEAD.patch` carries staged content and unstaged content identically, so a
	# mirror without this file restores the bytes and silently drops the `git add` -- and the tree #328
	# was filed against had sixteen paths in exactly that state.
	[ -s "$d/diff-cached.patch" ] || {
		printf '            diff-cached.patch is %s, so the `git add`ed-and-never-committed path is not\n' \
			"$([ -e "$d/diff-cached.patch" ] && printf 'empty' || printf 'absent')" >&2
		printf '            in the copy: the restore would leave it unstaged and no reader could tell.\n' >&2
		return 1
	}
	grep -q '^diff --git a/staged.txt' "$d/diff-cached.patch" || {
		printf '            diff-cached.patch has no hunk for the staged path; it holds:\n' >&2
		sed 's/^/              /' "$d/diff-cached.patch" | head -n 6 >&2
		return 1
	}
	# The conflicted paths must NOT arrive as hunks here. They render as git's `* Unmerged path <p>`
	# notice (measured: 27 bytes for one conflicted path, no hunk), which `git apply` skips -- a hunk for
	# an unmerged path would make the whole file unusable, and the notice is what keeps it usable.
	grep -q '^\* Unmerged path keepme.txt$' "$d/diff-cached.patch" || {
		printf '            the conflicted path is not the notice line in diff-cached.patch. If it is a\n' >&2
		printf '            hunk, `git apply --cached` refuses the file; if it is absent, the notice form\n' >&2
		printf '            changed and the comment about skipping it is the thing that is wrong.\n' >&2
		return 1
	}
	grep -q '^diff --git a/other.txt' "$d/diff-cached.patch" && {
		printf '            other.txt -- written but never `git add`ed -- has a hunk in the STAGED patch,\n' >&2
		printf '            so this file no longer separates the two halves and the restore stages work\n' >&2
		printf '            nobody asked to stage.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'the mirror holds all three stages' 'stages 1/2/3, worktree bytes, untracked, staged half' mm_mirror_holds_the_state

# The claim #250 made about a patch mirror, asked of a directory one: a journal line that names bytes
# which do not restore the tree is worse than the halt, because it tells the reader the work is safe.
# This leg runs the recipe the MANIFEST printed, verbatim, in a tree at the same HEAD.
mm_round_trip() {
	local d t script
	d=$(mm_dir) || return 1
	t=$(mm_wt_new rt)
	sed -n '/^Want the bytes back/,/^$/p' "$d/MANIFEST" | grep -E '^ ' | sed 's/^  //' >"$mm/r1.sh" || {
		printf '            the MANIFEST has no "Want the bytes back" block, so there is no procedure\n' >&2
		printf '            for a person to run and this mirror is a pile of files.\n' >&2
		return 1
	}
	[ "$(grep -c . "$mm/r1.sh")" -ge 3 ] || {
		printf '            the extracted recipe is:\n' >&2
		sed 's/^/              /' "$mm/r1.sh" >&2
		return 1
	}
	if ! (cd "$t" && bash "$mm/r1.sh" >"$mm/r1.out" 2>&1); then
		printf '            the recipe the MANIFEST tells a person to run exits non-zero:\n' >&2
		sed 's/^/              /' "$mm/r1.sh" >&2
		sed 's/^/              /' "$mm/r1.out" >&2
		return 1
	fi
	[ "$(cat "$t/keepme.txt")" = 'hand resolved, never committed' ] || {
		printf '            after the recipe keepme.txt holds "%s". The typed-in resolution is the work\n' \
			"$(cat "$t/keepme.txt")" >&2
		return 1
	}
	[ "$(tail -n 1 "$t/other.txt")" = 'edited while conflicted' ] || {
		printf '            the edit to a path the merge did not touch did not come back (%s) -- that is\n' \
			"$(tr '\n' '|' <"$t/other.txt")" >&2
		printf '            the tracked work an ordinary quarantine would have put in a stash.\n' >&2
		return 1
	}
	[ "$(cat "$t/notes.md" 2>/dev/null)" = scratch ] || {
		printf '            the untracked file did not come back from the recipe.\n' >&2
		return 1
	}
	# The index, not just the bytes. `staged.txt` was `git add`ed and never committed; `other.txt` was
	# written and not staged. A recipe that only ran diff-HEAD.patch returns both as ` M` and the tree
	# looks restored while the `git add` is gone -- so the two must come back in different states.
	[ "$(git -C "$t" status --porcelain -- staged.txt)" = "A  staged.txt" ] || {
		printf '            staged.txt comes back as [%s], not [A  staged.txt]: the mirror held its bytes\n' \
			"$(git -C "$t" status --porcelain -- staged.txt)" >&2
		printf '            but not the fact that it had been added, which is the state a tick died in.\n' >&2
		return 1
	}
	[ "$(git -C "$t" status --porcelain -- other.txt)" = " M other.txt" ] || {
		printf '            other.txt comes back as [%s], not [ M other.txt] -- the recipe staged a path\n' \
			"$(git -C "$t" status --porcelain -- other.txt)" >&2
		printf '            that was only ever written, so the two halves are not separable anymore.\n' >&2
		return 1
	}
	# The conflicted path comes back as the bytes it held, markers included -- proof the patch carried
	# the worktree state and not a stage's. `diff HEAD --diff-filter=U` renders no hunk (measured, 0
	# bytes), and `diff --diff-filter=U` with no commit renders only the 32-byte notice
	# `* Unmerged path <p>`: non-empty, restores nothing, the exact shape H-0063 refuses.
	grep -q '<<<<<<<' "$t/sub/deep.txt" || {
		printf '            sub/deep.txt came back without conflict markers, so the mirror held a stage\n' >&2
		printf '            rather than the file as it stood.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'mirror restores the tree exactly' 'the MANIFEST recipe, run literally, returns it' mm_round_trip

mm_cherry_pick_halts() {
	local t before after out rc=0 dirs_before dirs_after
	t=$(mm_wt_new cp)
	git -C "$t" cherry-pick "$mm_side" >/dev/null 2>&1 || true
	git -C "$t" rev-parse -q --verify CHERRY_PICK_HEAD >/dev/null || {
		printf '            the fixture: no CHERRY_PICK_HEAD after a cherry-pick of %s, so this leg\n' "${mm_side:0:9}" >&2
		printf '            is asserting about a tree that is not in the shape it claims.\n' >&2
		return 1
	}
	before=$(git -C "$t" status --porcelain)
	dirs_before=$(find "$mm_risk" -maxdepth 1 -type d -name '*-merge-quarantine-*' | wc -l | tr -d '[:space:]')
	out=$(factory_tree_quarantine 'unclaimed:911' "$t" 2>"$mm/cp.err") || rc=$?
	[ "$rc" = 2 ] || {
		printf '            a cherry-pick conflict exited %s; 2 is the halt. stdout was %s\n' \
			"$rc" "${out:-nothing}" >&2
		return 1
	}
	case "$(cat "$mm/cp.err")" in
	*cherry-pick*) : ;;
	*) printf '            the refusal does not name the operation (%s), which is the whole complaint\n' \
		"$(tr '\n' ' ' <"$mm/cp.err" | cut -c1-160)" >&2
		printf '            about `git stash`'"'"'s `needs merge`: the reader cannot tell what to end.\n' >&2
		return 1 ;;
	esac
	after=$(git -C "$t" status --porcelain)
	[ "$before" = "$after" ] || {
		printf '            the halt moved the tree. Before:\n' >&2
		printf '%s\n' "$before" | sed 's/^/              /' >&2
		printf '            after:\n' >&2
		printf '%s\n' "$after" | sed 's/^/              /' >&2
		return 1
	}
	git -C "$t" rev-parse -q --verify CHERRY_PICK_HEAD >/dev/null || {
		printf '            the refusal cleared CHERRY_PICK_HEAD: an operator now has a conflicted index\n' >&2
		printf '            with no record of the operation that made it.\n' >&2
		return 1
	}
	dirs_after=$(find "$mm_risk" -maxdepth 1 -type d -name '*-merge-quarantine-*' | wc -l | tr -d '[:space:]')
	[ "$dirs_before" = "$dirs_after" ] || {
		printf '            it also wrote a mirror directory for a tree it refused (%s -> %s), so the\n' "$dirs_before" "$dirs_after" >&2
		printf '            at-risk box fills with copies of states this function never cleared.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'a cherry-pick still halts, untouched' 'rc 2, names cherry-pick, index and dirs unchanged' mm_cherry_pick_halts

# The delete/update conflict: one side deletes the path, so there is no stage 3, and the person may have
# deleted the worktree file as their answer. An abort writes a version back over both facts, so both are
# written down before it runs. The worktree is added LAST, at the finished tip -- added first it sits on
# the commit before main's edit, and merging a plain delete onto that resolves cleanly, which is how this
# leg first printed ok over a tree that had no conflict in it.
mm_repo_du() { # mm_repo_du <dir> -> main edits sub/deep.txt, side deletes it
	local r=$1
	mm_repo_new "$r"
	git -C "$r" checkout -q side
	git -C "$r" rm -q sub/deep.txt
	git -C "$r" commit -qm side-deletes-deep
	git -C "$r" checkout -q main
	printf 'main v2\n' >"$r/sub/deep.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm main-edits-deep
}

mm_delete_update() {
	local t d rc=0
	mm_repo_du "$mm/repo-du"
	git -C "$mm/repo-du" worktree add -q --detach "$mm/du" main 2>/dev/null
	t=$mm/du
	git -C "$t" merge --no-commit --no-ff side >/dev/null 2>&1 || true
	git -C "$t" rev-parse -q --verify MERGE_HEAD >/dev/null || {
		printf '            the delete/update merge did not conflict, so the fixture changed under the\n' >&2
		printf '            leg and it is pinning nothing.\n' >&2
		return 1
	}
	case "$(git -C "$t" status --porcelain -- sub/deep.txt)" in
	UD* | *DU*) : ;;
	*) printf '            sub/deep.txt reads "%s", not a delete/update conflict.\n' \
		"$(git -C "$t" status --porcelain -- sub/deep.txt)" >&2
		return 1 ;;
	esac
	rm -f "$t/keepme.txt"
	factory_tree_quarantine 'unclaimed:912' "$t" >"$mm/du.out" 2>"$mm/du.err" || rc=$?
	[ "$rc" = 0 ] || {
		printf '            quarantine of a delete/update conflict exited %s: %s\n' "$rc" \
			"$(tr '\n' ' ' <"$mm/du.err" | cut -c1-180)" >&2
		return 1
	}
	d=$(sed -n 's/.*mirror=\([^ ]*\).*/\1/p' "$mm/du.out" | head -n 1)
	# `if`, not `[ -n "$d" ] && [ -d "$d" ] || { … }`: that shape runs the refusal when `-n` passes and
	# `-d` fails, which is what is wanted, but it ALSO runs it when `-n` fails, and then the message
	# blames stdout for a mirror that was never named. SC2015 says the same thing more briefly.
	if [ -z "$d" ] || [ ! -d "$d" ]; then
		printf '            no mirror named on stdout: %s\n' "$(tr '\n' ' ' <"$mm/du.out")" >&2
		return 1
	fi
	# The hand-deleted path: no bytes to copy, so the fact is the absence. An abort writes `MAIN` back
	# over it, and a mirror that recorded nothing here would restore a file the person had removed.
	[ -e "$d/worktree/keepme.txt.ABSENT" ] || {
		printf '            the deleted conflicted path has no .ABSENT note (%s), so the mirror cannot\n' \
			"$(find "$d/worktree" -maxdepth 1 -mindepth 1 -printf '%f\n' 2>/dev/null | tr '\n' ' ')" >&2
		printf '            tell a later reader that the file was gone rather than never written.\n' >&2
		return 1
	}
	[ -e "$d/worktree/sub/deep.txt.ABSENT" ] && {
		printf '            a path that EXISTS got the .ABSENT note, so the mirror records an absence\n' >&2
		printf '            that is not there and the restore would skip a file it should write.\n' >&2
		return 1
	}
	[ "$(cat "$d/unmerged/2/sub/deep.txt" 2>/dev/null)" = 'main v2' ] || {
		printf '            stage 2 of the deleted path is "%s", not main'"'"'s version.\n' \
			"$(cat "$d/unmerged/2/sub/deep.txt" 2>/dev/null || printf 'nothing')" >&2
		return 1
	}
	[ -e "$d/unmerged/3/sub/deep.txt" ] && {
		printf '            stage 3 of a delete/update conflict was mirrored -- this shape has no\n' >&2
		printf '            theirs side, so a file there is a copy of something the index never held.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'a delete/update conflict is mirrored whole' 'stages 1/2, .ABSENT note, no phantom stage 3' mm_delete_update

# The control #328 asks for by name: "the control that rewrites the arm back to plain `stash` and shows
# the leg reddening with `TREE-QUARANTINE-REFUSED`. A leg that only asserts refusal proves the guard exists
# and proves the queue still halts." Put the other way round, what this section has asserted so far is that
# the new arm works; only this leg says the new arm is what makes it work. H-0079 is the precedent -- a
# guard retired there left the suite reporting `344 passed, 0 failed` over a hole, because nothing in the
# file could reach the arm the guard protected.
#
# The rewrite is a text substitution on a COPY of `common.sh`, run in a fresh `bash -c`: making the `merge)`
# case label unmatchable drops an op=merge tree onto the stash path, which is exactly the shipped behaviour
# before this change. The shipped definitions the other legs use are never touched, and the copy is sourced
# by a child that exits.
mm_control_plain_stash() {
	local src=$HERE/common.sh copy="$mm/common-no-merge-arm.sh" t rc=0 out
	sed 's/^\tmerge)$/\tthe-merge-arm-rewritten-away-for-this-control)$/' "$src" >"$copy" || {
		printf '            the rewritten copy could not be written, so this control tested nothing.\n' >&2
		return 1
	}
	# The control's own premise, verified rather than assumed: the shipped file carries the label once, the
	# copy carries it not at all. A `sed` that quietly matches nothing leaves the real arm in the copy and
	# the leg goes green having changed nothing -- the same false green as a fixture that never conflicts.
	local n_src n_copy
	n_src=$(awk 'BEGIN{n=0} $0=="\tmerge)"{n++} END{print n}' "$src")
	n_copy=$(awk 'BEGIN{n=0} $0=="\tmerge)"{n++} END{print n}' "$copy")
	{ [ "$n_src" = 1 ] && [ "$n_copy" = 0 ]; } || {
		printf '            the rewrite did not land: %s has %s `merge)` label(s), the copy has %s.\n' \
			"$src" "$n_src" "$n_copy" >&2
		printf '            If the label moved in the shipped file, this control rewrites nothing and\n' >&2
		printf '            the arm it retires is a name that no longer exists.\n' >&2
		return 1
	}
	# The copy has to define the function, or rc 127 from `bash -c` would read as a refusal.
	[ "$(bash -c '. "$1"; type -t factory_tree_quarantine' _ "$copy")" = function ] || {
		printf '            the rewritten copy does not define factory_tree_quarantine, so whatever rc\n' >&2
		printf '            the next command reports comes from sourcing, not from the arm.\n' >&2
		return 1
	}
	t=$(mm_plant_full ctl)
	out=$(FACTORY_AT_RISK=$mm/risk-rewritten bash -c '. "$1" >/dev/null; factory_tree_quarantine "unclaimed:913" "$2"' \
		_ "$copy" "$t" 2>"$mm/ctl.err") || rc=$?
	[ "$rc" = 2 ] || {
		printf '            with the arm rewritten away the quarantine exited %s, not 2. stdout %s\n' \
			"$rc" "${out:-nothing}" >&2
		printf '            stderr %s\n' "$(tr '\n' ' ' <"$mm/ctl.err" | cut -c1-160)" >&2
		printf '            rc 2 is what makes the caller write `TREE-QUARANTINE-REFUSED`, and that halt\n' >&2
		printf '            is the outage: 54 activations, 10 h 13 min 32 s, 37 units queued.\n' >&2
		return 1
	}
	# The refusal must be the STASH's, in the shipped words. Any other sentence means the tree was routed
	# somewhere else and this control is pinning a different arm than the one it claims to retire.
	case "$(cat "$mm/ctl.err")" in
	*'quarantine refused: git stash failed'*) : ;;
	*) printf '            the rewritten arm did not fail the way #328 recorded: %s\n' \
		"$(tr '\n' ' ' <"$mm/ctl.err" | cut -c1-180)" >&2
		printf '            It should read `quarantine refused: git stash failed :: …`, the sentence in\n' >&2
		printf '            the journal line at 04:22:36Z on 12 Nov.\n' >&2
		return 1 ;;
	esac
	git -C "$t" rev-parse -q --verify MERGE_HEAD >/dev/null || {
		printf '            the rewrite cleared MERGE_HEAD while refusing, so the tree was left in a\n' >&2
		printf '            state neither the operator nor the next pass asked for.\n' >&2
		return 1
	}
	[ -d "$mm/risk-rewritten" ] && [ -n "$(find "$mm/risk-rewritten" -maxdepth 1 -name '*-merge-quarantine-*' 2>/dev/null)" ] && {
		printf '            the rewritten arm wrote a merge mirror, which it has no code path to do --\n' >&2
		printf '            the substitution did not isolate the arm it claims to.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'retire the arm and it halts again' 'rc 2, the stash'"'"'s own sentence, still mid-merge' mm_control_plain_stash

# --------------------------------- a path is a path, a mirror says who it is, and the recipe RUNS (#328)
#
# Three things the first cut of `factory_tree_mirror_merge` got wrong on its own terms. Each was measured
# on a planted tree before it was repaired here, and each is pinned below rather than asserted in a
# comment -- H-0183 shipped this function with recipe 1 run by a leg and recipe 2 never run, which is how
# "the restore recipe was executed, not asserted" managed to be true and incomplete in the same sentence.
#
#   PATHS. `git ls-files -u` QUOTES a path it considers unusual, and the quotes are part of the bytes it
#       prints: a file named `we"ird.txt` answers `100644 df967b96… 1^I"we\"ird.txt"$` (measured, git
#       2.53.0). Taken literally -- which is what the first cut did -- that string becomes the mirror's
#       OWN filename: the stage bytes land at `unmerged/1/"we\"ird.txt"`, and the worktree read `[ -f
#       "$tree/\"we\\\"ird.txt\"" ]` finds nothing and writes `worktree/"we\"ird.txt".ABSENT`. So the
#       mirror asserted that a file was GONE from the tree while it stood there holding the typed-in
#       resolution -- the one copy of the work this whole arm exists to keep. `core.quotePath=false` does
#       not help (measured: the `"` is still escaped; quotePath governs non-ASCII only); `-z` does. The
#       same quoting is inside the printed recipe, where `$(cut -f2 … | tr "\n" " ")` also splits
#       `my report.txt` into two arguments.
#   IDENTITY. The directory was named `<tree>-merge-quarantine-<seconds>`: no unit, and a clock that
#       ticks once a second. Two runs asking for the same name is not a corner -- and `mv -f A B` with B
#       an existing directory does not replace B, it puts A INSIDE B (measured: `B/A/inside.txt`), so
#       `[ -f "$dir/MANIFEST" ]` was satisfied by the OLDER mirror's MANIFEST and the journal line named
#       a directory that is not the copy it just took.
#   THE RECIPE. Only recipe 1 was ever executed. Recipe 2 is the one that returns the CONFLICT, which is
#       what #328 asked for by name, and measured on a planted tree it came back wrong: the
#       `git add`ed-and-never-committed path returned as `?? ` (untracked) instead of `A `, so the restore
#       lost the `git add` from the exact state the outage was reported in (`staged-but-uncommitted: … 16
#       in all`), and the path a person had deleted was written back over their absence.

mm_repo_wq() { # mm_repo_wq <dir> -> a repo that conflicts on a `"` path, a spaced path, a clean path,
	           # and a delete/update -- every shape the mirror has to carry by name
	local r=$1
	mkdir -p "$r/sub"
	git init -q "$r"
	git -C "$r" config user.email selftest@example.invalid
	git -C "$r" config user.name selftest
	git -C "$r" config commit.gpgsign false
	printf 'base\n' >"$r/keepme.txt"
	printf 'base\n' >"$r/we\"ird.txt"
	printf 'base\n' >"$r/my report.txt"
	printf 'doomed\n' >"$r/doomed.txt"
	printf 'deep\n' >"$r/sub/deep.txt"
	printf 'other\n' >"$r/other.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm base
	git -C "$r" branch -m main 2>/dev/null || git -C "$r" branch -m
	git -C "$r" checkout -qb side
	printf 'SIDE\n' >"$r/keepme.txt"
	printf 'SIDE\n' >"$r/we\"ird.txt"
	printf 'SIDE\n' >"$r/my report.txt"
	printf 'side deep\n' >"$r/sub/deep.txt"
	git -C "$r" rm -q doomed.txt
	git -C "$r" add -A
	git -C "$r" commit -qm side-writes-and-deletes
	git -C "$r" checkout -q main
	printf 'MAIN\n' >"$r/keepme.txt"
	printf 'MAIN\n' >"$r/we\"ird.txt"
	printf 'MAIN\n' >"$r/my report.txt"
	printf 'main deep\n' >"$r/sub/deep.txt"
	printf 'main v2\n' >"$r/doomed.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm main-writes-all
}

mm_repo_wq_dir=$mm/repo-wq
mm_repo_wq "$mm_repo_wq_dir"

mm_plant_wq() { # mm_plant_wq <name> -> mid-merge, hand bytes on the quoted and the spaced path, a new
	            # path `git add`ed and never committed, an edit on a path the merge did not touch, one
	            # untracked file, and one conflicted path deleted from the worktree
	local t
	git -C "$mm_repo_wq_dir" worktree add -q --detach "$mm/$1" main 2>/dev/null
	t=$mm/$1
	git -C "$t" merge --no-commit --no-ff side >/dev/null 2>&1 || true
	printf 'hand quoted\n' >"$t/we\"ird.txt"
	printf 'hand spaced\n' >"$t/my report.txt"
	printf 'scratch\n' >"$t/notes.md"
	printf 'edited while conflicted\n' >>"$t/other.txt"
	printf 'added, never committed\n' >"$t/staged.txt"
	git -C "$t" add -- staged.txt
	rm -f "$t/doomed.txt"
	printf '%s' "$t"
}

mm_wq_wt() { # mm_wq_wt <name> -> a clean detached worktree of the weird-path repo, for a restore target
	git -C "$mm_repo_wq_dir" worktree add -q --detach "$mm/$1" main 2>/dev/null
	printf '%s' "$mm/$1"
}

mm_wq_rescue() { # mm_wq_rescue <tree-name> <unit> -> quarantines a fresh weird tree, prints the mirror
	local t out rc=0
	t=$(mm_plant_wq "$1")
	out=$(factory_tree_quarantine "$2" "$t" 2>"$mm/$1.err") || rc=$?
	if [ "$rc" != 0 ]; then
		printf '            quarantining the %s tree as %s exited %s: %s\n' "$1" "$2" "$rc" \
				"$(tr '\n' ' ' <"$mm/$1.err" | cut -c1-200)" >&2
		return 1
	fi
	printf '%s' "$out" >"$mm/$1.line"
	printf '%s' "${out##*mirror=}"
}

# Paths as they are, on both sides of the copy: the stage bytes under the REAL name, the typed-in
# resolution as a copy rather than an absence note, and a stage table with no quoting in it.
mm_wq_paths_are_paths() {
	local d
	d=$(mm_wq_rescue wqA 'unclaimed:914') || return 1
	# Both sides, under the name they came from: stage 2 is OURS (main wrote MAIN), stage 3 is THEIRS
	# (side wrote SIDE). A quoted table would have put both under `"we\"ird.txt"` and neither read here
	# would find a file, which is the failure this leg is for -- so it names the stage it lost.
	[ "$(cat "$d/unmerged/2/we\"ird.txt" 2>/dev/null)" = MAIN ] || {
		printf '            unmerged/2/ holds %s, and stage 2 of the quoted path is not MAIN (%s): the\n' \
			"$(find "$d/unmerged/2" -maxdepth 1 -mindepth 1 -printf '%f\n' 2>/dev/null | tr '\n' ' ')" \
			"$(cat "$d/unmerged/2/we\"ird.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            stage table is being taken with git'"'"'s quotes in it, so the bytes land under\n' >&2
		printf '            a filename that is not the path they came from.\n' >&2
		return 1
	}
	[ "$(cat "$d/unmerged/3/we\"ird.txt" 2>/dev/null)" = SIDE ] || {
		printf '            stage 3 of the quoted path is not SIDE (%s), so the copy is not the side it\n' \
			"$(cat "$d/unmerged/3/we\"ird.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            claims to be: a quoted name collides one path'"'"'s stages with another'"'"'s.\n' >&2
		return 1
	}
	[ "$(cat "$d/worktree/we\"ird.txt" 2>/dev/null)" = 'hand quoted' ] || {
		printf '            worktree/ holds no copy of the quoted path'"'"'s typed-in bytes -- that file\n' >&2
		printf '            stood in the tree holding "hand quoted", and the mirror is what keeps them.\n' >&2
		return 1
	}
	# The false sentence, and the reason this is a defect and not a cosmetic one: the quoted path WAS
	# there. Only `doomed.txt` -- deleted, and a delete/update conflict -- may be recorded as absent.
	[ -e "$d/worktree/we\"ird.txt.ABSENT" ] && {
		printf '            the mirror wrote an .ABSENT note for the quoted path: it asserts to a later\n' >&2
		printf '            reader that a file that was in the tree was gone from it.\n' >&2
		return 1
	}
	[ -e "$d/worktree/doomed.txt.ABSENT" ] || {
		printf '            the deleted conflicted path has no .ABSENT note, so the fixture changed and\n' >&2
		printf '            the leg above could not have told a false absence from no absence at all.\n' >&2
		return 1
	}
	# NUL-delimited, once per path, and the spaced path arrives whole.
	[ "$(tr '\0' '\n' <"$d/unmerged.paths" | grep -c .)" = 5 ] || {
		printf '            unmerged.paths holds %s entries, not the 5 conflicted paths:\n' \
			"$(tr '\0' '\n' <"$d/unmerged.paths" | grep -c .)" >&2
		tr '\0' '\n' <"$d/unmerged.paths" | sed 's/^/              /' >&2
		return 1
	}
	[ "$(tr '\0' '\n' <"$d/unmerged.paths" | grep -c '^my report\.txt$')" = 1 ] || {
		printf '            `my report.txt` is not one entry of unmerged.paths -- a space is not a\n' >&2
		printf '            separator here, and a list that loses it loses the path.\n' >&2
		return 1
	}
	# The saved stage table is the NUL form: the raw path bytes are in it -- `we"ird.txt` carrying its own
	# quote, three times, once per stage -- and no backslash anywhere. A backslash IS git's quoting: the
	# newline form prints `"we\"ird.txt"`, and a reader of this file would have to un-escape it and
	# cannot, because `core.quotePath=false` does not stop the quote being escaped (measured).
	[ "$(tr '\0' '\n' <"$d/ls-files-u" | grep -cF -- 'we"ird.txt')" = 3 ] || {
		printf '            the saved stage table holds %s records naming we"ird.txt, not its three\n' \
			"$(tr '\0' '\n' <"$d/ls-files-u" | grep -cF -- 'we"ird.txt')" >&2
		printf '            stages, so one of them is not where the copy below reads it:\n' >&2
		tr '\0' '\n' <"$d/ls-files-u" | grep -F 'ird.txt' | sed 's/^/              /' >&2
		return 1
	}
	grep -aqF -- $'\\' "$d/ls-files-u" && {
		printf '            the saved stage table carries a backslash, so it is the newline form with\n' >&2
		printf '            git'"'"'s quoting in it; every path in this fixture is bare:\n' >&2
		tr '\0' '\n' <"$d/ls-files-u" | sed 's/^/              /' >&2
		return 1
	}
	# The retired read, pinned by name: `cut -f2` on a newline table plus `tr` into one argument list is
	# the shape that split a spaced path in two, and a MANIFEST that goes back to it would pass every
	# leg above and still hand a person a recipe that cannot restore this tree.
	grep -qE 'cut -f2|tr .\\n. ' "$d/MANIFEST" && {
		printf '            the MANIFEST is back to `cut -f2 … | tr`: that read splits a path containing\n' >&2
		printf '            a space into two arguments, and quotes a path containing a double quote.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'a quoted path stays one path' 'stage bytes, worktree copy, no false .ABSENT' mm_wq_paths_are_paths

# The mirror says who it is, in its name and inside itself. Without the second half, `[ -f
# "$dir/MANIFEST" ]` proves only that SOME mirror is at that path.
mm_wq_mirror_names_itself() {
	local d line
	d=$(mm_wq_rescue wqB 'unclaimed:915') || return 1
	line=$(cat "$mm/wqB.line")
	# The journal line's `mirror=` path and the MANIFEST's own sentence about itself are the same string.
	grep -qxF -- "mirror:    $d" "$d/MANIFEST" || {
		printf '            %s/MANIFEST does not say `mirror:    %s` -- it holds:\n' "$d" "$d" >&2
		grep -n '^mirror:' "$d/MANIFEST" | sed 's/^/              /' >&2
		printf '            A mirror that does not name its own directory cannot be told apart from an\n' >&2
		printf '            older one standing under the same name, which is what the read-back reads.\n' >&2
		return 1
	}
	case "$line" in
	*"$d") : ;;
	*) printf '            the journal line does not end with the directory the MANIFEST names (%s).\n' "$line" >&2
		return 1 ;;
	esac
	# And the name says which unit it was rescued from, because the clock is only a second and the
	# at-risk box holds every unit'"'"'s trees side by side.
	case $(basename -- "$d") in
	*-unclaimed-915) : ;;
	*) printf '            %s does not name the unit it came from, so two runs in one second ask for the\n' "$(basename -- "$d")" >&2
		printf '            same name and the journal cannot say whose copy the box is holding.\n' >&2
		return 1 ;;
	esac
	return 0
}
mm_leg 'the mirror names itself' 'MANIFEST mirror:, journal mirror=, unit in the name' mm_wq_mirror_names_itself

# Recipe 2, run verbatim. This is the recipe #328 asked for -- "the rescue mirrors and continues", and the
# conflict back is what a person finishes -- and until here nothing in this file had ever executed it.
mm_wq_recipe_two_runs() {
	local d t script
	d=$(mm_wq_rescue wqC 'unclaimed:916') || return 1
	t=$(mm_wq_wt wqCback)
	sed -n '/^Want the conflict back/,/^$/p' "$d/MANIFEST" | grep -E '^ ' | sed 's/^  //' >"$mm/r2.sh" || {
		printf '            the MANIFEST has no "Want the conflict back" block.\n' >&2
		return 1
	}
	[ "$(grep -c . "$mm/r2.sh")" -ge 5 ] || {
		printf '            the extracted recipe 2 is:\n' >&2
		sed 's/^/              /' "$mm/r2.sh" >&2
		return 1
	}
	if ! (cd "$t" && bash "$mm/r2.sh" >"$mm/r2.out" 2>&1); then
		printf '            recipe 2 exits non-zero; the MANIFEST tells a person to run it:\n' >&2
		sed 's/^/              /' "$mm/r2.sh" >&2
		sed 's/^/              /' "$mm/r2.out" >&2
		return 1
	fi
	# The state, against what was planted. A file and a sort, not a spelled-out string: `git status
	# --porcelain` QUOTES both of the awkward paths -- `UU "my report.txt"`, and `UU "we\"ird.txt"` with
	# git's own backslash -- and the byte order of the eight lines is the locale's, so a literal in a
	# test would be a second thing to get wrong. The want file holds the same names the plant wrote.
	printf '%s\n' 'UD doomed.txt' 'UU keepme.txt' 'UU "my report.txt"' ' M other.txt' \
		'A  staged.txt' 'UU sub/deep.txt' 'UU "we\"ird.txt"' '?? notes.md' >"$mm/r2.want" || return 1
	LC_ALL=C sort <"$mm/r2.want" >"$mm/r2.want.sorted"
	git -C "$t" status --porcelain >"$mm/r2.got" || return 1
	LC_ALL=C sort <"$mm/r2.got" >"$mm/r2.got.sorted"
	if ! cmp -s "$mm/r2.want.sorted" "$mm/r2.got.sorted"; then
		printf '            after recipe 2 the tree reads:\n' >&2
		LC_ALL=C sort <"$mm/r2.got" | sed 's/^/              /' >&2
		printf '            The planted state is:\n' >&2
		sed 's/^/              /' "$mm/r2.want.sorted" >&2
		printf '            five conflicted paths, the staged path STAGED, the clean path modified, the\n' >&2
		printf '            scratch file untracked.\n' >&2
		return 1
	fi
	# The `git add` specifically: `?? ` is the loss #328 was reported in, and a status string that has
	# the path in it either way is why this compares the two columns and not just the name.
	[ "$(git -C "$t" status --porcelain -- staged.txt)" = "A  staged.txt" ] || {
		printf '            staged.txt comes back [%s], not [A  staged.txt]: recipe 2 restored its bytes\n' \
			"$(git -C "$t" status --porcelain -- staged.txt)" >&2
		printf '            and lost the fact that it had been added.\n' >&2
		return 1
	}
	[ "$(cat "$t/staged.txt" 2>/dev/null)" = 'added, never committed' ] || {
		printf '            the staged path has no bytes in the worktree after recipe 2 (%s): the index\n' \
			"$(cat "$t/staged.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            half alone leaves it `AD`, which is not the state that was planted.\n' >&2
		return 1
	}
	[ -e "$t/doomed.txt" ] && {
		printf '            recipe 2 wrote back the path the person had DELETED: the re-merge puts a\n' >&2
		printf '            version there and absent.list is the only record that the absence was theirs.\n' >&2
		return 1
	}
	[ "$(cat "$t/we\"ird.txt")" = 'hand quoted' ] || {
		printf '            the quoted path did not come back as the bytes it held (%s) -- the recipe is\n' \
			"$(cat "$t/we\"ird.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            reading a name out of a quoted table again.\n' >&2
		return 1
	}
	[ "$(cat "$t/my report.txt")" = 'hand spaced' ] || {
		printf '            the spaced path did not come back (%s): an unquoted substitution split it in\n' \
			"$(cat "$t/my report.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            two arguments, which is what the NUL reads replace.\n' >&2
		return 1
	}
	[ "$(tail -n 1 "$t/other.txt")" = 'edited while conflicted' ] || {
		printf '            the edit to a path the merge did not touch did not come back with the\n' >&2
		printf '            conflict, so the excludes list is excluding more than the conflicted paths.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'recipe 2 runs and returns it' 'verbatim, conflict + staged half + the absence kept' mm_wq_recipe_two_runs

# Recipe 1, on the same shapes. Its leg above uses the plain fixture; the two reads that go wrong on a
# weird name are the patch (which git quotes for itself, and applies) and the untracked copy.
mm_wq_recipe_one_runs() {
	local d t
	d=$(mm_wq_rescue wqD 'unclaimed:917') || return 1
	t=$(mm_wq_wt wqDback)
	sed -n '/^Want the bytes back/,/^$/p' "$d/MANIFEST" | grep -E '^ ' | sed 's/^  //' >"$mm/r1w.sh"
	(cd "$t" && bash "$mm/r1w.sh" >"$mm/r1w.out" 2>&1) || {
		printf '            recipe 1 exits non-zero on a tree whose paths hold a space and a quote:\n' >&2
		sed 's/^/              /' "$mm/r1w.sh" >&2
		sed 's/^/              /' "$mm/r1w.out" >&2
		return 1
	}
	[ "$(cat "$t/we\"ird.txt" 2>/dev/null)" = 'hand quoted' ] || {
		printf '            recipe 1 did not restore the quoted path.\n' >&2
		return 1
	}
	[ "$(cat "$t/my report.txt" 2>/dev/null)" = 'hand spaced' ] || {
		printf '            recipe 1 did not restore the spaced path.\n' >&2
		return 1
	}
	[ -e "$t/doomed.txt" ] && {
		printf '            recipe 1 restored a file the person had deleted.\n' >&2
		return 1
	}
	# The guard the leg exists for: a tree with no untracked file must still finish at rc 0, because the
	# LAST line of the recipe being non-zero is what a person reads as "the restore failed".
	[ "$(cat "$t/notes.md" 2>/dev/null)" = scratch ] || {
		printf '            recipe 1 did not restore the untracked file.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'recipe 1 runs on those paths' 'quoted, spaced, deleted, untracked' mm_wq_recipe_one_runs

# The two shapes the review of #398 measured the recipes dying on, pinned as fixtures. Every fixture
# above stages `staged.txt` beside the conflict -- which is why the recipe legs read green while the
# rescue errored on the tree #328 was reported in: the stage gives diff-cached.patch a real hunk and
# it makes unmerged.paths exist. Two measurements at 3355763, before the guard fix (git 2.53.0): the
# pure-conflict mirror's diff-cached.patch is the 22-byte notice `* Unmerged path k.txt` and the
# printed `-s` guard let `git apply --cached` through to `error: No valid patches in input (allow
# with "--allow-empty")`, rc 128; the zero-conflict mirror (resolution `git add`ed, `ls-files -u`
# empty, `MERGE_HEAD` standing) has NO unmerged.paths at all, and recipe 2 died twice at
# `done <"$M/unmerged.paths"` with `No such file or directory`.
mm_repo_min() { # mm_repo_min <dir> -> a repo whose merge conflicts on ONE path and stages nothing else
	local r=$1
	mkdir -p "$r"
	git init -q "$r"
	git -C "$r" config user.email selftest@example.invalid
	git -C "$r" config user.name selftest
	git -C "$r" config commit.gpgsign false
	printf 'base\n' >"$r/k.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm base
	git -C "$r" branch -m main 2>/dev/null || git -C "$r" branch -m
	git -C "$r" checkout -qb side
	printf 'SIDE\n' >"$r/k.txt"
	git -C "$r" commit -qam side
	git -C "$r" checkout -q main
	printf 'MAIN\n' >"$r/k.txt"
	git -C "$r" commit -qam main
}
mm_repo_min_dir=$mm/repo-min
mm_repo_min "$mm_repo_min_dir"

mm_plant_min() { # mm_plant_min <name> -> mid-merge worktree of the one-path repo, NOTHING staged
	local t
	git -C "$mm_repo_min_dir" worktree add -q --detach "$mm/$1" main 2>/dev/null
	t=$mm/$1
	git -C "$t" merge --no-commit --no-ff side >/dev/null 2>&1 || true
	printf '%s' "$t"
}

mm_plant_resolved() { # mm_plant_resolved <name> -> the zero-conflict mid-merge: MERGE_HEAD standing,
	                 # the resolution `git add`ed, `git ls-files -u` empty
	local t
	t=$(mm_plant_min "$1")
	printf 'resolved, staged, not committed\n' >"$t/k.txt"
	git -C "$t" add -- k.txt
	printf '%s' "$t"
}

mm_min_back() { # mm_min_back <name> -> a clean detached worktree at main, for a restore target
	git -C "$mm_repo_min_dir" worktree add -q --detach "$mm/$1" main 2>/dev/null
	printf '%s' "$mm/$1"
}

mm_min_rescue() { # mm_min_rescue <min|resolved> <tree-name> <unit> -> quarantine a fresh one-path
	              # tree, print the mirror directory
	local t out rc=0
	case $1 in
	min) t=$(mm_plant_min "$2") ;;
	resolved) t=$(mm_plant_resolved "$2") ;;
	*)
		printf '            mm_min_rescue was asked to plant "%s".\n' "$1" >&2
		return 1
		;;
	esac
	out=$(factory_tree_quarantine "$3" "$t" 2>"$mm/$2.err") || rc=$?
	if [ "$rc" != 0 ]; then
		printf '            quarantining the %s tree as %s exited %s: %s\n' "$2" "$3" "$rc" \
			"$(tr '\n' ' ' <"$mm/$2.err" | cut -c1-200)" >&2
		return 1
	fi
	printf '%s' "$out" >"$mm/$2.line"
	printf '%s' "${out##*mirror=}"
}

mm_recipe() { # mm_recipe <1|2> <MANIFEST> <out> -> the block the MANIFEST tells a person to run,
	          # extracted the way the legs above extract it
	case $1 in
	1) sed -n '/^Want the bytes back/,/^$/p' "$2" | grep -E '^ ' | sed 's/^  //' >"$3" ;;
	2) sed -n '/^Want the conflict back/,/^$/p' "$2" | grep -E '^ ' | sed 's/^  //' >"$3" ;;
	*)
		printf '            mm_recipe was asked for block %s.\n' "$1" >&2
		return 1
		;;
	esac
}

mm_recipe1_conflict_only() {
	local d t
	d=$(mm_min_rescue min minA 'unclaimed:920') || return 1
	t=$(mm_min_back minAback)
	mm_recipe 1 "$d/MANIFEST" "$mm/r1min.sh" || {
		printf '            the conflict-only MANIFEST has no "Want the bytes back" block.\n' >&2
		return 1
	}
	[ "$(grep -c . "$mm/r1min.sh")" -ge 3 ] || {
		printf '            the extracted recipe is:\n' >&2
		sed 's/^/              /' "$mm/r1min.sh" >&2
		return 1
	}
	# The review's measurement was an error line INSIDE an rc-0 script; rc alone would pass that, so
	# the output has to be clean too -- an operator reads `error:` as a failed rescue at 3 a.m.
	if ! (cd "$t" && bash "$mm/r1min.sh" >"$mm/r1min.out" 2>&1); then
		printf '            recipe 1 exits non-zero on the mirror of a tree with nothing staged\n' >&2
		printf '            but the conflict:\n' >&2
		sed 's/^/              /' "$mm/r1min.out" >&2
		return 1
	fi
	grep -q 'No valid patches' "$mm/r1min.out" && {
		printf '            the notice-only diff-cached.patch was handed to `git apply --cached`\n' >&2
		printf '            again; the printed output was:\n' >&2
		sed 's/^/              /' "$mm/r1min.out" >&2
		return 1
	}
	grep -q '<<<<<<<' "$t/k.txt" || {
		printf '            k.txt came back without the marker bytes it held (%s): diff-HEAD.patch\n' \
			"$(tr '\n' '|' <"$t/k.txt" 2>/dev/null || printf 'nothing')" >&2
		printf '            carries a conflicted path as a hunk of the worktree state.\n' >&2
		return 1
	}
	[ -z "$(git -C "$t" diff --cached --name-only)" ] || {
		printf '            the guard staged something (%s) from a file whose whole content is\n' \
			"$(git -C "$t" diff --cached --name-only | tr '\n' ' ')" >&2
		printf '            `* Unmerged path` notices: there is no staged work in a notice.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'recipe 1 runs conflict-only' 'rc 0, no error line, markers back, index kept' mm_recipe1_conflict_only

mm_recipe2_conflict_only() {
	local d t
	d=$(mm_min_rescue min minB 'unclaimed:921') || return 1
	t=$(mm_min_back minBback)
	mm_recipe 2 "$d/MANIFEST" "$mm/r2min.sh" || {
		printf '            the conflict-only MANIFEST has no "Want the conflict back" block.\n' >&2
		return 1
	}
	[ "$(grep -c . "$mm/r2min.sh")" -ge 5 ] || {
		printf '            the extracted recipe 2 is:\n' >&2
		sed 's/^/              /' "$mm/r2min.sh" >&2
		return 1
	}
	if ! (cd "$t" && bash "$mm/r2min.sh" >"$mm/r2min.out" 2>&1); then
		printf '            recipe 2 exits non-zero on the conflict-only mirror:\n' >&2
		sed 's/^/              /' "$mm/r2min.out" >&2
		return 1
	fi
	grep -q 'No valid patches' "$mm/r2min.out" && {
		printf '            recipe 2 hit the notice-only diff-cached.patch too.\n' >&2
		return 1
	}
	git -C "$t" rev-parse -q --verify MERGE_HEAD >/dev/null || {
		printf '            recipe 2 says it gives the conflict back and there is no MERGE_HEAD.\n' >&2
		return 1
	}
	[ "$(git -C "$t" status --porcelain -- k.txt)" = "UU k.txt" ] || {
		printf '            k.txt reads [%s] after the conflict-back recipe, not [UU k.txt].\n' \
			"$(git -C "$t" status --porcelain -- k.txt)" >&2
		return 1
	}
	return 0
}
mm_leg 'recipe 2 runs conflict-only' 'rc 0, error-free, MERGE_HEAD and UU restored' mm_recipe2_conflict_only

mm_recipe1_resolved_mirror() {
	local d t
	d=$(mm_min_rescue resolved minC 'unclaimed:922') || return 1
	# The list files first: the mirror now PROMISES both, and recipe 2's death on a missing one was
	# half of what the review filed. Empty is the point -- this tree held no conflict at capture.
	[ -e "$d/unmerged.paths" ] || {
		printf '            the zero-conflict mirror wrote no unmerged.paths, so a person running\n' >&2
		printf '            the printed reads dies at `No such file or directory` again.\n' >&2
		return 1
	}
	[ -e "$d/absent.list" ] || {
		printf '            the zero-conflict mirror wrote no absent.list.\n' >&2
		return 1
	}
	[ "$(wc -c <"$d/unmerged.paths")" -eq 0 ] || {
		printf '            unmerged.paths holds %s bytes on a tree that had no conflict -- the\n' \
			"$(wc -c <"$d/unmerged.paths")" >&2
		printf '            empty file would be read as conflicts that were never there.\n' >&2
		return 1
	}
	# And the MANIFEST must not print a block that would REOPEN the closed conflict.
	mm_recipe 2 "$d/MANIFEST" "$mm/r2res.sh" || true
	if [ -s "$mm/r2res.sh" ]; then
		printf '            the zero-conflict MANIFEST still prints a "Want the conflict back"\n' >&2
		printf '            block; re-merging here invents a conflict the person had resolved:\n' >&2
		sed 's/^/              /' "$mm/r2res.sh" >&2
		return 1
	fi
	t=$(mm_min_back minCback)
	mm_recipe 1 "$d/MANIFEST" "$mm/r1res.sh" || {
		printf '            the resolved mirror has no "Want the bytes back" block at all.\n' >&2
		return 1
	}
	(cd "$t" && bash "$mm/r1res.sh" >"$mm/r1res.out" 2>&1) || {
		printf '            recipe 1 exits non-zero on the resolved mirror:\n' >&2
		sed 's/^/              /' "$mm/r1res.out" >&2
		return 1
	}
	[ "$(cat "$t/k.txt" 2>/dev/null)" = 'resolved, staged, not committed' ] || {
		printf '            k.txt holds [%s], not the staged resolution.\n' \
			"$(cat "$t/k.txt" 2>/dev/null || printf 'nothing')" >&2
		return 1
	}
	[ "$(git -C "$t" status --porcelain -- k.txt)" = "M  k.txt" ] || {
		printf '            k.txt reads [%s], not [M  k.txt]: the resolution came back unstaged,\n' \
			"$(git -C "$t" status --porcelain -- k.txt)" >&2
		printf '            which is the `git add` the tree lost on #328.\n' >&2
		return 1
	}
	git -C "$t" rev-parse -q --verify MERGE_HEAD >/dev/null && {
		printf '            recipe 1 started a merge on its own; the note above the block says it\n' >&2
		printf '            does not, and a surprise MERGE_HEAD reads as a half-done restore.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'recipe 1 runs alone, resolved mirror' 'both lists written, no re-merge block, staged back' mm_recipe1_resolved_mirror

# The control for the grep guard, in the H-0184 shape: the guard is rewritten away in a copy, the
# copy's own premise is counted (two shipped lines, zero in the copy -- there is one per recipe),
# and the copy's MANIFEST then prints the `-s` form that the review measured at rc 128. A `sed` that
# matched nothing would report a green control that retired nothing, so the counts are the leg.
mm_recipe1_guard_control() {
	local src=$HERE/common.sh dst=$mm/common-noguard.sh d t rc
	cp -- "$src" "$dst" || {
		printf '            the shipped common.sh could not be copied.\n' >&2
		return 1
	}
	sed -i 's|if grep -q "\^diff --git" "\$M/diff-cached.patch" 2>/dev/null; then|if [ -s "$M/diff-cached.patch" ]; then|g' "$dst" || return 1
	local n_have n_left
	n_have=$(grep -c 'grep -q "\^diff --git" "\$M/diff-cached.patch"' "$src")
	n_left=$(grep -c 'grep -q "\^diff --git" "\$M/diff-cached.patch"' "$dst")
	[ "$n_have" = 2 ] || {
		printf '            the shipped file holds %s copies of the grep guard, not 2 (one per\n' "$n_have" >&2
		printf '            recipe), so this control retires a line that has moved.\n' >&2
		return 1
	}
	[ "$n_left" = 0 ] || {
		printf '            the rewrite did not land: the copy still holds %s copies of the guard,\n' "$n_left" >&2
		printf '            so this control tested nothing.\n' >&2
		return 1
	}
	[ "$(bash -c '. "$1" >/dev/null 2>&1; type -t factory_tree_mirror_merge' _ "$dst")" = function ] || {
		printf '            the rewritten copy does not define factory_tree_mirror_merge, so whatever\n' >&2
		printf '            rc comes next is from sourcing it, not from the guard.\n' >&2
		return 1
	}
	t=$(mm_plant_min minD)
	d=$(FACTORY_AT_RISK=$FACTORY_AT_RISK bash -c '
		. "$1" >/dev/null
		factory_tree_quarantine "$2" "$3"
	' _ "$dst" 'unclaimed:923' "$t" 2>"$mm/minD.err") || {
		printf '            quarantining through the guard-less copy exited non-zero: %s\n' \
			"$(tr '\n' ' ' <"$mm/minD.err" | cut -c1-200)" >&2
		return 1
	}
	d=${d##*mirror=}
	mm_recipe 1 "$d/MANIFEST" "$mm/r1ctl.sh" || {
		printf '            the guard-less MANIFEST has no recipe 1 block.\n' >&2
		return 1
	}
	grep -q '\[ -s "\$M/diff-cached.patch" \]' "$mm/r1ctl.sh" || {
		printf '            the printed MANIFEST does not carry the -s form, so the rewrite never\n' >&2
		printf '            reached the recipe a person would run.\n' >&2
		return 1
	}
	t=$(mm_min_back minDback)
	(cd "$t" && bash "$mm/r1ctl.sh" >"$mm/r1ctl.out" 2>&1) || true
	grep -q 'No valid patches' "$mm/r1ctl.out" || {
		printf '            with the guard retired, the notice-only diff-cached.patch produced NO\n' >&2
		printf '            error -- the control premise says that refusal is the guard'"'"'s whole\n' >&2
		printf '            job; the output was:\n' >&2
		sed 's/^/              /' "$mm/r1ctl.out" >&2
		return 1
	}
	(
		cd "$t" || exit 1
		git apply --cached "$d/diff-cached.patch" 2>/dev/null
		echo "rc=$?"
	) >"$mm/r1ctl.rc" || true
	grep -q '^rc=128$' "$mm/r1ctl.rc" || {
		printf '            the review measured `git apply --cached` rc 128 on this exact file; the\n' >&2
		printf '            read here says %s: git changed, and the entry'"'"'s guard rationale does.\n' \
			"$(cat "$mm/r1ctl.rc")" >&2
		return 1
	}
	return 0
}
mm_leg 'retire the guard, the notice errors' 'rc 128 on the notice-only file, premise counted' mm_recipe1_guard_control

# A clock this function cannot drift on: the mirror name is `date -u +…%SZ`, so a leg that wants the name
# twice has to be given it. A shell function beats the binary, so the child below decides both names.
# The refusal sentence is on stderr, where `factory_tree_quarantine`'s caller reads it, so a leg that
# wants the WORDS has to be given the stream as well as the code -- `$()` alone captures the path only.
mm_frozen() { # mm_frozen <script> <unit> <tree> <risk> -> factory_tree_mirror_merge, on a frozen clock
	FACTORY_AT_RISK=$4 bash -c '
		date() { printf "19700101T000000Z"; }
		. "$1" >/dev/null
		factory_tree_mirror_merge "$2" "$3"
	' _ "$1" "$2" "$3" 2>"$mm/frozen.err"
}

# One guard, rewritten away in a copy of `common.sh`, and the copy's own premise checked. The two guards
# the collision has are `test` (the directory may not already exist) and `name` (the MANIFEST there has
# to name this directory). A `sed` that quietly matches nothing leaves both guards in and reports a
# control that retired one -- H-0183's own false green, so each line is counted before and after.
mm_guard_line_test='	if [ -e "$dir" ]; then'
mm_guard_line_name='	if ! grep -qxF -- "mirror:    $dir" "$dir/MANIFEST"; then'

mm_guard_count() { # mm_guard_count <file> <whole line>
	awk -v w="$2" 'BEGIN{n=0} $0==w{n++} END{print n}' "$1"
}

mm_guard_copy() { # mm_guard_copy <dst> <test|name|both> -> the rewritten copy, or a refusal that says why
	local dst=$1 which=$2 src=$HERE/common.sh
	case "$which" in test | name | both) : ;; *) printf '            mm_guard_copy was asked to retire "%s".\n' "$which" >&2; return 1 ;; esac
	cp -- "$src" "$dst" || {
		printf '            the shipped common.sh could not be copied.\n' >&2
		return 1
	}
	if [ "$which" != name ]; then
		sed -i '/^\tif \[ -e "$dir" \]; then$/s//\tif [ -n "" ]; then/' "$dst" || return 1
	fi
	if [ "$which" != test ]; then
		sed -i '/^	if ! grep -qxF -- "mirror:    \$dir" "\$dir\/MANIFEST"; then$/s//\tif false; then/' "$dst" || return 1
	fi
	local l keep want n
	for l in test name; do
		case "$which" in
		both) keep=0 ;;
		test) [ "$l" = test ] && keep=0 || keep=1 ;;
		name) [ "$l" = name ] && keep=0 || keep=1 ;;
		esac
		local w=$mm_guard_line_test
		[ "$l" = name ] && w=$mm_guard_line_name
		n=$(mm_guard_count "$dst" "$w")
		[ "$n" = "$keep" ] || {
			printf '            the rewrite did not land: the copy holds %s copy of\n' "$n" >&2
			printf '              %s\n            and %s retire it, so this control tested nothing.\n' \
				"$w" "$which" >&2
			return 1
		}
		[ "$(mm_guard_count "$src" "$w")" = 1 ] || {
			printf '            the shipped file holds %s copy of the guard this control retires, so the\n' \
				"$(mm_guard_count "$src" "$w")" >&2
			printf '            line has moved and this control rewrites a name that is no longer there:\n' >&2
			printf '              %s\n' "$w" >&2
			return 1
		}
	done
	[ "$(bash -c '. "$1" >/dev/null 2>&1; type -t factory_tree_mirror_merge' _ "$dst")" = function ] || {
		printf '            the rewritten copy does not define factory_tree_mirror_merge, so whatever rc\n' >&2
		printf '            the next command reports comes from sourcing it, not from the guard.\n' >&2
		return 1
	}
	return 0
}

mm_decoy() { # mm_decoy <risk> <tree-name> <unit-slug> -> a directory at the name the frozen clock will
	         # ask for, whose MANIFEST says it lives somewhere else: what an older or moved mirror looks like
	local d=$1/$2-merge-quarantine-19700101T000000Z-$3
	mkdir -p "$d" || {
		printf '            the decoy directory could not be planted at %s.\n' "$d" >&2
		return 1
	}
	printf 'unit:      somebody else\nmirror:    /some/other/mirror\n' >"$d/MANIFEST" || return 1
	printf '%s' "$d"
}

# Two runs, one name. With both guards shipped, the second is refused before it writes anything, and it
# says so by naming the collision. The clock is frozen so the two runs provably asked for the same name --
# a leg that slept on a second-resolution clock would be a leg that sometimes tests nothing.
mm_mirror_collision_refused() {
	local t risk first second n
	t=$(mm_plant_wq wqE)
	risk=$mm/risk-collide
	mkdir -p "$risk" || return 1
	first=$(mm_frozen "$HERE/common.sh" 'unclaimed:918' "$t" "$risk") || {
		printf '            the first mirror was refused: %s\n' "$(tr '\n' ' ' <"$mm/frozen.err" | cut -c1-200)" >&2
		return 1
	}
	[ -f "$first/MANIFEST" ] || {
		printf '            the first run named %s and wrote no MANIFEST there.\n' "$first" >&2
		return 1
	}
	second=$(mm_frozen "$HERE/common.sh" 'unclaimed:918' "$t" "$risk") && {
		printf '            the second run SUCCEEDED on the name %s and printed it anyway: %s\n' "$first" "${second:-nothing}" >&2
		printf '            `mv -f` into a directory that exists puts the new copy INSIDE it, so the\n' >&2
		printf '            journal would name a directory whose MANIFEST is the older run'"'"'s.\n' >&2
		return 1
	}
	[ -n "$second" ] && {
		printf '            it refused and still printed a directory on stdout: %s\n' "$second" >&2
		printf '            stdout is the journal line'"'"'s `mirror=`, so that is a path being promised.\n' >&2
		return 1
	}
	case "$(cat "$mm/frozen.err")" in
	*"already exists"*) : ;;
	*) printf '            it refused, but not by naming the collision (%s).\n' \
		"$(tr '\n' ' ' <"$mm/frozen.err" | cut -c1-200)" >&2
		return 1 ;;
	esac
	n=$(find "$risk" -maxdepth 1 -mindepth 1 | wc -l | tr -d '[:space:]')
	[ "$n" = 1 ] || {
		printf '            the refused run still left %s entries in the box:\n' "$n" >&2
		find "$risk" -maxdepth 1 -mindepth 1 | sed 's/^/              /' >&2
		return 1
	}
	grep -qxF -- "mirror:    $first" "$first/MANIFEST" || {
		printf '            the refusal damaged the mirror it was refusing to overwrite.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'a second run cannot reuse the name' 'rc 2, names it, nothing written, first intact' mm_mirror_collision_refused

# Retire the existence test and the collision reaches the second guard: the MANIFEST standing at that path
# does not name it, and the run refuses. This is the half that survives on its own -- and the reason the
# read-back asks whose mirror it opened rather than only whether one is there.
mm_control_self_name_refuses() {
	local copy=$mm/common-no-existence-test.sh t risk decoy out rc=0
	mm_guard_copy "$copy" test || return 1
	t=$(mm_plant_wq wqF)
	risk=$mm/risk-guard-test
	decoy=$(mm_decoy "$risk" wqF unclaimed-919) || return 1
	out=$(mm_frozen "$copy" 'unclaimed:919' "$t" "$risk") || rc=$?
	[ "$rc" = 2 ] || {
		printf '            with only the existence test retired the mirror exited %s, want 2. stdout %s\n' \
			"$rc" "${out:-nothing}" >&2
		printf '            stderr %s\n' "$(tr '\n' ' ' <"$mm/frozen.err" | cut -c1-200)" >&2
		return 1
	}
	case "$(cat "$mm/frozen.err")" in
	*does\ not\ name\ this\ directory*) : ;;
	*) printf '            it refused, but not at the identity read (%s), so the guard this control\n' \
		"$(tr '\n' ' ' <"$mm/frozen.err" | cut -c1-200)" >&2
		printf '            retires is not the one that stopped it.\n' >&2
		return 1 ;;
	esac
	# Refusing is one thing; refusing having destroyed the thing it refused to overwrite is another.
	grep -qxF -- 'mirror:    /some/other/mirror' "$decoy/MANIFEST" || {
		printf '            the refusal rewrote the MANIFEST it had just refused to own.\n' >&2
		return 1
	}
	return 0
}
mm_leg 'retire the test, the name refuses' 'rc 2, and it says which half refused' mm_control_self_name_refuses

# And the pre-repair behaviour, both guards gone: the run reports SUCCESS and names the directory, while
# the MANIFEST there belongs to another run and the copy it just taken is buried one level inside it.
# That is what #328's operator would have read as "rescued".
mm_control_both_gones_accepts_the_decoy() {
	local copy=$mm/common-no-guards.sh t risk decoy out rc=0 nested
	mm_guard_copy "$copy" both || return 1
	t=$(mm_plant_wq wqG)
	risk=$mm/risk-guard-both
	decoy=$(mm_decoy "$risk" wqG unclaimed-920) || return 1
	out=$(mm_frozen "$copy" 'unclaimed:920' "$t" "$risk") || rc=$?
	[ "$rc" = 0 ] || {
		printf '            with BOTH guards retired the mirror exited %s, want 0 -- it should walk\n' "$rc" >&2
		printf '            straight into the directory and call it a rescue:\n' >&2
		printf '            stderr %s\n' "$(tr '\n' ' ' <"$mm/frozen.err" | cut -c1-200)" >&2
		return 1
	}
	[ "$out" = "$decoy" ] || {
		printf '            it printed %s, not the directory it walked into (%s).\n' "${out:-nothing}" "$decoy" >&2
		return 1
	}
	grep -qxF -- 'mirror:    /some/other/mirror' "$decoy/MANIFEST" || {
		printf '            the decoy was replaced rather than written into, so the collision this control\n' >&2
		printf '            reproduces is not the one `mv -f` performs.\n' >&2
		return 1
	}
	# The copy it just took, buried, and still naming the directory it cannot reach.
	nested=$(find "$decoy" -mindepth 2 -name MANIFEST 2>/dev/null | head -n 1)
	[ -n "$nested" ] || {
		printf '            nothing was written under %s, so this control does not show where the\n' "$decoy" >&2
		printf '            rescue it just reported actually went.\n' >&2
		return 1
	}
	grep -qxF -- "mirror:    $decoy" "$nested" || {
		printf '            the buried MANIFEST does not name %s either, so the buried copy is not this\n' "$decoy" >&2
		printf '            run'"'"'s and the fixture is not what it claims:\n' >&2
		grep -n '^mirror:' "$nested" | sed 's/^/              /' >&2
		return 1
	}
	return 0
}
mm_leg 'retire both, it reports a lie' 'rc 0, names the decoy, its own copy buried inside' mm_control_both_gones_accepts_the_decoy

# ------------------------------------- the run directory holds a stream, not a verdict (#351)

# `factory_worktree`'s stderr goes to a per-PID file so a refusal can be read back by name. Until
# #351 that file was `worktree-error.<pid>` and only the FAILURE arm deleted it, so every tick that
# GOT its tree left a zero-byte file whose name asserts a failure. Measured at 00:54Z on 14 Nov:
# four of them in `factory/run/` (`worktree-error.{3101739,3420682,4010611,747393}`, all 0 bytes,
# stamped 22:03, 22:59, 23:31 and 00:22Z -- the last four ticks), while
# `grep -c 'no worktree' factory/log/supervisor.log` answers 0: the failure the name reports has
# never once been journaled on this machine. Two separate reads of that directory, days apart,
# concluded the supervisor cannot build trees at all and the queue is stalled.

# So the stream is `worktree-stderr.<pid>`, both paths delete it, and the sweep keeps matching the
# retired name so files written before this change do not become permanent for lack of anything that
# looks for them. Both halves of the fix are in the supervisor, so the pin runs the supervisor as a
# process over the fixture rather than reading the arm.

# Every count here is over the glob `worktree-*`, not one name. What a reader does at 3 a.m. is count
# that glob and call the number `failed ticks`; a leg that grepped the new name alone would go green
# on a rename that put the alarm right back.

# Markers in the run directory of the scenario built last -- one name per line, sorted.
proc_markers() {
	find "$proc_rundir" -maxdepth 1 -name 'worktree-*' -printf '%f\n' 2>/dev/null | LC_ALL=C sort
}

# One per line, indented, for a failure message. Through sed rather than an unquoted printf
# argument, which is the same split without asking shellcheck to forgive it.
proc_markers_indented() {
	proc_markers | sed 's/^/                /'
}

proc_no_markers() { # <which pass> -- a pass that should have left nothing behind
	local got count
	got=$(proc_markers)
	count=$(printf '%s\n' "$got" | grep -c . || true)
	[ -z "$got" ] || {
		printf '            %s left %s file(s) in the run directory, each named after a verdict\n' "$1" "$count" >&2
		printf '            it did not earn. A reader counts these and calls the count "failed\n' >&2
		printf '            ticks"; the directory holds:\n' >&2
		proc_markers_indented >&2
		return 1
	}
	return 0
}

proc_marker_present() { # <which pass> <name> -- the sweep has to SPARE a file as well as take one
	proc_markers | grep -qxF -- "$2" || {
		printf '            %s: %s is gone. The sweep took a file it was told to spare -- anything\n' "$1" "$2" >&2
		printf '            younger than the bound could belong to a supervisor running right now.\n' >&2
		proc_markers_indented >&2
		return 1
	}
	return 0
}

proc_marker_absent() { # <which pass> <name> <why it had to go>
	if proc_markers | grep -qxF -- "$2"; then
		printf '            %s: %s survived, and %s. The directory holds:\n' "$1" "$2" "$3" >&2
		proc_markers_indented >&2
		return 1
	fi
	return 0
}

proc_took_tree() { # <journal> <rc> -- the success path ran, so a marker count means what it claims
	local line
	[ "$2" = 0 ] || {
		printf '            the pass exited %s rather than 0, so its run directory says nothing about\n' "$2" >&2
		printf '            a tick that got its tree. Its journal:\n' >&2
		sed 's/^/              /' "$1" | cut -c1-150 >&2
		return 1
	}
	line=$(proc_journal_line "$1" 'TICK-START unclaimed:900')
	[ -n "$line" ] || {
		printf '            unit A was never ticked, so no tree was asked for and no stream file was\n' >&2
		printf '            opened: a marker count over an untouched run directory would pass for the\n' >&2
		printf '            wrong reason. The journal:\n' >&2
		sed 's/^/              /' "$1" | cut -c1-150 >&2
		return 1
	}
	case "$line" in
	*' tree='*) return 0 ;;
	*) printf '            TICK-START carries no tree= field, so this pass did not take a tree:\n' >&2
	printf '              %s\n' "$line" >&2
	return 1 ;;
esac
}

# proc_mutate_last <needle> -> the fixture's factory.sh with the LAST line carrying needle replaced
# by $PROC_MUT_LINE (empty deletes it). The neighbour below, proc_mutate_factory, refuses any anchor
# that does not occur exactly once -- the right rule, and unusable here, because both arms of the same
# `if` carry the same `rm -f -- "$werr"` sentence. A helper that took the FIRST match would control the
# failure path while claiming to blind the success path, so this one takes the last and says so.
# PROC_MUT_LINE arrives from the caller as a command prefix and awk reads it out of ENVIRON, because
# awk's -v would eat the backslashes in a replacement line. Every refusal below is the same rule: a
# dead mutant is not a guilty one, so a control that cannot be planted has to be loud.
proc_mutate_last() { # <needle>
	local needle=$1 hits
	hits=$(grep -cF -- "$needle" "$HERE/factory.sh" || true)
	[ "$hits" -ge 1 ] || {
		printf '            nothing in factory/factory.sh carries %s, so this control ran shipped\n' "$needle" >&2
		printf '            code while reporting a mutation.\n' >&2
		return 1
	}
	if ! PROC_MUT_NEEDLE=$needle awk -v n="$hits" '
		{
			if (index($0, ENVIRON["PROC_MUT_NEEDLE"]) && ++seen == n) {
				if (length(ENVIRON["PROC_MUT_LINE"]) > 0) print ENVIRON["PROC_MUT_LINE"]
				next
			}
			print
		}' "$HERE/factory.sh" >"$proc_dir/factory.sh"; then
		printf '            the mutant could not be written at all: the pass would have run shipped code\n' >&2
		printf '            or none. A dead mutant is not a guilty one.\n' >&2
		return 1
	fi
	[ -s "$proc_dir/factory.sh" ] || {
		printf '            the mutant is empty: a dead mutant, not a guilty one.\n' >&2
		return 1
	}
	if [ -n "${PROC_MUT_LINE:-}" ]; then
		grep -qF -- "$PROC_MUT_LINE" "$proc_dir/factory.sh" || {
			printf '            the mutant line is not in the copy, so the control ran shipped code:\n' >&2
			printf '              %s\n' "$PROC_MUT_LINE" >&2
			return 1
		}
	fi
	bash -n "$proc_dir/factory.sh" || {
		printf '            the mutant does not parse: the pass would die before it journalled a row,\n' >&2
		printf '            and the control would read as the effect it claims to test.\n' >&2
		return 1
	}
	cmp -s "$HERE/factory.sh" "$proc_dir/factory.sh" && {
		printf '            the mutant is byte-identical to the shipped file, so this control\n' >&2
		printf '            measured nothing.\n' >&2
		return 1
	}
	return 0
}

# Scenario one: the tick that gets its tree -- the path that used to leave the alarm behind.
proc_new marker-success
proc_plant
proc_run marker-success-1
proc_ms_j=$proc_journal
proc_ms_rc=$proc_rc

proc_leg 'a tick that got a tree' 'TICK-START names the tree, so the success path is what ran' \
	proc_took_tree "$proc_ms_j" "$proc_ms_rc"
proc_leg 'leaves no marker behind' 'a pass that got its tree holds no worktree-* file when it finishes' \
	proc_no_markers 'a pass that got its tree'

# Scenario two: the tick that does not. `factory_worktree` refuses a branch it finds checked out in a
# tree it does not own, with a sentence of its own -- and it can only read that sentence before
# deleting the file, which is what the reason in the journal proves.
proc_new marker-refused
git -C "$proc_repo" worktree add -q -b issue-900 "$proc_work/elsewhere" origin/main || true
proc_run marker-refused-1
proc_mf_j=$proc_journal

proc_mf_refused_by_name() {
	local line
	line=$(proc_journal_line "$proc_mf_j" 'no worktree for issue-900 ::')
	[ -n "$line" ] || {
		printf '            the pass never journaled a refusal for issue-900, so nothing below is a\n' >&2
		printf '            verdict on the path that reads the stream. Its journal:\n' >&2
		sed 's/^/              /' "$proc_mf_j" | cut -c1-150 >&2
		return 1
	}
	case "$line" in
	*'checked out in'*) return 0 ;;
	*) printf '            the refusal did not carry the sentence the stream held, so the file was\n' >&2
	printf '            deleted before it was read, or never read:\n              %s\n' "$line" >&2
	return 1 ;;
esac
}

proc_mf_no_placeholder() {
	if [ -n "$(proc_journal_line "$proc_mf_j" 'common.sh gave no reason')" ]; then
		printf '            the refusal printed the fallback, which is what an empty or unreadable\n' >&2
		printf '            stream produces: the read is the thing this leg is for.\n' >&2
		sed 's/^/              /' "$proc_mf_j" | cut -c1-150 >&2
		return 1
	fi
	return 0
}

proc_leg 'a refusal journals why' 'the reason came out of the stderr file and into the journal line' \
	proc_mf_refused_by_name
proc_leg 'not from the fallback' 'the placeholder is absent, so the stream was read and was not empty' \
	proc_mf_no_placeholder
proc_leg 'and the refusal cleans up' 'the failure arm still deletes the stream, after reading it' \
	proc_no_markers 'a tick that was refused its tree'

# Scenario three: the sweep. It exists for a tick killed between the write and the delete, and it has
# to tell three planted files apart: the retired name past the bound (goes), the new name past the
# bound (goes), and anything inside the bound (stays, because a live supervisor may be writing it).
proc_new marker-sweep
proc_plant
: >"$proc_rundir/worktree-error.400001"
: >"$proc_rundir/worktree-stderr.400002"
: >"$proc_rundir/worktree-error.400003"
touch -d '4 hours ago' -- "$proc_rundir/worktree-error.400001" "$proc_rundir/worktree-stderr.400002"
proc_run marker-sweep-1

proc_leg 'the sweep takes old names' 'a worktree-error. file past the bound goes, though nothing writes that name now' \
	proc_marker_absent 'the sweep pass' 'worktree-error.400001' \
	'a file nothing writes any more must not outlive the sweep that was its only cleaner'
proc_leg 'and it takes the stream' 'a worktree-stderr. file past the bound goes too: the killed tick is what this sweep is for' \
	proc_marker_absent 'the sweep pass' 'worktree-stderr.400002' \
	'a tick killed between the write and the delete leaves exactly this file'
proc_leg 'and spares what is fresh' 'a marker under the bound survives, because a supervisor may be writing it right now' \
	proc_marker_present 'the sweep pass' 'worktree-error.400003'

# ---------------------------------------------------------------------- the two controls
#
# Control one deletes the success-path delete. If the leg above still passes with that line gone it
# was never watching the line. A control that cannot be planted is reported by the leg, not swallowed:
# `|| true` would silence a dead mutant, which is the false pass this file keeps chasing.
proc_new marker-ctl-delete
PROC_MUT_LINE='	: # MUTANT-351 the success-path delete is gone' \
	proc_mutate_last 'rm -f -- "$werr"' || proc_ctl_delete_planted=0
proc_plant
proc_run marker-ctl-delete-1
proc_cd_j=$proc_journal
proc_cd_rc=$proc_rc

proc_ctl_one_marker() {
	local got count
	[ "${proc_ctl_delete_planted:-1}" != 0 ] || {
		printf '            the mutant could not be planted, so this control ran shipped code and its\n' >&2
		printf '            silence proves nothing about the delete it was meant to remove.\n' >&2
		return 1
	}
	got=$(proc_markers)
	count=$(printf '%s\n' "$got" | grep -c . || true)
	[ "$count" = 1 ] || {
		printf '            with the success-path delete removed the pass left %s file(s), not the one\n' "$count" >&2
		printf '            that line accounts for, so the shipped leg above was not counting this\n' >&2
		printf '            file. The directory holds:\n' >&2
		proc_markers_indented >&2
		return 1
	}
	case "$got" in
	worktree-stderr.*) return 0 ;;
	*) printf '            the surviving marker is %s, not worktree-stderr.<pid>, so what the\n' "$got" >&2
	printf '            control left behind is not the file the shipped path writes.\n' >&2
	return 1 ;;
esac
}

proc_leg 'the control still ticks' 'the mutant pass took its tree, so the marker below has an owner' \
	proc_took_tree "$proc_cd_j" "$proc_cd_rc"
proc_leg 'the delete is what cleaned it' 'blinding the success-path rm leaves exactly one worktree-stderr file standing' \
	proc_ctl_one_marker

# Control two takes the retired name out of the sweep's pattern. Same shape: the leg that reads the
# shipped file is only worth anything if removing the term it depends on brings the file back.
proc_new marker-ctl-legacy
PROC_MUT_LINE='	find "$FACTORY_RUN" -maxdepth 1 \( -name "worktree-stderr.*" \) -mmin +180 -delete 2>/dev/null || true # MUTANT-351' \
	proc_mutate_last "-o -name 'worktree-error.*'" || proc_ctl_legacy_planted=0
proc_plant
: >"$proc_rundir/worktree-error.400001"
touch -d '4 hours ago' -- "$proc_rundir/worktree-error.400001"
proc_run marker-ctl-legacy-1

proc_ctl_legacy_blinded() {
	[ "${proc_ctl_legacy_planted:-1}" != 0 ] || {
		printf '            the mutant could not be planted, so this control ran shipped code: the file\n' >&2
		printf '            it reports as spared was spared by the sweep it was meant to blind.\n' >&2
		return 1
	}
	proc_marker_present 'the blinded sweep' 'worktree-error.400001'
}

proc_leg 'the retired name is the sweep' 'blinding the -o term leaves the old worktree-error file standing' \
	proc_ctl_legacy_blinded

# ---------------------------------------------------- queue order ranks the OLDER unit first (#307)
#
# Every leg above reads the shipped fixture, where both units are stamped in the same pass and the
# tie-break by number decides. So `TICK-START` for A before B is true whether the dispatcher's age key
# ranks oldest-first, youngest-first, or not at all -- and it was: the key shipped ascending, which on
# a duration is youngest-first, and the only leg of 521 that ever noticed was `…then starts a tick for
# unit B`, going red at a second boundary rather than on a diff (CI run 43105189339, 21:40:59Z on
# 11 Nov: the two stamps are 4-8 ms apart, so the fixture lands on the far side about once in 200 runs;
# 0 of 40 unseeded runs on this box crossed, that CI run did). On the live queue the same key is
# H-0007 inverted: `NEXT unclaimed 303 age=0s` at 20:22:20Z on 11 Nov, with #296 and #297 waiting since
# 16:13:25Z in the same rank.
#
# These legs plant the ages instead of hoping for a boundary -- a 4-8 ms crossing cannot be provoked by
# running more times -- and they ask it in BOTH polarities. One polarity alone is not a test of the
# age: a dispatcher that ignored `first-seen` and sorted on the number alone sends unit 900 first every
# time, which is exactly what the first polarity looks like. The second polarity makes 901 the older
# one, and only a key that really reads the age keeps it in front.
proc_rank_stamp() { # <ledger-id> <seconds-ago> -> a `first-seen` that old, planted before the pass can
	# stamp the row itself. The id is the kind and the number -- triage's first column is `kind`, so the
	# dispatcher's ledger key is `issue:900`. Planting the class-shaped `unclaimed:900` instead writes a
	# file nothing reads, which is the mistake factory.sh's own ranking comment names.
	#
	# The pair planted here used to have to be further apart than the clock that reads them. `factory_age`
	# counted whole seconds (`date -u +%s`) and the ranking loop gave every row its OWN call, so a pair
	# planted one second apart came back EQUAL whenever the two calls straddled a second boundary -- and
	# `proc_older_first` reads equal as a failure. Measured on that read path (the two calls, the shipped
	# `factory_class_rank` and the re-serialise between them, 10.5ms a trial): 2 ties in 300 at 2s/1s,
	# 0 ties in 300 at 3s/1s, which is why the plants below are 3s and 1s.
	#
	# `H-0169` closed that at the ranking site: the pass now reads the clock once and every age is
	# measured against that one reading, so no interval between two key reads can equalise a pair. The
	# 2s spacing stays anyway -- a fixture that does not depend on which instant its rows happen to be
	# read at is a fixture that keeps its meaning if the key ever moves again -- and the straddle itself
	# is no longer left to luck: `the ranking age is one clock reading` and its control provoke a
	# boundary on demand with a clock that ticks per call, and `the ranking pass takes one clock reading`
	# refuses a ranking site that goes back to reading it per row.
	printf '%s\n' "$(date -u -d "-${2} seconds" +%Y-%m-%dT%H:%M:%SZ)" >"$proc_stash/$1.first-seen"
}
proc_rank_next_age() { # <journal> <key> -> the `age=` the pass printed for that unit; empty if it never ranked one
	awk -v n="NEXT unclaimed $2 " \
		'index($0, n) && match($0, /age=[0-9]+s/) { print substr($0, RSTART + 4, RLENGTH - 5); exit }' "$1"
}
proc_rank_first() { # <journal> -> 900 | 901 | neither: whose TICK-START the journal reached first
	awk '
		index($0, "TICK-START unclaimed:900") && !la { la = NR }
		index($0, "TICK-START unclaimed:901") && !lb { lb = NR }
		END {
			if (!la && !lb) print "neither"
			else if (!la) print "901"
			else if (!lb) print "900"
			else print (la < lb ? "900" : "901")
		}' "$1"
}
proc_rank_run() { # <tag> <a-age-s> <b-age-s> -> a two-unit queue first seen THAT long ago, one pass over it
	local tag=$1
	proc_new "rank-$tag"
	proc_rank_stamp 'issue:900' "$2"
	proc_rank_stamp 'issue:901' "$3"
	proc_plant
	proc_run "rank-$tag"
}
proc_older_first() { # <900|901> -> that unit was dispatched first AND the pass ranked it the older one
	local want=$1 other=901 aw ao got
	[ "$want" = 901 ] && other=900
	aw=$(proc_rank_next_age "$proc_journal" "$want")
	ao=$(proc_rank_next_age "$proc_journal" "$other")
	got=$(proc_rank_first "$proc_journal")
	if [ -z "$aw" ] || [ -z "$ao" ]; then
		printf '            one unit was never ranked -- unit %s printed `age=%s`, unit %s\n' \
			"$want" "${aw:-nothing}" "$other" >&2
		printf '            printed `age=%s` -- so there is no order here to read:\n' "${ao:-nothing}" >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	fi
	if [ "$got" != "$want" ]; then
		printf '            unit %s was the older of the two (%ss against %ss) and unit %s was\n' \
			"$want" "$aw" "$ao" "$got" >&2
		printf '            dispatched first, so the queue is ordered by something other than age.\n' >&2
		printf '            The young one gets the turn every pass, and the old one waits forever:\n' >&2
		grep -E 'NEXT unclaimed|TREE-QUARANTINED|TICK-START' "$proc_journal" |
			sed 's/^/              /' | cut -c1-150 >&2
		return 1
	fi
	if [ "$aw" -le "$ao" ]; then
		printf '            it went first, but the pass called it the YOUNGER of the two (%ss\n' "$aw" >&2
		printf '            against %ss), so the order came from the number and not the age -- the\n' "$ao" >&2
		printf '            tie-break wearing the age key'"'"'s clothes.\n' >&2
		return 1
	fi
	return 0
}
# The two polarities are not equally exposed, and the difference is read order, not luck: the fixture's
# queue is [900, 901] (:2940, :2944), so the ranking loop reads 900's age first in BOTH legs. When the
# older row is the one read SECOND -- `young-number`, where 901 is the old one -- a straddle widens the
# gap instead of erasing it, and 0 of 300 trials tied at the shipped 1s/2s. When the older row is read
# FIRST -- `old-first`, and the retired-key control, which plants the same pair -- a straddle equalises
# it. Both pairs are now 2s apart so neither leg depends on which row the queue happens to lead with,
# and so a fixture that later grows a row in front does not quietly move the exposure somewhere else.
# `H-0169` then took the read order out of the key itself -- the ranking pass now reads the clock once,
# so both reads of a pair see one instant -- and the three legs below this paragraph hold that: they
# schedule the boundary a stub clock makes and refuse a ranking site that reads the clock per row. The
# exposure this paragraph describes was real for every leg that did not plant stamps, and those are the
# ones that went red twice on CI and once under load in #335.
proc_rank_run old-first 3 1
proc_leg 'the older unit is dispatched first' \
	'A stamped 3s ago ticked before B stamped 1s ago, and the NEXT ages say so' proc_older_first 900

proc_rank_run young-number 1 3
proc_leg '…and the older one is not the lower number' \
	'B stamped 3s ago ticked before A stamped 1s ago -- the age decides, not the key' proc_older_first 901


# proc_mutate_sort -> the fixture's factory.sh with the age key put back the way it shipped until #307:
# `-k2,2nr` becomes `-k2,2n`, one character, on the one line that ranks. The anchor carries the key's
# neighbour (`-k2,2nr -k3,3n)`) because the comment above the line quotes the same flags, and a mutant
# that edited only the prose would plant nothing while still reporting success.
proc_mutate_sort() {
	local hits
	hits=$(awk 'index($0, "-k2,2nr -k3,3n)") { c++ } END { print c + 0 }' "$HERE/factory.sh")
	if [ "$hits" != 1 ]; then
		printf '            the age key occurs %s time(s) in factory/factory.sh, so this control\n' "$hits" >&2
		printf '            cannot say which line it retired.\n' >&2
		return 1
	fi
	awk 'index($0, "-k2,2nr -k3,3n)") { gsub(/-k2,2nr/, "-k2,2n") } { print }' \
		"$HERE/factory.sh" >"$proc_dir/factory.sh" || return 1
	if ! grep -qF -- '-k1,1n -k2,2n -k3,3n)' "$proc_dir/factory.sh" ||
		grep -qF -- '-k2,2nr -k3,3n)' "$proc_dir/factory.sh"; then
		printf '            the copy does not run the retired spelling, so the control below would be\n' >&2
		printf '            shipped code describing a mutant that was never planted.\n' >&2
		return 1
	fi
	return 0
}
proc_new rank-sort-retired
# The same 2s-apart pair as `old-first`, and the same exposure: this plant is read 900-then-901, so at
# 2s/1s a straddle made the two ages equal and the retired key then won the NUMBER tie-break with 900 --
# which trips the third check below and reddens this control for a reason that has nothing to do with
# the `r`.
proc_rank_stamp 'issue:900' 3
proc_rank_stamp 'issue:901' 1
proc_mutate_sort || proc_sort_planted=0
proc_plant
proc_run rank-sort-retired
proc_retired_key_ranks_youngest() {
	if [ "${proc_sort_planted:-1}" = 0 ]; then
		printf '            the mutant was never planted, so this leg ran shipped code.\n' >&2
		return 1
	fi
	if proc_older_first 900 >/dev/null 2>&1; then
		printf '            with the `r` taken off the age key the shipped predicate still passed, so\n' >&2
		printf '            the ok above ranks nothing: it would pass on a queue that never read\n' >&2
		printf '            `first-seen` at all. The direction is the whole content of that leg.\n' >&2
		return 1
	fi
	if [ "$(proc_rank_first "$proc_journal")" != 901 ]; then
		printf '            the retired key dispatched %s first, not 901 -- the fixture no longer\n' \
			"$(proc_rank_first "$proc_journal")" >&2
		printf '            reaches the state this mutant is described by, so neither leg here is\n' >&2
		printf '            pinning a direction any more.\n' >&2
		return 1
	fi
	return 0
}
proc_leg 'control: the retired key ranks youngest' \
	'`-k2,2n` puts B first; so the ok above really ranked the age' proc_retired_key_ranks_youngest

# ------------------------------------------------------- the clock the age key is read from (H-0169)
#
# Both legs above plant ages. Nothing here can plant a boundary, and the boundary is the defect: the
# ranking loop asked `factory_age` for one age per row and that primitive read `date -u +%s` inside
# itself, so two units stamped in the same second are ranked by WHEN THE ROW WAS READ. The stamps are
# 3.8-7.9 ms apart and the two reads about 10 ms apart, so the boundary falls in that window roughly
# once in 200 passes -- which is why this took two CI runs and one loaded developer box (#335) to
# appear, and why no amount of re-running the fixture provokes it on demand.
#
# A stub `date` does. It advances one second per `+%s` read and delegates everything else, so the
# interval the fixture cannot schedule is scheduled: the pair the shipped reader ranks 901-then-900 is
# the pair CI printed as `NEXT unclaimed 901 age=1s` above `NEXT unclaimed 900 age=0s` (#335's own
# journal, both stamps written in one pass with 900 first). The repair hands the ranking pass one
# reading of the same clock; the leg below measures both readers against the same ticking clock and
# the same two stamps, so the difference it reports is the readers and nothing else.
#
# The stamps are anchored on the same principle (H-0186): the leg samples the real clock ONCE into
# $proc_clock_now and every proc_clock_stamp below is that instant minus an offset -- a conversion,
# never a sampling -- because sampling per stamp let a real second boundary fall BETWEEN the two
# writes and make the pair unequal before any reader saw them. CI run 43673767085 (15 Nov, PR #400)
# hit exactly that: the control printed `the ticking clock answered 0s and 0s`, which is this
# fixture re-minting, in its own stamping loop, the per-row defect H-0169 exists to retire.
proc_clock=$proc_work/age-clock
mkdir -p "$proc_clock/bin" "$proc_clock/ledger"
printf '0\n' >"$proc_clock/tick"
cat >"$proc_clock/bin/date" <<'PROCDATE'
#!/bin/sh
# One second per clock reading, counted from $PROC_CLOCK_NOW. Only `-u +%s` ticks: parsing a stamp
# (`-u -d <stamp> +%s`) and formatting one (`+%Y-%m-%dT%H:%M:%SZ`) go to the real date, because the
# hazard is in READING the clock and never in the arithmetic on a stamp it wrote.
if [ "$#" = 2 ] && [ "$1" = -u ] && [ "$2" = +%s ]; then
	tick=$(cat "$PROC_CLOCK_TICK")
	printf '%s\n' "$((PROC_CLOCK_NOW + tick))"
	printf '%s\n' "$((tick + 1))" >"$PROC_CLOCK_TICK"
	exit 0
fi
exec /bin/date "$@"
PROCDATE
chmod +x "$proc_clock/bin/date"

proc_clock_stamp() { # <ledger-id> <seconds-ago> -> a `first-seen` derived from $proc_clock_now
	# One clock reading for the whole pair. This call used to ask the real clock
	# for "now" itself -- `date -u -d "-N seconds"` samples it -- so the stamps
	# were same-second by LUCK, and a boundary between the two writes made them
	# unequal before any reader saw them: CI run 43673767085 (15 Nov, PR #400,
	# `55.9977200Z` ok / `56.0145857Z` FAIL) landed the flip exactly there, and
	# the control printed `the ticking clock answered 0s and 0s` because the
	# ticking stub cancelled the one-second-newer stamp 901 exactly. A conversion
	# of an epoch cannot straddle anything: `date` formats an instant here and
	# never samples one.
	[ -n "${proc_clock_now:-}" ] || {
		printf 'proc_clock_stamp: no anchor in $proc_clock_now, refusing to sample the clock\n' >&2
		return 1
	}
	printf '%s\n' "$(date -u -d "@$((proc_clock_now - $2))" +%Y-%m-%dT%H:%M:%SZ)" \
		>"$proc_clock/ledger/$1.first-seen"
}

# proc_clock_ages <snapshot|per-row> -> "<age900> <age901>", both rows read the way that reader reads
# them. The stub travels as a command prefix, the shape every other fixture in this file uses for a
# stubbed `gh` or `opencode`: nothing in this shell's environment is modified, so nothing can leak into
# the next leg -- and every other pass here runs the supervisor against a real clock, so a PATH change
# that leaked would move the whole suite onto a clock that races by a second a call. `hash -r` because
# bash keeps the path it resolved for `date` earlier in this file, and a prefix PATH has to be the one
# it consults. If the stub were ever skipped, the control below says so out loud: its premise is that
# the two readings came back different, and they cannot if the real date answered both.
proc_clock_ages() {
	local mode=$1
	printf '0\n' >"$proc_clock/tick"
	hash -r
	if [ "$mode" = snapshot ]; then
		printf '%s %s\n' \
			"$(PATH="$proc_clock/bin:$PATH" FACTORY_LEDGER="$proc_clock/ledger" \
				factory_age_at "$proc_clock_now" 'issue:900' first-seen)" \
			"$(PATH="$proc_clock/bin:$PATH" FACTORY_LEDGER="$proc_clock/ledger" \
				factory_age_at "$proc_clock_now" 'issue:901' first-seen)"
	else
		printf '%s %s\n' \
			"$(PATH="$proc_clock/bin:$PATH" FACTORY_LEDGER="$proc_clock/ledger" \
				PROC_CLOCK_NOW="$proc_clock_now" PROC_CLOCK_TICK="$proc_clock/tick" \
				factory_age 'issue:900' first-seen)" \
			"$(PATH="$proc_clock/bin:$PATH" FACTORY_LEDGER="$proc_clock/ledger" \
				PROC_CLOCK_NOW="$proc_clock_now" PROC_CLOCK_TICK="$proc_clock/tick" \
				factory_age 'issue:901' first-seen)"
	fi
}

# proc_clock_first <age-for-900> <age-for-901> -> whose row the shipped key ranks first. The row shape
# is the one the ranking loop builds (rank, age, key, class, detail, branch, issue, ask) and the flags
# the ones it sorts by; the flags are already pinned by `control: the retired key ranks youngest`,
# which refuses a factory.sh that does not carry `-k2,2nr -k3,3n)` exactly once, so retyping them here
# copies something a leg is holding honest rather than inventing a second spelling of the queue.
proc_clock_first() {
	printf '1\037%s\037900\037unclaimed\037a\037\037900\037\n1\037%s\037901\037unclaimed\037b\037\037901\037\n' \
		"$1" "$2" |
		sort -t$'\037' -k1,1n -k2,2nr -k3,3n |
		awk -F$'\037' 'NR == 1 { print $3; exit }'
}

proc_clock_pair() { # <mode> -> the pair's two ages, split; sets $proc_a900 and $proc_a901
	local ages
	ages=$(proc_clock_ages "$1")
	proc_a900=${ages%% *}
	proc_a901=${ages##* }
}

proc_rank_snapshot_no_straddle() {
	proc_clock_now=$(date -u +%s)
	# Same second, the state the fixture is always in: the stamping loop writes both rows in one pass.
	proc_clock_stamp 'issue:900' 0
	proc_clock_stamp 'issue:901' 0
	proc_clock_pair snapshot
	if [ "$proc_a900" != "$proc_a901" ]; then
		printf '            one clock reading answered %ss for 900 and %ss for 901 two stamps written\n' \
			"$proc_a900" "$proc_a901" >&2
		printf '            in the same second, so the reading is not one reading -- it is being taken\n' >&2
		printf '            per row again, which is the defect this leg exists to refuse:\n' >&2
		printf '              ledger: %s | %s\n' \
			"$(cat "$proc_clock/ledger/issue:900.first-seen")" \
			"$(cat "$proc_clock/ledger/issue:901.first-seen")" >&2
		return 1
	fi
	if [ "$(proc_clock_first "$proc_a900" "$proc_a901")" != 900 ]; then
		printf '            the two ages tied and unit B still went first, so the tie-break is not the\n' >&2
		printf '            number here (%ss and %ss) and H-0007 is decided by row order again.\n' \
			"$proc_a900" "$proc_a901" >&2
		return 1
	fi
	# The other half: a snapshot must not be "nothing has an age". Two seconds apart stay two apart,
	# or the repair would pass by flattening every age to 0 -- which is exactly how this key would stop
	# being oldest-first while every leg above still printed an ok.
	proc_clock_stamp 'issue:900' 2
	proc_clock_pair snapshot
	if [ "$((proc_a900 - proc_a901))" != 2 ]; then
		printf '            stamps 2s apart came back %ss and %ss, so the pair was not measured at one\n' \
			"$proc_a900" "$proc_a901" >&2
		printf '            instant. Either the snapshot is stale or taken before the stamping loop --\n' >&2
		printf '            which flattens real waiting to 0 and re-mints H-0007 as tie-breaking -- or\n' >&2
		printf '            the reader is consulting the clock itself, which moves one row only.\n' >&2
		return 1
	fi
	[ "$(proc_clock_first "$proc_a900" "$proc_a901")" = 900 ] || {
		printf '            900 was 2s older (%ss against %ss) and still lost the key.\n' \
			"$proc_a900" "$proc_a901" >&2
		return 1
	}
	return 0
}
proc_leg 'the ranking age is one clock reading' \
	'a boundary between two reads cannot split two same-second stamps, and 2s apart stays 2s' \
	proc_rank_snapshot_no_straddle

# The control, and the only place in this file that reproduces the red run on purpose. Same stamps,
# same clock, same key; only the reader is the per-row one the ranking loop used until H-0169.
proc_rank_per_row_inverts() {
	proc_clock_now=$(date -u +%s)
	proc_clock_stamp 'issue:900' 0
	proc_clock_stamp 'issue:901' 0
	proc_clock_pair per-row
	# `>`, not `+ 1`. The hazard is that two equal stamps stop being equal because the reader looked at
	# the clock twice, and how many times it looks is not the defect -- measured under a probe build
	# that read the clock twice per row, the pair came back 1s and 3s, and a control that demanded
	# exactly one second reddened for an arithmetic detail while pointing at the one file that was
	# already correct. What has to be true is that the reader separated them, and that the key then
	# ranks the later stamp first.
	if [ "$proc_a901" -le "$proc_a900" ]; then
		printf '            the ticking clock answered %ss and %ss, so no boundary fell between the\n' \
			"$proc_a900" "$proc_a901" >&2
		printf '            two readings and this control never provoked the state. The ok above then\n' >&2
		printf '            says nothing about a boundary it was never shown.\n' >&2
		return 1
	fi
	if [ "$(proc_clock_first "$proc_a900" "$proc_a901")" != 901 ]; then
		printf '            the per-row reader called the later stamp the older one (%ss against %ss)\n' \
			"$proc_a901" "$proc_a900" >&2
		printf '            and unit A still won the key, so the flags here are not the flags the\n' >&2
		printf '            dispatcher ranks by -- this control is witnessing a different queue.\n' >&2
		return 1
	fi
	return 0
}
proc_leg 'control: a per-row reading inverts that pair' \
	'equal stamps read across a boundary print 0s then 1s and send B first -- both red runs' \
	proc_rank_per_row_inverts

# The primitive existing is half of it; the one site that ranks has to use it. Text, because the
# behaviour only misbehaves on a machine that happens to cross a second, and a leg that has to wait for
# luck is a leg that reports ok for weeks while the key is broken. Same shape as `proc_mutate_sort`
# above: read the shipped text, then plant the retired call and refuse it, so the ok is the check
# working rather than the check being blind.
proc_rank_one_clock() { # <factory.sh> -> 0 when every age in the ranking comes from one reading
	local f=$1 snap clock row
	snap=$(grep -cF -- 'factory_age_at "$rank_now"' "$f")
	clock=$(grep -cF -- 'rank_now=$(date -u +%s)' "$f")
	row=$(grep -cF -- 'factory_age "$unit2:' "$f")
	[ "$snap" = 1 ] || {
		printf '            the ranking pass calls the snapshot reader %s time(s), not once, in %s.\n' \
			"$snap" "$f" >&2
		return 1
	}
	[ "$clock" = 1 ] || {
		printf '            %s clock readings named `rank_now` in %s: zero re-mints the per-row hazard\n' \
			"$clock" "$f" >&2
		printf '            through the primitive, and two makes the snapshot depend on which loop\n' >&2
		printf '            re-read it last -- the same bug one level up.\n' >&2
		return 1
	}
	[ "$row" = 0 ] || {
		printf '            %s per-row age read(s) still rank rows in %s, so the ages on this key are\n' \
			"$row" "$f" >&2
		printf '            not comparable with each other: each was measured at its own instant.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'the ranking pass takes one clock reading' \
	'the one age call at the ranking site is the snapshot reader, on one reading, and none is per-row' \
	proc_rank_one_clock "$HERE/factory.sh"

proc_rank_one_clock_control() { # -> each plant lands, and each is refused by the leg above
	local dir=$work/rank-clock base=$HERE/factory.sh plants=0
	mkdir -p "$dir" || return 1
	# plant 1: the retired per-row reader back at the ranking site, one call, same arguments.
	awk '{ gsub(/factory_age_at "\$rank_now"/, "factory_age \"$unit2:x\""); print }' \
		"$base" >"$dir/per-row.sh" || return 1
	grep -qF -- 'factory_age "$unit2:x"' "$dir/per-row.sh" || {
		printf '            plant 1 never landed, so the refusal below would be a reading of shipped\n' >&2
		printf '            code with nothing retired in it.\n' >&2
		return 1
	}
	plants=$((plants + 1))
	if proc_rank_one_clock "$dir/per-row.sh" 2>/dev/null; then
		printf '            the predicate took a ranking site that reads the clock per row, so the ok\n' >&2
		printf '            above refuses nothing.\n' >&2
		return 1
	fi
	# plant 2: a second reading, taken inside the loop -- the shape a repair would take that fixed the
	# primitive and left the instant per-row.
	awk '{ print; if (index($0, "rank_now=$(date -u +%s)")) print "\trank_now=$(date -u +%s)" }' \
		"$base" >"$dir/twice.sh" || return 1
	[ "$(grep -cF -- 'rank_now=$(date -u +%s)' "$dir/twice.sh")" = 2 ] || {
		printf '            plant 2 never landed (the copy holds %s readings), so this arm was never\n' \
			"$(grep -cF -- 'rank_now=$(date -u +%s)' "$dir/twice.sh")" >&2
		printf '            asked the question it claims to answer.\n' >&2
		return 1
	}
	plants=$((plants + 1))
	if proc_rank_one_clock "$dir/twice.sh" 2>/dev/null; then
		printf '            the predicate took a pass that re-reads the clock after the snapshot, so a\n' >&2
		printf '            second reading inside the ranking would stay green.\n' >&2
		return 1
	fi
	[ "$plants" = 2 ] || {
		printf '            only %s plant(s) were attempted, so one arm of this control was skipped.\n' \
			"$plants" >&2
		return 1
	}
	printf '        control: a per-row call, and a second reading, are each planted in a copy outside\n' >&2
	printf '        the repository and refused, so the ok above is the predicate discriminating.\n' >&2
	return 0
}
proc_leg 'control: a per-row ranking site is refused' \
	'the retired call, and a re-read inside the loop, each planted and each refused' \
	proc_rank_one_clock_control

# The healthy unit's own sentence, asserted (#267). A note used to sit here: it printed what the journal
# said of unit B and pinned nothing, on the stated grounds that a leg on the wording would be a leg that
# refuses the fix. The fix has landed, so the wording is now the thing under test and both halves get
# pinned -- on `cause=`, which names the ARM, which is what that objection was really about.
#
# Half one alone is worth nothing. Delete the disagreement arm outright and "the healthy path says
# nothing false" passes while the harness has also thrown away the one case the arm exists for. So the
# control after this leg plants that case -- dirt the verdict sees, gone by the time the action looks --
# and demands the disagreement sentence come out. Two legs, one per half, because each is the other's
# proof that the first half means something.
proc_journal_has() { # <journal> <needle> <needle> -> 0 when ONE line carries both
	awk -v a="$2" -v b="$3" 'index($0, a) && index($0, b) { found = 1 } END { exit found ? 0 : 1 }' "$1"
}

proc_healthy_unit_says_so() {
	local line tree
	line=$(proc_journal_line "$proc_j1" 'TREE-CLEAN unclaimed:901')
	[ -n "$line" ] || {
		printf '            unit B got no `TREE-CLEAN` line at all, so the journal says nothing about\n' >&2
		printf '            the tree it stopped. Silence is the other way this arm goes wrong: an\n' >&2
		printf '            operator cannot tell a clean tree from a pass that never looked:\n' >&2
		sed 's/^/              /' "$proc_j1" | cut -c1-150 >&2
		return 1
	}
	if proc_journal_has "$proc_j1" 'unclaimed:901' 'cause=verdict-disagreed'; then
		printf '            the healthy unit was journalled as a disagreement:\n              %s\n' "$line" >&2
		printf '            That is the sentence #267 is about. It tells the operator a person or a\n' >&2
		printf '            dead tick had dirt in this tree and no longer does, about a worktree\n' >&2
		printf '            `factory_worktree` cut minutes earlier and nothing ever wrote to.\n' >&2
		return 1
	fi
	proc_journal_has "$proc_j1" 'unclaimed:901' 'cause=never-dirty' || {
		printf '            unit B took neither arm, so the journal still does not say which one it\n' >&2
		printf '            took -- and "which arm" is all this line was ever for:\n              %s\n' "$line" >&2
		return 1
	}
	# The second opinion, off the journal rather than out of it: the tree the line names, read after
	# the pass. A leg that only greps for the new words passes on a build that renamed the token and
	# went on lying, and `proc_did_run` two legs up already refuses to let a journal restate its own
	# wish -- same rule, applied to the sentence this leg was written for.
	tree=${line#*'TREE-CLEAN unclaimed:901 '}
	tree=${tree%% *}
	if [ -z "$tree" ] || [ ! -d "$tree" ]; then
		printf '            the line names no tree a reader can go and look at: %s\n' "$line" >&2
		return 1
	fi
	[ "$(q_dirt "$tree")" = 0 ] || {
		printf '            it says nothing was dirty while the very tree it names holds %s path(s):\n' \
			"$(q_dirt "$tree")" >&2
		printf '              %s\n' "$tree" >&2
		return 1
	}
	# Activation 2 as well, and for a different reason. By then unit A's tree has been rescued and
	# unit B's was never dirtied, both units have ticked and the streak is cleared -- so this is the
	# pass with the LEAST excuse for a rescue line, and the one the note never asked. Absorbed from the
	# first attempt at this unit, which the supervisor quarantined out from under it: mirror
	# `issue-267-quarantine-20261110T213522Z-efa97d027.patch` in `FACTORY_AT_RISK`, stash `efa97d027`.
	# That version asked both activations and this branch had not thought to.
	if grep -qF 'cause=verdict-disagreed' "$proc_j2"; then
		printf '            the SECOND activation journalled a disagreement. Both trees were clean\n' >&2
		printf '            by then and both units had ticked, so nothing in this pass had an excuse:\n' >&2
		grep -F 'cause=verdict-disagreed' "$proc_j2" | sed 's/^/              /' | cut -c1-150 >&2
		return 1
	fi
	for u in 900 901; do
		proc_journal_has "$proc_j2" "unclaimed:$u" 'cause=never-dirty' || {
			printf '            and `unclaimed:%s` took no named arm in the all-healthy activation,\n' "$u" >&2
			printf '            so a pass with nothing to rescue does not say so either:\n' >&2
			grep -F "TREE-CLEAN unclaimed:$u" "$proc_j2" | sed 's/^/              /' | cut -c1-150 >&2
			return 1
		}
	done
	return 0
}
proc_leg 'the clean unit is not credited with a rescue' \
	'901 journalled cause=never-dirty, no disagreement line, and its tree is clean on disk' \
	proc_healthy_unit_says_so

# Half two: the arm the disagreement sentence is TRUE for, still reachable, on the same fixture. Planted
# rather than hoped for, because the state is "the verdict the halt reads said dirty, the verdict the
# action reads said clean" and on a quiescent box nothing between those two lines ever changes a tree --
# which is why #263's controls plant their failures too. The plant takes the work away in exactly that
# gap. It is inert for unit B, whose verdict is empty, and that is what makes ONE run carry both halves:
# A has to disagree, B must not.
proc_new verdict-disagrees
proc_mutate 'dirt=$(factory_tree_dirt "$tree" 2>/dev/null) || dirt_rc=$?' \
	'	if [ -n "$dirt" ]; then git -C "$tree" checkout -- . >/dev/null 2>&1; git -C "$tree" clean -fdq . >/dev/null 2>&1; fi # MUTANT-267A the work is gone by the time the action looks' ||
	proc_267a_planted=0
proc_plant
proc_pd=$proc_planted
proc_run disagrees-1
proc_jd=$proc_journal

proc_disagreement_still_reachable() {
	local line
	if [ "${proc_267a_planted:-1}" = 0 ]; then
		printf '            the race was never planted, so this control ran shipped code and the arm\n' >&2
		printf '            it exists to keep reachable was never asked to fire.\n' >&2
		return 1
	fi
	[ "${proc_pd:-0}" = 2 ] || {
		printf '            the fixture tree has %s dirty path(s), not the two this section plants.\n' \
			"${proc_pd:-nothing}" >&2
		printf '            With nothing to take away the two reads cannot disagree, and the journal\n' >&2
		printf '            below would then be unit B reporting that it was never dirty -- true, and\n' >&2
		printf '            not a thing that proves the arm still works.\n' >&2
		return 1
	}
	line=$(proc_journal_line "$proc_jd" 'TREE-CLEAN unclaimed:900')
	proc_journal_has "$proc_jd" 'unclaimed:900' 'cause=verdict-disagreed' || {
		printf '            the verdict said dirty, the action found nothing, and the journal STILL\n' >&2
		printf '            did not take the disagreement arm. Unit A'"'"'s line: %s\n' "${line:-none}" >&2
		printf '            Delete that arm and the leg above goes green with it. That is why both\n' >&2
		printf '            legs run, and why this one is a control and not a note.\n' >&2
		sed 's/^/              /' "$proc_jd" | cut -c1-150 >&2
		return 1
	}
	# The finding survives into the line. #267's second unestablished point is that "`factory_tree_dirt`
	# 's verdict is not journalled, so a reader cannot reconstruct from the log which arm each line
	# took"; a disagreement arm that names nothing is still unreadable for the same reason.
	case "$line" in
	*tracked.txt*scratch-notes.txt*) : ;;
	*) printf '            the disagreement line names neither of the two paths the verdict reported,\n' >&2
		printf '            so it still cannot be debugged from the journal alone:\n              %s\n' "$line" >&2
		return 1 ;;
	esac
	# And the arm must be honest about what it did not do. If the quarantine ran, the action found
	# something, and this is the ordinary rescue path wearing this control's name.
	[ -z "$(proc_journal_line "$proc_jd" 'TREE-QUARANTINED unclaimed:900')" ] || {
		printf '            unit A was quarantined, so the action found work to stash and the two\n' >&2
		printf '            reads never disagreed -- this control measures nothing.\n' >&2
		return 1
	}
	[ "$(q_dirt "$proc_trees/issue-900")" = 0 ] || {
		printf '            the planted work is still on disk (%s path(s)), so the state the line\n' \
			"$(q_dirt "$proc_trees/issue-900")" >&2
		printf '            describes did not happen: %s\n' "$proc_trees/issue-900" >&2
		return 1
	}
	# Both arms in the one journal, or the control has only proved the sentence prints for everything
	# -- which is the defect, rearranged.
	proc_journal_has "$proc_jd" 'unclaimed:901' 'cause=never-dirty' || {
		printf '            and unit B did not take the never-dirty arm in the very run where A\n' >&2
		printf '            disagreed, so this journal does not hold both arms at once:\n' >&2
		sed 's/^/              /' "$proc_jd" | cut -c1-150 >&2
		return 1
	}
	[ "$proc_rc" = 0 ] || {
		printf '            the disagreement arm changed the activation'"'"'s exit to %s. It must\n' "$proc_rc" >&2
		printf '            still hand the unit to a tick exactly as it did before: a false halt costs\n' >&2
		printf '            a turn, and #263 measured what a halt costs the queue.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'the disagreement arm still fires when it is true' \
	'A: cause=verdict-disagreed naming both planted paths, no quarantine, tree clean, exit 0; B: never-dirty' \
	proc_disagreement_still_reachable

# ------------------------------------------------------------------ the two controls
#
# Control one: the halt as it was before #248. One line, inserted into the fixture's copy of
# `factory_tree_stop` ahead of the quarantine, so a dirty tree writes the marker and returns the halt's
# answer instead of mirroring and continuing. Everything else -- the same fixture layout, the same
# queue, the same shims -- is the run above.
proc_new halt-restored
proc_mutate 'qerr_file="$FACTORY_RUN/quarantine-error.$$"' \
	'	if [ -n "$dirt" ]; then factory_tree_halt "$verb" "$unit" "$tree" || return $?; fi # MUTANT-263A' ||
	proc_halt_control_planted=0
proc_plant
proc_ph=$proc_planted
proc_run halt-1
proc_jh=$proc_journal
# #237, planted rather than waited for: by the time the NEXT pass prints the halt, the cause is two
# hours old. A marker aged here is the whole of the leg -- the second activation must not be able to
# print the first activation's line verbatim, and the only fact that could tell them apart is the
# marker's own age, which is the mtime `factory_tree_halt` just stamped by writing the file.
if [ -e "$proc_halt" ]; then
	touch -d '2 hours ago' "$proc_halt"
else
	printf '        note: the halting control left no marker, so the aged-marker assertion below has\n'
	printf '        nothing to age. `proc_halt_freezes` reports the missing marker as its own failure.\n'
fi
proc_run halt-2

proc_halt_freezes() {
	if [ "${proc_ph:-0}" != 2 ]; then
		printf '            the halting control'"'"'s fixture tree has %s dirty path(s), not two, so it
' "${proc_ph:-nothing}" >&2
		printf '            halts for the wrong reason -- a tree that was never dirtied halts nothing.
' >&2
		return 1
	fi
	if [ "${proc_halt_control_planted:-1}" = 0 ]; then
		printf '            the mutant was never planted, so this leg ran shipped code and proves\n' >&2
		printf '            nothing about the halt.\n' >&2
		return 1
	fi
	# The halt is the first activation's act; the freeze is the second activation's consequence. Asked
	# out of one journal they are the same sentence, and the outage #248 was filed for is exactly the
	# difference between them: 15h57m of passes that refused to start anything.
	if [ -z "$(proc_journal_line "$proc_jh" 'TICK-HALTED ')" ]; then
		printf '            the halting control did not halt, so nothing below it can show what the\n' >&2
		printf '            shipped pass above is not doing. Its journal:\n' >&2
		sed 's/^/              /' "$proc_jh" | cut -c1-150 >&2
		return 1
	fi
	if [ ! -e "$proc_halt" ]; then
		printf '            it halted without leaving the marker, so the next activation would not\n' >&2
		printf '            have stopped -- which is the whole of why the marker, not the log line,\n' >&2
		printf '            is what freezes a queue.\n' >&2
		return 1
	fi
	[ "$proc_rc" = 8 ] || {
		printf '            the activation after the halt exited %s; 8 is the halt'"'"'s own code, the\n' "$proc_rc" >&2
		printf '            one the installed unit lists in SuccessExitStatus.\n' >&2
		return 1
	}
	if [ -z "$(proc_journal_line "$proc_journal" 'HALTED ')" ]; then
		printf '            the second activation did not report the halt:\n' >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	fi
	# #237: the line has to say how old its own cause is, not merely that a halt exists. Three
	# activations seconds apart over one eight-hour-old marker wrote byte-identical `HALTED` lines
	# until this branch; the marker above was aged by hand before the second pass, so a `2h` in this
	# line can only have come from asking the marker, and a line without it is a nine-hour outage
	# printing as news.
	if ! proc_journal_line "$proc_journal" 'HALTED ' | grep -q 'cause recorded 2h'; then
		printf '            the second activation reported the halt but not its age, so the line\n' >&2
		printf '            still reads as a fresh detection of a cause planted two hours old for\n' >&2
		printf '            this very assertion. Its line:\n' >&2
		printf '              %s\n' "$(proc_journal_line "$proc_journal" 'HALTED ')" >&2
		return 1
	fi
	awk '/TICK-START/ { found = 1 } END { exit found ? 1 : 0 }' "$proc_journal" || {
		printf '            and it started a tick anyway, so the halt is not the freeze this suite\n' >&2
		printf '            exists to refuse:\n' >&2
		sed -n 's/^/              /p' "$proc_journal" | cut -c1-150 >&2
		return 1
	}
	return 0
}
proc_leg 'control: the halt restored freezes it' 'exit 8, marker on disk, next run reports it, no tick' proc_halt_freezes

# #331: the activation that REPORTS the halt is now also the activation that says where its record
# is. Before the hoist the two lines above `proc_halt_freezes` -- the `HALTED` one and nothing else --
# were the whole of a halted activation's journal, which is the exact shape of the dead tail #260
# opens with: a queue stopped for 10h13m by a tree nobody could locate, journalled by a pass that
# never named the file it was writing. The fixture state is the second activation of the control
# above: exit 8, one `HALTED` line, no tick started -- and now, ABOVE that line, the self-report
# loops that used to live inside `factory_body`, which the halt exit preceded.
proc_halt_reports_itself() {
	local halt_line log_line sup_line
	# The legs read the second activation of the halt control. If that activation did not halt, this
	# leg is asking about a journal where the question cannot arise.
	[ "$proc_rc" = 8 ] || {
		printf '            not the halt control'"'"'s second activation (exit %s, want 8), so this\n' "$proc_rc" >&2
		printf '            journal cannot show what a halted pass writes.\n' >&2
		return 1
	}
	halt_line=$(awk 'index($0, " HALTED "){ print NR; exit }' "$proc_journal")
	[ -n "$halt_line" ] || {
		printf '            no HALTED line at all -- proc_halt_freezes reports that too, but without\n' >&2
		printf '            one the order below is unverifiable.\n' >&2
		return 1
	}
	# LOG-AT is THE line of the ticket: "which directory is the journal being written to". It has to
	# be this pass's own directory (the one it is writing into), not a string match of any LOG-AT.
	log_line=$(awk 'index($0, " LOG-AT "){ print NR; exit }' "$proc_journal")
	if [ -z "$log_line" ]; then
		printf '            a halted pass wrote no LOG-AT line, so its HALTED line sits in a file\n' >&2
		printf '            that never says which file it is -- the #331 defect, still open:\n' >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	fi
	if ! proc_journal_line "$proc_journal" ' LOG-AT ' | grep -qF -- "$proc_log"; then
		printf '            LOG-AT does not name the directory the halted pass was writing to\n' >&2
		printf '            (want %s):\n            %s\n' "$proc_log" \
			"$(proc_journal_line "$proc_journal" ' LOG-AT ')" >&2
		return 1
	fi
	if [ "$log_line" -ge "$halt_line" ]; then
		printf '            LOG-AT is not in the journal BEFORE the HALTED line: LOG-AT at line %s,\n' "$log_line" >&2
		printf '            HALTED at line %s. The record must name itself before the halt sentence\n' "$halt_line" >&2
		printf '            is the last thing it receives -- that ordering is the whole of the fix.\n' >&2
		return 1
	fi
	# SUPERVISOR-AT moved with the other loops (#331): the code under test is a fact about the pass,
	# not a fact about the queue, and a halted pass that never announced its tree is how a stale
	# checkout halts a queue for a shift without a single line saying so. AT or UNKNOWN both count as
	# reporting; silence does not.
	sup_line=$(awk '/(SUPERVISOR-AT|SUPERVISOR-UNKNOWN)/{ print NR; exit }' "$proc_journal")
	if [ -z "$sup_line" ]; then
		printf '            a halted pass wrote no SUPERVISOR- line, so nothing above the halt says\n' >&2
		printf '            which code the stopped loop was running:\n' >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	fi
	if [ "$sup_line" -ge "$halt_line" ]; then
		printf '            SUPERVISOR- line at %s is not above the HALTED line at %s\n' "$sup_line" "$halt_line" >&2
		return 1
	fi
	# PASS stays inside `factory_body` -- it reports what triage returned, and a halted activation
	# never asked triage anything. If it ever appears above a halt, the boundary this leg draws is
	# drawn wrong somewhere else.
	if proc_journal_line "$proc_journal" ' PASS ' | grep -q .; then
		printf '            a halted pass journaled a PASS line, which is the claim #331 says it\n' >&2
		printf '            cannot honestly make -- it never read the queue:\n' >&2
		printf '              %s\n' "$(proc_journal_line "$proc_journal" ' PASS ')" >&2
		return 1
	fi
	return 0
}
proc_leg '#331: the halted pass says where its record is' \
	'LOG-AT naming this fixture log, and a SUPERVISOR- line, both above HALTED; no PASS' proc_halt_reports_itself

# What the halting pass itself did with unit B, printed rather than asserted, because it is the
# sentence #263 gets wrong and a reader should see the number next to the claim: the dispatcher
# survives a tick's non-zero return (`case $rc_tick` falls through to `started++ ; rc=4`), so the unit
# behind a halted one still got its turn *in that activation*. The outage is every activation AFTER it,
# which is what the leg above asserts. #263 blames "every unit behind the quarantined one" on the
# strength of one return code; the halt file, read before triage, is the mechanism.
if [ -n "$(proc_journal_line "$proc_jh" 'TICK-START unclaimed:901')" ]; then
	printf '        note: the halting pass still ticked unit B -- the freeze is the NEXT activation'"'"'s,\n'
	printf '        which started nothing at all (exit %s). The halt file, not the return code.\n' "$proc_rc"
fi

# Control two: the quarantine succeeds -- the mirror is written, the tree is cleaned -- and then
# reports failure, which is the mutation #263 names first. Same fixture, one inserted line after the
# shipped `TREE-QUARANTINED` log.
proc_new stop-returns-4
proc_mutate 'log_event "TREE-QUARANTINED $unit' \
	'		if [ "$n" -lt 2 ]; then return 4; fi # MUTANT-263B a rescued tree reported as a halt' ||
	proc_stop_control_planted=0
proc_plant
proc_ps=$proc_planted
proc_run stop-1


proc_costs_its_own_unit_its_turn() {
	if [ "${proc_ps:-0}" != 2 ]; then
		printf '            this control'"'"'s fixture tree has %s dirty path(s), not two. A clean tree
' "${proc_ps:-nothing}" >&2
		printf '            reaches `cause=never-dirty` and never gets as far as the mutant, which
' >&2
		printf '            is planted after `TREE-QUARANTINED`. This control would be shipped code
' >&2
		printf '            describing a rescue that had nothing to rescue, not the control.
' >&2
		return 1
	fi
	if [ "${proc_stop_control_planted:-1}" = 0 ]; then
		printf '            the mutant was never planted, so this leg ran shipped code.\n' >&2
		return 1
	fi
	if [ -z "$(proc_journal_line "$proc_journal" 'TREE-QUARANTINED unclaimed:900')" ]; then
		printf '            the mutant did not quarantine, so it is not the mutant described:\n' >&2
		sed 's/^/              /' "$proc_journal" | cut -c1-150 >&2
		return 1
	fi
	awk '/TICK-START unclaimed:900/ { found = 1 } END { exit found ? 1 : 0 }' "$proc_journal" || {
		printf '            a successful quarantine that returns non-zero still got its tick, so the\n' >&2
		printf '            leg above that requires one is not pinning the return code after all.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'control: a false failure costs its turn' 'B ticked, A quarantined, A got no tick' proc_costs_its_own_unit_its_turn

# Its blast radius too, measured rather than repeated from the issue: with the halt file never written,
# the dispatcher's `case $rc_tick` absorbs the failure and unit B is reached. So this mutant costs one
# unit one turn -- real, and smaller than the outage #263 describes. Saying so here is what keeps the
# section's other numbers worth reading.
if [ -n "$(proc_journal_line "$proc_journal" 'TICK-START unclaimed:901')" ]; then
	printf '        note: that mutant stopped only its own unit -- the clean unit behind it still\n'
	printf '        started (exit %s). The dispatcher treats a failed tick as a spent tick, not a\n' "$proc_rc"
	printf '        stopped pass; only the halt file ends the queue, and only for later activations.\n'
fi

# ------------------------------------------------------------------ the third control, unasked for
#
# Both controls above end with the clean unit STILL TICKED, which contradicts the blast radius #263
# describes ("every unit behind the quarantined one"). Left there, the section's central leg — "then
# starts a tick for unit B" — would be a leg that can only say yes, which is the thing this whole file
# exists to refuse. So the question is which edit to the shipped code actually stops B, and the answer
# is one line below `factory_tree_stop`: the dispatcher's `factory_tick … || rc_tick=$?`. Under
# `set -e` the bare call ends the pass on the spot; factory.sh carries the scar ("Measured: a tick that
# exits 124 … ended the whole pass on the spot, so the units behind it were never reached and the
# supervisor exited 5 with eight units still queued"). Make unit A's session fail — the state the guard
# was written for — and run it twice, once shipped and once with the guard taken, so the one variable
# is the guard and not the failure.
proc_mutate_factory() { # <anchor> <line> -> the fixture's factory.sh with the anchor line replaced, both travelling by ENVIRON: awk -v eats backslashes (H-0196)
	local anchor=$1 line=$2 hits
	hits=$(PMUT_ANCHOR=$anchor awk 'index($0, ENVIRON["PMUT_ANCHOR"]) { c++ } END { print c + 0 }' "$HERE/factory.sh")
	[ "$hits" = 1 ] || {
		printf '            the mutant anchor occurs %s time(s) in factory/factory.sh, so it would not\n' "$hits" >&2
		printf '            be planted where it is described. Anchor:\n              %s\n' "$anchor" >&2
		return 1
	}
	PMUT_ANCHOR=$anchor PMUT_LINE=$line awk '{ if (index($0, ENVIRON["PMUT_ANCHOR"])) print ENVIRON["PMUT_LINE"]; else print }' \
		"$HERE/factory.sh" >"$proc_dir/factory.sh" || return 1
	grep -qF -- "$line" "$proc_dir/factory.sh" || {
		printf '            the mutant line is not in the copy, so the control ran shipped code\n' >&2
		return 1
	}
	return 0
}

# A failing session for unit A only. Everything else is the shipped fixture.
proc_new fail-shipped
proc_plant
proc_pf=$proc_planted
proc_tick_fails=unclaimed:900
proc_run fail-1
proc_jf=$proc_journal
proc_tick_fails=''

proc_failed_tick_alive() {
	[ "${proc_pf:-0}" = 2 ] || {
		printf '            the failing fixture tree has %s dirty path(s), not the two this section\n' "${proc_pf:-nothing}" >&2
		printf '            plants, so this is not the state the dispatcher was written for.\n' >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jf" 'TICK-FAILED unclaimed:900')" ] || {
		printf '            unit A'"'"'s session did not fail, so nothing below asks the question:\n' >&2
		sed 's/^/              /' "$proc_jf" | cut -c1-150 >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jf" 'TICK-START unclaimed:901')" ] || {
		printf '            a FAILED tick stopped the pass dead: the unit behind it never started,\n' >&2
		printf '            which is the outage #263 describes and the guard exists to refuse.\n' >&2
		sed 's/^/              /' "$proc_jf" | cut -c1-150 >&2
		return 1
	}
	return 0
}
proc_leg 'a failed tick spends its unit, not the pass' "A's session exits 1, and B still gets its TICK-START" proc_failed_tick_alive

proc_new unguarded-dispatch
proc_mutate_factory \
	'factory_tick "$bclass" "$bkey" "$bdetail" "$bbranch" "$bissue" "$bask" || rc_tick=$?' \
	'	factory_tick "$bclass" "$bkey" "$bdetail" "$bbranch" "$bissue" "$bask" # MUTANT-263C' ||
	proc_dispatch_control_planted=0
proc_plant
proc_pg=$proc_planted
proc_tick_fails=unclaimed:900
proc_run unguard-1
proc_jg=$proc_journal
proc_tick_fails=''

proc_guard_is_the_difference() {
	if [ "${proc_pg:-0}" != 2 ] || [ "${proc_dispatch_control_planted:-1}" = 0 ]; then
		printf '            the third control did not reach its state (tree %s dirty path(s), mutant\n' "${proc_pg:-nothing}" >&2
		printf '            planted %s), so its silence about unit B means nothing.\n' \
			"$([ "${proc_dispatch_control_planted:-1}" = 0 ] && printf 'no' || printf 'yes')" >&2
		return 1
	fi
	[ -n "$(proc_journal_line "$proc_jg" 'TICK-FAILED unclaimed:900')" ] || {
		printf '            the mutant did not fail unit A either, so it is not the same fixture:\n' >&2
		sed 's/^/              /' "$proc_jg" | cut -c1-150 >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_jg" 'TICK-START unclaimed:901')" ]; then
		printf '            and the guard-taken pass still reached unit B, so the leg above that needs\n' >&2
		printf '            the guard is pinning something else:\n' >&2
		sed 's/^/              /' "$proc_jg" | cut -c1-150 >&2
		return 1
	fi
	# The pair, in one place: same failing unit, same queue, the guard the only difference.
	[ "$proc_rc" != 0 ] || {
		printf '            the guard-taken pass exited 0; the shipped one exits %s, and 0 here means\n' "$proc_rc1" >&2
		printf '            set -e never saw the failure, so the two runs are not the pair described.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'control: the guard off, and B is never reached' 'the same fixture without the guard: B is never reached' proc_guard_is_the_difference

printf '        note: the third control is the one #263 described. Its journal ends at A (exit %s),\n' "$proc_rc"
printf '        while the shipped dispatcher reaches B with the same failing session. So the property\n'
printf '        "the pass continued past the quarantine" is held by TWO lines -- tree_stop returning 0\n'
printf '        on a rescue, and the `|| rc_tick=$?` that keeps a spent tick from ending the pass.\n'

# ------------------------------------------------------------------ the ceiling that ignores TERM (#383)
#
# #383: `timeout --signal=TERM --kill-after=…` has two deaths and the harness had exercised one. A
# tick that dies OF TERM exits 124 at the deadline; a tick that traps TERM exits nothing -- it sits
# there until --kill-after escalates to SIGKILL and `timeout` reports 137 -- and a `timeout` with no
# --kill-after sits there forever, holding the lock, the queue and the pass budget behind one dead
# unit. Neither the first behaviour nor the second had a session in this file that produced it:
# `trap '' TERM` occurred zero times, and the one journal sentence an operator reads for a killed
# tick explained 124 and fell silent about the escalated death it would print beside `exit=137`.
# So this section grows the runtime stub two arms (stall: trap TERM; hang: sleep under default
# TERM, the 124 case), runs each through the shipped supervisor with a 5 s ceiling and a 2 s grace,
# and pins all three parentheticals TICK-FAILED now prints -- 124, 137, and the neither -- with a
# control per sentence: the wording rewritten back to the old annotation, and the `--kill-after`
# argument deleted. The 20 s bound on the deleted-knob run is the control's own evidence: shipped,
# the box is done in ~10 s; mutant, nothing ends the tick until the outer `timeout` ends the pass.
#
# The pair of numbers the legs read as needles (`5s`, `2s`) come from the env the run sets, not
# from common.sh's defaults -- the same bargain as `budget_default`'s reading above: a needle that
# re-spells a shipped default keeps passing the day somebody moves it.

# -- The 137 leg: a tick that traps TERM, run under the shipped escalation.
proc_new stall-shipped
proc_plant
proc_ps=$proc_planted
proc_tick_stalls=unclaimed:900
proc_tick_timeout=5
proc_tick_kill_after=2
proc_pass_timeout=30
proc_run stall-1
proc_jk=$proc_journal
proc_tk=$proc_ticks
proc_tick_stalls=''
proc_tick_timeout=''
proc_tick_kill_after=''
proc_pass_timeout=''

proc_stall_escaped() {
	[ "${proc_ps:-0}" = 2 ] || {
		printf '            the stalled fixture tree has %s dirty path(s), not the two the fail\n' "${proc_ps:-nothing}" >&2
		printf '            family above plants, so the preserved-work mirror is not in its state.\n' >&2
		return 1
	}
	# Premise, from the second proof: a session for 900 was really opened, so the death below is a
	# tick that ran and would not stop -- not a tick that never started for an unrelated reason.
	grep -qF -- 'factory unclaimed:900' "$proc_tk" || {
		printf '            no session was ever opened for unit A, so nothing here outlived a\n' >&2
		printf '            ceiling; the stub arm never ran.\n' >&2
		sed 's/^/              /' "$proc_jk" | cut -c1-150 >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jk" 'TICK-START unclaimed:900')" ] || {
		printf '            unit A never got its TICK-START, so the journal below describes a pass\n' >&2
		printf '            that did not attempt the tick this leg is about.\n' >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jk" 'TICK-FAILED unclaimed:900 exit=137')" ] || {
		printf '            a tick that trapped TERM did not arrive as 137 -- measured on this box\n' >&2
		printf '            (trap TERM under --kill-after=2 with a 5s ceiling dies at 7s with 137),\n' >&2
		printf '            so either the escalation is gone or the stub stopped ignoring TERM:\n' >&2
		sed 's/^/              /' "$proc_jk" | cut -c1-150 >&2
		return 1
	}
	# The sentence itself, values and all: ceiling, grace, SIGKILL, and the reason an operator
	# needs -- the tick would not stop. This is the sentence #383 says did not exist.
	[ -n "$(proc_journal_line "$proc_jk" 'exit=137 (the 5s ceiling, then 2s ignoring TERM, then SIGKILL')" ] || {
		printf '            exit=137 arrived without naming the escalation it reports: the parenthetical\n' >&2
		printf '            must carry the ceiling and the grace from the run env (5s, 2s), and SIGKILL.\n' >&2
		proc_journal_line "$proc_jk" 'TICK-FAILED unclaimed:900' | cut -c1-200 >&2
		return 1
	}
	# And the other sentence is NOT there: 137 is not a TERM death, and a line that explains both
	# codes on every death explains nothing.
	if [ -n "$(proc_journal_line "$proc_jk" 'exit=137 (the 5s ceiling: TERM landed')" ]; then
		printf '            the 124 sentence was printed for an escalated death; the two codes are\n' >&2
		printf '            two events and #383 was filed exactly because they read as one.\n' >&2
		return 1
	fi
	# The blast radius #383 claims is gone: the dead unit spends its own turn and the pass. B is
	# reached, the pass reaches END, and nothing deferred on the budget.
	[ -n "$(proc_journal_line "$proc_jk" 'TICK-START unclaimed:901')" ] || {
		printf '            the escalated tick ate the pass: unit B never started, which is the\n' >&2
		printf '            outage shape -- a wedged unit behind which the queue stops.\n' >&2
		sed 's/^/              /' "$proc_jk" | cut -c1-150 >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jk" 'END rc=4 ticks_started=2')" ] || {
		printf '            the pass did not end as one dead unit plus one clean tick (END rc=4\n' >&2
		printf '            ticks_started=2); what it ended as is in the tail:\n' >&2
		tail -n 6 "$proc_jk" | cut -c1-160 >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_jk" 'pass budget')" ]; then
		printf '            a 7s escalation inside a 120s budget deferred something on the budget.\n' >&2
		return 1
	fi
	return 0
}
proc_leg 'a tick that ignores SIGTERM is killed at ceiling+grace' 'exit=137, the sentence names TERM ignored and SIGKILL, B is still ticked, END rc=4 ticks_started=2' proc_stall_escaped

# -- The 124 leg: same ceiling, default TERM handling. The boring death, now in words too, because
# the sentence that replaces the old annotation has to be seen printing the RIGHT thing for the
# code the old annotation named.
proc_new hang-shipped
proc_plant
proc_ph=$proc_planted
proc_tick_hangs=unclaimed:900
proc_tick_timeout=5
proc_tick_kill_after=2
proc_pass_timeout=30
proc_run hang-1
proc_jh=$proc_journal
proc_tick_hangs=''
proc_tick_timeout=''
proc_tick_kill_after=''
proc_pass_timeout=''

proc_hang_terminated() {
	[ "${proc_ph:-0}" = 2 ] || {
		printf '            the hanging fixture tree has %s dirty path(s), not two.\n' "${proc_ph:-nothing}" >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jh" 'TICK-FAILED unclaimed:900 exit=124 (the 5s ceiling: TERM landed')" ] || {
		printf '            the TERM death did not arrive as 124 with the ceiling named from the run\n' >&2
		printf '            env (5s) -- measured on this box: default TERM under the same timeout\n' >&2
		printf '            dies at 5s with 124. What the journal actually says:\n' >&2
		proc_journal_line "$proc_jh" 'TICK-FAILED unclaimed:900' | cut -c1-200 >&2
		sed 's/^/              /' "$proc_jh" | cut -c1-150 >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_jh" 'ignoring TERM')" ]; then
		printf '            an escalation sentence on a death that never escalated: TERM landed and\n' >&2
		printf '            the tick died of it at the ceiling.\n' >&2
		return 1
	fi
	[ -n "$(proc_journal_line "$proc_jh" 'END rc=4 ticks_started=2')" ] || {
		printf '            the boring ceiling death still has to spend one unit, not the pass.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'the TERM death says TERM landed at the ceiling' 'exit=124 with the 5s ceiling named, no escalation claim, END rc=4 ticks_started=2' proc_hang_terminated

# -- The third parenthetical, witnessed by the fail family's own run: its journal was written by
# the shipped file above, so `exit=1` already travelled through the new `case` and must have come
# out naming BOTH codes as not-this-death. Zero extra runtime, and it refuses a `case` that
# annotates only the two ceiling codes and leaves an ordinary failure with a bare number.
proc_ceiling_arm_speaks_of_other_deaths() {
	[ -n "$(proc_journal_line "$proc_jf" 'TICK-FAILED unclaimed:900 exit=1 (not a ceiling death')" ] || {
		printf '            the failed-tick fixture above ran under the shipped file and its exit=1\n' >&2
		printf '            line does not say "not a ceiling death": the `*)` arm is unreachable or\n' >&2
		printf '            the fail journal is not the shipped run this section believes it is.\n' >&2
		proc_journal_line "$proc_jf" 'TICK-FAILED unclaimed:900' | cut -c1-200 >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jf" '124 is TERM at the 30s ceiling; 137 is SIGKILL after TERM was ignored')" ] || {
		printf '            the neither-death sentence must name both ceiling codes and what each\n' >&2
		printf '            means, at the ceiling that run actually used (30s).\n' >&2
		return 1
	}
	return 0
}
proc_leg 'a non-ceiling death is named as one' "the fail family's exit=1 line says not-a-ceiling-death and explains 124 and 137" proc_ceiling_arm_speaks_of_other_deaths

# -- Control one: the wording. The shipped sentence deleted back to the shape #383 was filed
# against -- a 124 annotation, whatever code arrives beside it. Same stall stub, same env; only the
# sentence differs. If the legs above can pass on this mutant, they were never pinning the sentence.
proc_new stall-wording
proc_mutate_factory \
	'log_event "TICK-FAILED $unit exit=$status ($ceiling_note) see $(basename -- "$log") :: ${reason:-the tick wrote nothing}"' \
	'	log_event "TICK-FAILED $unit exit=$status (124 means the ${FACTORY_TICK_TIMEOUT}s ceiling, MUTANT-383W) see $(basename -- "$log")"' ||
	proc_wording_planted=0
proc_plant
proc_tick_stalls=unclaimed:900
proc_tick_timeout=5
proc_tick_kill_after=2
proc_pass_timeout=30
proc_run stall-2
proc_jw=$proc_journal
proc_tick_stalls=''
proc_tick_timeout=''
proc_tick_kill_after=''
proc_pass_timeout=''

proc_wording_control_bites() {
	if [ "${proc_wording_planted:-1}" = 0 ]; then
		printf '            the wording mutant did not plant, so its journal is shipped code and its\n' >&2
		printf '            silence about the escalation sentence proves nothing.\n' >&2
		return 1
	fi
	[ -n "$(proc_journal_line "$proc_jw" 'MUTANT-383W')" ] || {
		printf '            the mutant run did not print its own sentence -- unit A did not die under\n' >&2
		printf '            this box, so it is not the same fixture as the leg it controls:\n' >&2
		sed 's/^/              /' "$proc_jw" | cut -c1-150 >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_jw" 'ignoring TERM')" ]; then
		printf '            the old-style sentence still printed "ignoring TERM" somehow, so the 137\n' >&2
		printf '            leg is not pinning the shipped case:\n' >&2
		proc_journal_line "$proc_jw" 'TICK-FAILED unclaimed:900' | cut -c1-200 >&2
		return 1
	fi
	# The mutant dies too -- exit=137 is still there, unexplained, exactly as #383 described it.
	[ -n "$(proc_journal_line "$proc_jw" 'exit=137 (124 means the 5s ceiling')" ] || {
		printf '            the mutant did not reproduce the filed shape (a 124 annotation beside\n' >&2
		printf '            exit=137): what it printed is above, and the leg it controls is a lie\n' >&2
		printf '            about the difference between the two sentences.\n' >&2
		return 1
	}
	return 0
}
proc_leg 'control: the old sentence cannot pass the 137 leg' 'same stall, wording mutant: 137 arrives and NOTHING names TERM-ignored-or-SIGKILL' proc_wording_control_bites

# -- Control two: the knob. Delete `--kill-after=…` from the shipped timeout and the escalated tick
# is never reaped: the inner timeout waits its forever, the pass never reaches TICK-FAILED, and
# unit B never starts. The pass bound (20 s) is the clock this control reads -- shipped, the same
# fixture exits in ~10 s; mutant, only the outer timeout ends the pass, which is the #383 outage
# in miniature: one wedged unit, budget and queue held behind it.
proc_new stall-nokill
proc_mutate_factory \
	'timeout --signal=TERM --kill-after="$FACTORY_TICK_KILL_AFTER" "$FACTORY_TICK_TIMEOUT" \' \
	'	timeout --signal=TERM "$FACTORY_TICK_TIMEOUT" \ # MUTANT-383K' ||
	proc_knob_planted=0
proc_plant
proc_tick_stalls=unclaimed:900
proc_tick_timeout=5
proc_tick_kill_after=2
proc_pass_timeout=20
proc_run stall-3
proc_jn=$proc_journal
proc_tkn=$proc_ticks
proc_tick_stalls=''
proc_tick_timeout=''
proc_tick_kill_after=''
proc_pass_timeout=''

proc_knob_control_bites() {
	if [ "${proc_knob_planted:-1}" = 0 ]; then
		printf '            the knob mutant did not plant, so the run below is shipped code.\n' >&2
		return 1
	fi
	grep -qF -- 'factory unclaimed:900' "$proc_tkn" || {
		printf '            no session for unit A: the mutant box hung before the tick, so its\n' >&2
		printf '            silence about TICK-FAILED is not the mutant waiting its forever.\n' >&2
		return 1
	}
	[ -n "$(proc_journal_line "$proc_jn" 'TICK-START unclaimed:900')" ] || {
		printf '            the mutant box never started unit A.\n' >&2
		return 1
	}
	if [ -n "$(proc_journal_line "$proc_jn" 'TICK-FAILED unclaimed:900')" ]; then
		printf '            the kill-after-less pass FAILED unit A anyway -- it cannot, nothing is\n' >&2
		printf '            killing it -- which means something else ended the tick and the control\n' >&2
		printf '            is measuring that something, not the knob:\n' >&2
		proc_journal_line "$proc_jn" 'TICK-FAILED unclaimed:900' | cut -c1-200 >&2
		return 1
	fi
	if [ -n "$(proc_journal_line "$proc_jn" 'TICK-START unclaimed:901')" ]; then
		printf '            B started behind a never-reaped tick: then the budget, not the knob,\n' >&2
		printf '            is what frees the queue, and the legs above are credited wrongly.\n' >&2
		return 1
	fi
	case "$proc_rc" in
	(124 | 137) : ;;
	*)
		printf '            the kill-after-less pass exited %s, not an outer-timeout code: shipped\n' "$proc_rc" >&2
		printf '            it must exit 0-ish inside ~10 s, and only the outer bound ends the\n' >&2
		printf '            mutant. Check the timing assumption before believing either run.\n' >&2
		sed 's/^/              /' "$proc_jn" | cut -c1-150 >&2
		return 1
		;;
	esac
	return 0
}
proc_leg 'control: without kill-after the wedged tick holds the pass' 'same stall, knob deleted: no TICK-FAILED, no B, the pass ends only by the 20s outer bound' proc_knob_control_bites

# One-line arithmetic for whoever reads this at 3 a.m.: the shipped stall box above ran
# ceiling(5)+grace(2)+B(≈1s) and ENDed itself; the mutant box needed the outer 20 s. Those two
# durations are the whole difference between a wedged unit and a wedged queue.
printf '        note: the stall fixture dies at ceiling+grace shipped (~7s of the 30s bound) and\n'
printf '        survives its 20s bound with the knob deleted -- the leg and its control differ by\n'
printf '        one argument on one line, the way this section was scoped for.\n'
printf 'factory/selftest.sh: %d passed, %d failed  (fixture root %s on %s, git %s)
' "$pass" "$fail" "$work" "$(stat -f -c %T -- "$work")" "$(git --version | sed 's/^git version //')"
reached_verdict=1
[ "$fail" -ne 0 ] && exit 1
exit 0
