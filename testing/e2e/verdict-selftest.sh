#!/usr/bin/env bash
# verdict-selftest.sh -- pins the e2e verdict ladder and the two-signal rule (#529).
#
# Why this file exists. #529: the verdict ladder in e2e.sh tested the no-terminal branch
# before the confirmation branch, and that branch is set independently of whether the lock
# ever confirmed -- so every headless run (ssh without a tty, a guest agent, a future CI
# job) printed "INCONCLUSIVE: it locked and confirmed ..." on runs whose own transcript said
# NOT CONFIRMED. Measured on the first headless run of the harness: three consecutive runs
# where the polling loop's own line, the daemon's lock.unconfirmed audit record and the audit
# counter all said unconfirmed, and the verdict line said confirmed.
#
# The ladder only ran inside the harness, and the harness needs a desktop, logind, root and
# an operator to type a password -- so nothing in the tree could catch it. This test needs
# none of them: it sources the real lib.sh (the shipped functions, not copies), stubs the
# two signals the verdict's inputs come from -- locker_pid and loginctl, as #529 names them
# -- drives the judgment path in the harness's own order, and asserts the verdict text for
# every shape of run. The wiring pins at the bottom keep e2e.sh on the shared functions:
# re-inline the ladder there and this test goes red.
#
# Run: bash testing/e2e/verdict-selftest.sh. `make verify` runs it. No desktop, no root,
# no network, no screen locking: the two commands that would reach the machine are stubbed.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)

# The directive path is relative to where CI runs shellcheck (the repository root),
# which is the only place the file can be found without a --source-path flag.
# shellcheck source=testing/e2e/lib.sh
. "$HERE/lib.sh"

pass=0
fail=0

ok() {
	pass=$((pass + 1))
}

no() {
	fail=$((fail + 1))
	printf 'FAIL: %s\n' "$1" >&2
}

# ---------------------------------------------------------------- the stubbed machine
#
# The two signals, stubbed exactly as #529 names them. HINT is what the stub loginctl
# reports for LockedHint; LOCKER is what the stub locker_pid reports as the pid of the
# running locker. Both empty is the shape the confirmation loop cannot escape on Plasma 6
# Wayland today (#530): the hint rises, but the locker's parent is kwin_wayland rather than
# ksmserver, so the trusted_exe rule returns nothing and the run never confirms.

HINT=no
LOCKER=""

loginctl() {
	case ${1:-} in
	show-session) printf '%s\n' "$HINT" ;;
	*) return 1 ;;
	esac
}

locker_pid() {
	[ -n "$LOCKER" ] || return 1
	printf '%s\n' "$LOCKER"
}

# judge_run <relocked-state> -- the harness's judgment path in the harness's own order:
# read both signals through the stubbed commands, apply the two-signal rule, come down the
# ladder. lock_confirmed and verdict_for are the shipped functions from lib.sh; this driver
# mirrors e2e.sh's bookkeeping (locked is yes only when both signals agreed) and nothing
# else, so the judgment under test is the shipped judgment.
judge_run() {
	local relocked=${1:-} hint locker locked=""
	hint=$(loginctl show-session 1 -p LockedHint --value)
	locker=$(locker_pid 1000)
	if lock_confirmed "$hint" "$locker"; then
		locked=yes
	fi
	verdict_for "$locked" "$relocked"
}

# ------------------------------------------------- the two-signal rule, directly
#
# Both signals or neither counts; a forged hint and a locker without a hint are both
# unconfirmed. lock_confirmed is the rule e2e.sh's two polling loops ask.

if lock_confirmed yes 123; then ok; else no "lock_confirmed yes+locker must confirm"; fi
if lock_confirmed yes ""; then
	no "lock_confirmed yes+no locker must NOT confirm: a hint with no locker is a claim, not a measurement (#29)"
else ok; fi
if lock_confirmed no 123; then
	no "lock_confirmed no+locker must NOT confirm"
