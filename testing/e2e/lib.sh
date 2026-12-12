#!/usr/bin/env bash
# lib.sh -- the checks both e2e scripts need, kept in one file on purpose.
#
# Sourced, not run. Everything here answers a question about the machine rather than about
# this repository, and the answers have to agree with each other: e2e.sh and forge-hint.sh
# both ask "is a locker running for this uid", and two copies of that rule are how one of
# them ends up printing a verdict the other would refuse.
#
# The locker rule is a copy of internal/platform/locker.go's three requirements, and it is a
# copy for a reason worth stating. The obvious alternative -- ask the daemon, which already
# implements them -- would make the harness's second signal come from the same code whose
# behaviour is under test: a buggy corroborator would agree with itself and the transcript
# would still say PASS. The harness is the independent reading. What must not drift is the
# rule, so it lives here once, with the Go file named as its source and the reason each
# requirement exists written next to it.
#
# shellcheck shell=bash
#
# Linted as part of CI's pinned shellcheck job. It is sourced rather than executed, so nothing here
# runs on its own and every function is answerable about a machine, not about this repository.

# not_writable_by <path> <uid> -- could this uid have put these bytes here?
#
# Owned by them is disqualifying on its own: they chose the contents. Group- or
# world-writable is equally disqualifying, because a binary anybody can append to is a binary
# they can change without touching its owner. A root-owned 0755 file under /usr passes both,
# which is the real desktop.
#
# This is the requirement that does the work. argv[0] is whatever the caller passed to execve
# and /proc/<pid>/exe only says which file is running, so without it an impostor needs a
# binary merely *named* kscreenlocker_greet -- and the session user can put one anywhere they
# own, which is exactly what locker.go's comment says the check is for.
not_writable_by() {
	local f=$1 u=$2 owner mode
	owner=$(stat -c '%u' -- "$f" 2>/dev/null) || return 1
	mode=$(stat -c '%a' -- "$f" 2>/dev/null) || return 1
	[ "$owner" != "$u" ] || return 1
	# %a is octal digits, possibly four (a setuid 4755). 8# forces octal regardless.
	[ $((8#$mode & 8#22)) -eq 0 ] || return 1
	return 0
}

# trusted_exe <pid> <program> <uid> -- is this pid running <program>, from a file the uid
# could not have written? Both the file and the directory holding it have to pass, because a
# writable directory lets the uid replace the file under a name they do not own.
trusted_exe() {
	local pid=$1 want=$2 uid=$3 exe dir
	[ -n "$pid" ] || return 1
	exe=$(readlink -- "/proc/$pid/exe" 2>/dev/null) || return 1
	# The kernel appends " (deleted)" when the file was unlinked or replaced under a running
	# process. The bytes at that path are gone, so nothing about them can be vouched for.
	case $exe in *" (deleted)") return 1 ;; esac
	[ "${exe##*/}" = "$want" ] || return 1
	not_writable_by "$exe" "$uid" || return 1
	dir=${exe%/*}
	[ -n "$dir" ] || return 1
	not_writable_by "$dir" "$uid"
}

# locker_pid <uid> [session-type] -- the pid of a locker running as <uid>, and nothing if
# there is none.
#
# Why not pgrep: `pgrep -f 'kscreenlocker_greet|gsd-screensaver'` matches command LINES, so
# any shell whose argv merely contains that pattern -- a wrapper, a `bash -c`, an editor with
# the string in its buffer -- reports a locker that does not exist. Measured on the
# development host: two matches, both shells. `pgrep -x kscreenlocker_greet` can never match
# at all: it compares against comm, which the kernel holds to 15 characters and the binary's
# name is 19, and pgrep says so itself.
#
# Three requirements, in the order locker.go applies them, and the uid comes first because it
# is the cheapest read and it discards the whole machine except the session being locked:
#
#   1. the process runs as the uid whose lock is being judged. Without it a root harness walks
#      every process on the box and a sibling account's locker confirms the target's lockout --
#      on the two-account machine this tool is for, that attributes one child's lockout to
#      another.
#   2. the executable the kernel started is the expected program, from a file and directory the
#      uid cannot write.
#   3. for the KDE locker, its parent is the one this session type's rule accepts, passing
#      requirement 2 as well: ksmserver on an X11 session, kwin_wayland on a Wayland one. The
#      session manager spawns the locker on X11; on Wayland the compositor does (#530,
#      measured 2026-12-02). Requiring both halves makes the check about a process tree rather
#      than one name -- two execve calls as the session user produce a tree whose names are
#      both lies.
#
# The session type is the optional second argument, and only the Wayland rule keys on it:
# ksmserver is the measured parent on every session type, kwin_wayland was measured on a
# Wayland seat and nowhere else, so an empty type -- a session whose type could not be read --
# takes the ksmserver-only rule and fails closed on the unmeasured shape. This mirrors
# locker.go's parentNameIsAccepted; if the two ever disagree, the Go file is the source.
#
# The GNOME locker has no measured parent, so requirement 3 is not applied to it and the
# answer says so rather than implying the same strength. That asymmetry is a fact about what
# has been observed on hardware, not a shortcut.
locker_pid() {
	local want_uid=${1:-} want_type=${2:-} p uid exe name ppid pexe ppidname
	[ -n "$want_uid" ] || {
		echo "locker_pid needs the uid whose locker to look for" >&2
		return 2
	}
	for p in /proc/[0-9]*; do
		uid=$(awk '/^Uid:/{print $2; exit}' "$p/status" 2>/dev/null) || continue
		[ "$uid" = "$want_uid" ] || continue
		exe=$(readlink -- "$p/exe" 2>/dev/null) || continue
		case $exe in *" (deleted)") continue ;; esac
		name=${exe##*/}
		case $name in
		kscreenlocker_greet)
			trusted_exe "${p##*/}" kscreenlocker_greet "$want_uid" || continue
			ppid=$(awk '/^PPid:/{print $2; exit}' "$p/status" 2>/dev/null) || continue
			# The parent's name is read from its resolved binary, not taken on
			# trust, and then the session-type rule is applied: ksmserver on every
			# type, kwin_wayland only on a Wayland one (#530). trusted_exe then
			# checks the same binary for the writability requirement 2 exists for.
			pexe=$(readlink -- "/proc/$ppid/exe" 2>/dev/null) || continue
			case $pexe in *" (deleted)") continue ;; esac
			ppidname=${pexe##*/}
			case $ppidname in
			ksmserver) ;;
			kwin_wayland) [ "$want_type" = wayland ] || continue ;;
			*) continue ;;
			esac
			trusted_exe "$ppid" "$ppidname" "$want_uid" || continue
			basename -- "$p"
			return 0
			;;
		gsd-screensaver)
			# No parent rule: nothing has been measured about which process spawns the
			# GNOME locker, and inventing a second signal to corroborate one is the rubber
			# stamp the threat model is entirely about.
			trusted_exe "${p##*/}" gsd-screensaver "$want_uid" || continue
			basename -- "$p"
			return 0
			;;
		esac
	done
	return 1
}

