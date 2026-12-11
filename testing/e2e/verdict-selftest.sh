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

# ------------------------------------------------- the tally

printf 'verdict-selftest: %s ok, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