else ok; fi
if lock_confirmed "" ""; then
	no "lock_confirmed with nothing must NOT confirm"
else ok; fi

# ------------------------------------------------- never confirmed, no terminal
#
# The #529 shapes. Headless means the re-lock step is skipped, and the verdict must say
# the lock never confirmed whatever else was skipped -- it must not claim a confirmation.

# Shape 1: the incident itself. Plasma 6 Wayland (#530): the hint rises, locker_pid
# returns nothing, and there is no terminal to ask at.
HINT=yes
LOCKER=""
got=$(judge_run skipped)
case $got in
FAIL:*) ok ;;
*) no "headless, hint=yes but no locker: want a FAIL verdict, got \"$got\"" ;;
esac
case $got in
*confirmed*) no "headless, hint=yes but no locker: the verdict claims a confirmation its run never measured: \"$got\"" ;;
esac

# Shape 2: the hint never rises either. Same verdict: nothing claimed.
HINT=no
LOCKER=""
got=$(judge_run skipped)
case $got in
FAIL:*) ok ;;
*) no "headless, hint=no: want a FAIL verdict, got \"$got\"" ;;
esac
case $got in
*confirmed*) no "headless, hint=no: the verdict claims a confirmation its run never measured: \"$got\"" ;;
esac

# Shape 3: a terminal is present, the lock never confirmed. The FAIL rung this ladder was
# always written to produce, now reachable from every shape.
HINT=no
LOCKER=""
got=$(judge_run "")
case $got in
FAIL:*) ok ;;
*) no "tty, never confirmed: want a FAIL verdict, got \"$got\"" ;;
esac
case $got in
*confirmed*) no "tty, never confirmed: the verdict claims a confirmation: \"$got\"" ;;
esac

# Shape 4: the forged hint alone -- LockedHint=yes with no locker running. That is #29's
# attack, not a lock, and the verdict must not take it for one.
HINT=yes
LOCKER=""
got=$(judge_run "")
case $got in
FAIL:*) ok ;;
*) no "tty, forged hint with no locker: want a FAIL verdict, got \"$got\"" ;;
esac
case $got in
*confirmed*) no "tty, forged hint with no locker: the verdict claims a confirmation: \"$got\"" ;;
esac

# ------------------------------------------------- confirmed, and the rest of the ladder
#
# The shapes the ladder existed for, pinned byte-for-byte so a reorder that changes a
# confirmed run's wording is also caught.

# Shape 5: confirmed, no terminal. The acceptance criterion: this still reads INCONCLUSIVE
# with the re-lock step named as skipped, exactly as before #529 -- the honesty the
# no-terminal branch was written for is a honesty about a CONFIRMED lock only.
HINT=yes
LOCKER=4242
want="INCONCLUSIVE: it locked and confirmed, but the re-lock step was skipped for want of a terminal."
got=$(judge_run skipped)
if [ "$got" = "$want" ]; then ok; else no "confirmed, headless: want \"$want\", got \"$got\""; fi

# Shape 6: confirmed and re-locked.
HINT=yes
LOCKER=4242
want="PASS: the screen locked, was confirmed by both signals, and re-locked after the unlock."
got=$(judge_run yes)
if [ "$got" = "$want" ]; then ok; else no "confirmed and re-locked: want \"$want\", got \"$got\""; fi

# Shape 7: confirmed, the re-lock never seen within 40s.
HINT=yes
LOCKER=4242
want="PARTIAL: it locked and confirmed, but did not re-lock within 40s."
got=$(judge_run "")
if [ "$got" = "$want" ]; then ok; else no "confirmed, not re-locked: want \"$want\", got \"$got\""; fi

# ------------------------------------------------- the wiring: e2e.sh stays on the library
#
# The functions under test are only as good as the call sites. Two pins: e2e.sh must emit
# its verdict through verdict_for with the run's own locked/relocked state, and it must not
# carry the verdict claim strings itself -- those live in verdict_for and nowhere else, so
# a re-inlined ladder shows up here as a red test rather than as a transcript.