# locker_rule <name> -- which requirements a given locker name is judged by, for the
# transcript to say what was actually checked.
locker_rule() {
	case ${1:-} in
	kscreenlocker_greet)
		printf 'uid, /proc/exe plus file and directory writability, and a parent passing both: ksmserver (the X11 shape), or kwin_wayland on a Wayland session -- measured 2026-12-02, Plasma 6.6.7, Ubuntu 26.04.1 (#530); every other session type takes the ksmserver-only rule and fails closed\n'
		;;
	gsd-screensaver)
		printf 'uid and /proc/exe plus writability; no parent rule, because no GNOME parent has been measured\n'
		;;
	*) printf 'unknown locker %s\n' "${1:-}" ;;
	esac
}

# exe_name <pid> -- the basename of the executable the kernel started.
exe_name() {
	local e
	e=$(readlink -- "/proc/${1:-}/exe" 2>/dev/null) || return 1
	printf '%s\n' "${e##*/}"
}

# describe_exe <pid> -- the evidence the rule used, in the transcript next to the verdict that
# used it. A PASS that names a pid nobody can re-examine after the run says less than one that
# records which file was trusted and who owns it, because the ownership is the claim.
describe_exe() {
	local pid=${1:-} exe ppid
	exe=$(readlink -- "/proc/$pid/exe" 2>/dev/null) || {
		printf 'pid %s: no /proc/exe answer\n' "$pid"
		return 1
	}
	printf 'trusted exe : %s\n' "$exe"
	stat -c '  file        : uid %u (%U) mode %a' -- "$exe" 2>/dev/null
	stat -c '  directory   : uid %u (%U) mode %a' -- "${exe%/*}" 2>/dev/null
	ppid=$(awk '/^PPid:/{print $2; exit}' "/proc/$pid/status" 2>/dev/null)
	printf '  parent %s  : %s\n' "${ppid:-?}" "$(ps -o args= -p "${ppid:-0}" 2>/dev/null)"
}