# The pattern is single-quoted on purpose: the backslashed dollars must reach grep as
# literal dollar signs matching e2e.sh's `"$locked"`, not expand here. Nothing in it wants
# expansion.
# shellcheck disable=SC2016
if grep -Eq 'verdict_for "\$locked" "\$relocked"' "$HERE/e2e.sh"; then
	ok
else
	no "e2e.sh does not call verdict_for with \$locked and \$relocked: the verdict has left the shared ladder"
fi

if grep -q 'locked and confirmed\|confirmed by both signals' "$HERE/e2e.sh"; then
	no "e2e.sh carries a verdict claim string: the ladder belongs to verdict_for in lib.sh (#529)"
else
	ok
fi

# Same reason as the pin above: the backslashed dollars must reach grep as literal dollar
# signs, not expand here.
# shellcheck disable=SC2016
if grep -Eq 'transcript_contradiction "\$locked" "\$relocked"' "$HERE/e2e.sh"; then
	ok
else
	no "e2e.sh does not call transcript_contradiction with \$locked and \$relocked: the transcript has no self-check"
fi

# And the same reason once more: the window compares two timestamp frames -- the Z-stamped
# UTC instant the run opens on and the local RFC3339Nano the daemon stamps its events
# with -- and a string-prefix comparison reads the two frames' digits against each other
# (measured dead west of UTC and false east of it, at 00d260d2). Both blocks that compare
# them parse instants; a block that has fallen back to string prefixes is red here rather
# than dead in a timezone.
if grep -q 'fromisoformat' "$HERE/lib.sh" && grep -q 'fromisoformat' "$HERE/e2e.sh"; then
	ok
else
	no "lib.sh's contradiction block or e2e.sh's step-6 block does not parse timestamps as instants: the window compares two frames as strings again"
fi

# ------------------------------------------------- the transcript's own contradiction check
#
# The transcript is the file that holds both measurements -- the verdict line and the
# evidence the verdict was judged on -- so it carries its own check (#529's scope). The
# fixtures are files in a throwaway directory: the function reads the transcript and the
# audit, never the machine.

WORK=$(mktemp -d) || {
	printf 'verdict-selftest: cannot make a work directory\n' >&2
	exit 1
}
trap 'rm -rf "$WORK"' EXIT

# Shape: the FAIL verdict above a page that says NOT CONFIRMED. The page agrees with
# itself -- this is the fixed shape of the incident, not the defect.
printf 'NOT CONFIRMED after 48s -- LockedHint=yes locker=none\n' >"$WORK/t1"
: >"$WORK/a1"
out=$(transcript_contradiction "" skipped "$WORK/t1" "$WORK/a1" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "FAIL verdict above a NOT CONFIRMED page is consistent, got \"$out\""
fi

# Shape: a confirming verdict above the same page. The shipped ladder cannot produce
# this pair -- that is the fix -- but the check exists for the file, not for the ladder:
# a future regression that breaks the pairing is caught here, on the page.
out=$(transcript_contradiction yes yes "$WORK/t1" "$WORK/a1" "2026-12-11T00:00:00Z")
if [ -n "$out" ]; then
	ok
else
	no "a confirming verdict above a NOT CONFIRMED page must be caught"
fi

# Shape: a confirming verdict above a clean page and a clean audit. Consistent.
printf 'PASS: the screen locked\n' >"$WORK/t2"
printf '{"at":"2026-12-11T00:00:05Z","kind":"lockout.entered"}\n{"at":"2026-12-11T00:00:06Z","kind":"lock.asserted"}\n' >"$WORK/a2"
out=$(transcript_contradiction yes "" "$WORK/t2" "$WORK/a2" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "a confirming verdict above a clean page is consistent, got \"$out\""
fi

# Shape: the incident's own combination -- a confirming verdict, and an audit holding
# lock.unconfirmed inside the run's window. The page refutes the verdict.
printf 'PASS: the screen locked\n' >"$WORK/t3"
printf '{"at":"2026-12-11T00:00:05Z","kind":"lock.unconfirmed"}\n' >"$WORK/a3"
out=$(transcript_contradiction yes yes "$WORK/t3" "$WORK/a3" "2026-12-11T00:00:00Z")
case $out in
*lock.unconfirmed*) ok ;;
*) no "an in-window lock.unconfirmed must refute a confirming verdict, got \"$out\"" ;;
esac