# session_of [user] -- the graphical session id of the named user, or of whoever is running
# this. One awk rather than the five copies this replaces.
#
# The tty test is $7 != "" AND $7 != "-". loginctl prints a literal dash for a session with
# no tty, so a test for "not empty" is true for every user-class session: measured on the
# review host, all four user sessions matched such a filter, none had a tty, and three were
# remote ssh sessions. For the unprivileged forge that is not cosmetic -- picking a remote
# session over the desktop one forges a hint on a session that was never the subject, and the
# "no locker is running" it then reports is trivially true there.
session_of() {
	local u
	if [ $# -ge 1 ] && [ -n "$1" ]; then
		u=$(id -u "$1" 2>/dev/null) || return 1
	else
		u=$(id -u)
	fi
	loginctl list-sessions --no-legend 2>/dev/null |
		awk -v u="$u" '$2==u && $6=="user" && $7!="" && $7!="-" {print $1; exit}'
}

# session_type <session-id> -- the logind Type of this session (x11, wayland, tty, ...),
# or nothing if it cannot be read.
#
# The locker's parent rule is session-type aware (#530): kwin_wayland parents the greeter
# on a Wayland seat and ksmserver parents it on X11, so only the session's own Type can
# say which half of the rule applies. Callers pass the same session id the rest of the
# run judges, so the type cannot drift from the session it describes. An unreadable type
# stays empty, and locker_pid's empty-type branch takes the ksmserver-only rule -- the
# same failure direction the Go side takes.
session_type() {
	local sid=${1:-}
	[ -n "$sid" ] || {
		echo "session_type needs a session id" >&2
		return 2
	}
	loginctl show-session "$sid" -p Type --value 2>/dev/null
}

# daemon_pid -- the pid of a running `plock serve`, found by the executable the kernel
# started AND the subcommand in its argv.
#
# Matching the exe name alone lets a hand-run `plock status` during the measurement window
# pass for the daemon, and the harness would then report that the loop kept asserting on the
# strength of a process that never enforced anything.
daemon_pid() {
	local p exe cmd
	for p in /proc/[0-9]*; do
		exe=$(readlink -- "$p/exe" 2>/dev/null) || continue
		[ "${exe##*/}" = plock ] || continue
		cmd=$(tr '\0' ' ' <"$p/cmdline" 2>/dev/null) || continue
		case $cmd in *" serve "*) ;; *) continue ;; esac
		basename -- "$p"
		return 0
	done
	return 1
}

# ---------------------------------------------------------------- the verdict path
#
# The two functions below are the harness's judgment path, and they live here for one
# reason: a judgment that only exists inside e2e.sh's top level is a judgment no test can
# run, and the top level locks the operator's screen. e2e.sh and
# testing/e2e/verdict-selftest.sh both source this file, so the rule the verdict rests on
# and the ladder the verdict comes down have exactly one source, and the test drives the
# shipped code instead of a copy of it (#529: the ladder claimed a confirmation on runs
# that never confirmed it, and nothing in the tree could catch that).

# lock_confirmed <hint> <locker> -- the two-signal rule in one place.
#
# A session counts as confirmed locked only when logind reports LockedHint=yes AND a
# trusted locker is running for the uid being judged. Neither signal is enough alone: the
# hint is writable by the session user with no privilege (#29), so a hint with no locker is
# a claim, not a measurement; and a locker with no hint means the desktop never raised it,
# which on this harness is the same unconfirmed state. Both e2e.sh polling loops ask this.
lock_confirmed() {
	[ "${1:-}" = "yes" ] && [ -n "${2:-}" ]
}

# verdict_for <locked> <relocked> -- the e2e verdict ladder in one place. It echoes the
# verdict line; the caller says it.
#
# <locked> is yes when the confirmation polling saw both signals agree, empty otherwise.
# <relocked> is yes when the re-lock was seen after the unlock, empty when it was not, and
# "skipped" when there was no terminal to ask at.
#
# The ladder consults <locked> FIRST, whatever <relocked> holds: a run that never confirmed
# says so on every branch below it (#529). The no-terminal branch used to come first and
# printed "it locked and confirmed" without consulting <locked> at all, on runs whose own
# transcript said NOT CONFIRMED. The order is the fix, and verdict-selftest.sh pins both
# shapes so a future reorder cannot silently restore the claim.
verdict_for() {
	local locked=${1:-} relocked=${2:-}
	if [ -z "$locked" ]; then
		printf 'FAIL: the screen never reached LockedHint=yes with the locker running.\n'
	elif [ "$relocked" = "skipped" ]; then
		printf 'INCONCLUSIVE: it locked and confirmed, but the re-lock step was skipped for want of a terminal.\n'
	elif [ -n "$locked" ] && [ -n "$relocked" ]; then
		printf 'PASS: the screen locked, was confirmed by both signals, and re-locked after the unlock.\n'
	else
		printf 'PARTIAL: it locked and confirmed, but did not re-lock within 40s.\n'
	fi
}

# transcript_contradiction <locked> <relocked> <transcript> <audit> <run_start> -- the
# transcript checks itself. It is the file that holds both measurements: the verdict line
# and the evidence the verdict was judged on -- so a verdict that claims a confirmation
# the same page refutes is caught here rather than pasted as a finding (#529, whose
# scope asks for exactly this). Echoes the contradiction to say, or nothing when the
# page agrees with itself; the caller fails loud on anything echoed.
#
# Two refutations are checked, and only when the verdict claims a confirmation (a FAIL
# verdict claiming nothing has nothing to contradict):
#
#   * the transcript's own confirmation line. "NOT CONFIRMED after" is what the
#     polling loop says when both signals never agreed; a confirming verdict standing
#     above it is the page against itself.
#   * the audit, within the run's window. A lock.unconfirmed event at or after
#     <run_start> refutes a confirmation the way the incident's own audit did. The file
#     is shared across runs on the box, so the timestamp is the attribution: an event
#     before the window is another run's evidence and is not read.
#
# An audit that cannot be read refutes nothing -- the counter failing is not a
# measurement, and step 6 prints the audit either way.
transcript_contradiction() {
	local locked=${1:-} relocked=${2:-} transcript=$3 audit=${4:-} run_start=${5:-}
	case "$(verdict_for "$locked" "$relocked")" in
	FAIL:*) return 0 ;;
	esac
	if grep -q 'NOT CONFIRMED after' "$transcript"; then
		printf 'the verdict claims a confirmation, but this transcript says NOT CONFIRMED after 48s\n'
		return 0
	fi
	if [ -n "$run_start" ] && [ -f "$audit" ]; then
		local n
		# The window compares instants, not string prefixes: it opens on the Z-stamped
		# UTC instant `date -u` writes, and the daemon stamps its events with local
		# RFC3339Nano carrying the box's offset. A prefix comparison reads the two
		# frames' digits against each other -- west of UTC an in-window event reads
		# before the window and the refutation dies silently, east of UTC a prior
		# run's event reads inside it and contradicts a healthy run (both measured at
		# 00d260d2, PR #534's re-review). So both sides parse to aware instants, and
		# anything that will not parse -- garbage, naive, absent -- is absent, the
		# same rule an unreadable audit file gets. The step-6 block in e2e.sh mirrors
		# this one; a change here is a change there.
		n=$(python3 - "$audit" "$run_start" <<'PY'
import json, sys
from datetime import datetime

def instant(s):
	try:
		dt = datetime.fromisoformat(str(s).replace("Z", "+00:00"))
	except ValueError:
		return None
	return None if dt.tzinfo is None else dt

path = sys.argv[1]
start = instant(sys.argv[2])
if start is None:
	sys.exit(1)
n = 0
for line in open(path, encoding="utf-8"):
	line = line.strip()
	if not line:
		continue
	try:
		e = json.loads(line)
	except ValueError:
		continue
	at = instant(e.get("at"))
	if e.get("kind") == "lock.unconfirmed" and at is not None and at >= start:
		n += 1
print(n)
PY
		) || n=""
		if [ -n "$n" ] && [ "$n" -gt 0 ] 2>/dev/null; then
			printf 'the verdict claims a confirmation, but the audit holds %s lock.unconfirmed event(s) at or after %s\n' "$n" "$run_start"
			return 0
		fi
	fi
	return 0
}