# Shape: lock.unconfirmed BEFORE the window. The file is shared across runs on the box,
# so that event is another run's evidence and must not refute this one.
printf 'PASS: the screen locked\n' >"$WORK/t4"
printf '{"at":"2026-12-10T23:59:59Z","kind":"lock.unconfirmed"}\n' >"$WORK/a4"
out=$(transcript_contradiction yes yes "$WORK/t4" "$WORK/a4" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "an out-of-window lock.unconfirmed is another run's evidence, got \"$out\""
fi

# Shape: the daemon's own stamp -- local RFC3339Nano with the box's offset, not the
# fixture's Z -- and IN this run's window: 2026-12-10T19:30:00.123456789-05:00 is
# 2026-12-11T00:30:00Z, half an hour after the window opens. A string-prefix
# comparison reads the -05:00 digits against the Z window and misses it, so the
# refutation dies everywhere west of UTC (measured at 00d260d2, PR #534's
# re-review). The instant comparison must catch it.
printf 'PASS: the screen locked\n' >"$WORK/t5"
printf '{"at":"2026-12-10T19:30:00.123456789-05:00","kind":"lock.unconfirmed"}\n' >"$WORK/a5"
out=$(transcript_contradiction yes yes "$WORK/t5" "$WORK/a5" "2026-12-11T00:00:00Z")
case $out in
*lock.unconfirmed*) ok ;;
*) no "an in-window lock.unconfirmed in the daemon's own -05:00 shape must refute a confirming verdict, got \"$out\"" ;;
esac

# Shape: the same daemon stamp east of UTC, and OUT of this run's window:
# 2026-12-11T00:59:59.000000001+01:00 is 2026-12-10T23:59:59Z, a second before the
# window opens -- another run's evidence. A string-prefix comparison reads it inside
# the window and contradicts a healthy run; the instant comparison must keep it out.
printf 'PASS: the screen locked\n' >"$WORK/t6"
printf '{"at":"2026-12-11T00:59:59.000000001+01:00","kind":"lock.unconfirmed"}\n' >"$WORK/a6"
out=$(transcript_contradiction yes yes "$WORK/t6" "$WORK/a6" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "an out-of-window lock.unconfirmed in the daemon's own +01:00 shape is another run's evidence, got \"$out\""
fi

# Shape: an event whose timestamp will not name an instant -- garbage, naive (no
# offset to place it in), or absent. Absent, it refutes nothing: the window
# attributes instants, and an unattributable event is not evidence this run made.
printf 'PASS: the screen locked\n' >"$WORK/t7"
printf '{"at":"not-a-time","kind":"lock.unconfirmed"}\n{"kind":"lock.unconfirmed"}\n{"at":"2026-12-11T00:00:05","kind":"lock.unconfirmed"}\n' >"$WORK/a7"
out=$(transcript_contradiction yes yes "$WORK/t7" "$WORK/a7" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "an unattributable lock.unconfirmed refutes nothing, got \"$out\""
fi

# Shape: no audit file at all. Absence is not a refutation: the check is for the page
# contradicting itself, not for the daemon having logged something.
printf 'PASS: the screen locked\n' >"$WORK/t8"
out=$(transcript_contradiction yes yes "$WORK/t8" "$WORK/absent-audit" "2026-12-11T00:00:00Z")
if [ -z "$out" ]; then
	ok
else
	no "a missing audit file is not a refutation, got \"$out\""
fi

# ------------------------------------------------- the tally

printf 'verdict-selftest: %s ok, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
