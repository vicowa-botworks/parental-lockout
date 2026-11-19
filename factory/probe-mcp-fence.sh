#!/usr/bin/env bash
# --------------------------------------------------------------------------- probe-mcp-fence.sh
# Does the tick's MCP fence (#390, H-0312) still bite?
#
# Ask it live, because what it rests on is not in this repository: `opencode` reads its MCP servers
# out of the operator's own config, and the fence is one `deny` policy on `mcp.use` riding the
# activation's `OPENCODE_CONFIG_CONTENT`. Either half can rot without a sound -- the CLI can rename
# the action, the operator can add a server that arrives by a route the policy does not name -- and
# a policy that silently stopped matching is the bug the issue reports, only moved.
#
# Two legs and a subtraction, because "zero servers" has two causes and only one of them is the
# fence:
#
#   OPEN     no config layer. Every server the operator's config names must reach `connected` --
#            or `failed`, which says the same thing about the fence: it got as far as starting.
#   FENCED   `OPENCODE_CONFIG_CONTENT` set to `$FACTORY_MCP_FENCE`. Nothing may appear at all.
#
# OPEN 0 means this box has no MCP servers to leak, so FENCED 0 proves nothing: the probe says so
# and exits 4 rather than printing a green it did not earn. FENCED >0 with OPEN >0 is the failure
# this exists to catch: exit 1.
#
# Measured on this box 19 Nov, window 50, project = a harness checkout:
#
#   OPEN   4  browse=connected, chrome-devtools=failed, comfy-mcp=connected, Roblox_Studio=connected
#   FENCED 0
#
# `Roblox_Studio` is the server the issue's Wine grandchild belongs to, and it was the config file
# that named it, not this repository -- which is why the fence is by category and not by name.
#
# usage: factory/probe-mcp-fence.sh [--open-only] [--fenced-only] [--window SECS] [--cgroup PATH]
#
#   --open-only    run only the control leg: what this box leaks with the fence absent
#   --fenced-only  run only the fence leg: ~30 s quicker, and it trusts a previous --open-only answer
#   --window       seconds to watch each leg for servers (default 50). A short window is a false
#                  pass waiting to happen: `/api/mcp` answers `{"data":[]}` for the first seconds
#                  of a session's life and the connects land later (measured ~42 s into a session
#                  held by `opencode run`, ~10 s with `serve` plus one API session)
#   --cgroup       path to a `cgroup.procs`; print, on stderr, what appeared in that cgroup during
#                  each leg and what was still there 5 s after the last leg closed. Default: the
#                  cgroup this probe is standing in -- for a tick that IS the unit's, and for a
#                  person in a terminal their own session; both the right answer, because the
#                  question is where THIS probe's grandchildren land. Read-only: the probe kills
#                  nothing there, because the cgroup a person points it at is usually the one they
#                  are standing in (measured: this session's own cgroup IS the factory unit's), and
#                  the grandchildren worth looking for die with the leg's own group anyway
#
# Exit: 0 the fence holds, 1 it does not, 2 the CLI could not be started, 3 the fence is configured
# off, 4 inconclusive (the open leg leaked nothing either), 30 bad arguments. Nothing here touches
# GitHub, a worktree, or a decision log. Each leg opens one session on a throwaway server, titled
# `probe-mcp-fence-<leg>`, and deletes it again (`DELETE /api/session/<id>` answers 204).
set -euo pipefail

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=common.sh
. "$HERE/common.sh"

open_leg=1; fenced_leg=1; window=50; watch_cgroup=''
# The `serve` pid of the leg currently running, once it can be found: the ancestry attribute in
# `mcpf_descends` needs an ancestor to stop at, and `$!` of a `setsid` line is setsid's own pid.
mcpf_serve_pid=''
while [ $# -gt 0 ]; do
	case "$1" in
	--open-only) open_leg=1; fenced_leg=0 ;;
	--fenced-only) open_leg=0; fenced_leg=1 ;;
	--window)
		window=${2:-}
		case "$window" in ('' | *[!0-9]*) printf 'probe-mcp-fence: --window wants seconds\n' >&2; exit 30 ;; esac
		[ "$window" -ge 6 ] || {
			printf 'probe-mcp-fence: --window %s is below one poll; a window that short cannot\n' "$window" >&2
			printf '                 see a connect, so it would answer "clean" about anything.\n' >&2
			exit 30
		}
		shift ;;
	--cgroup)
		watch_cgroup=${2:-}
		[ -n "$watch_cgroup" ] || { printf 'probe-mcp-fence: --cgroup wants a path\n' >&2; exit 30; }
		shift ;;
	-h | --help) sed -n '3,50p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) printf 'probe-mcp-fence: unknown argument: %s\n' "$1" >&2; exit 30 ;;
	esac
	shift
done

command -v opencode >/dev/null 2>&1 || {
	printf 'probe-mcp-fence: opencode is not on PATH, so nothing here can be answered.\n' >&2
	exit 2
}
if [ -z "${FACTORY_MCP_FENCE:-}" ]; then
	printf 'probe-mcp-fence: FACTORY_MCP_FENCE is empty, which is the fence configured OFF (%s).\n' "$HERE/common.sh"
	printf '                 Run --open-only to see what this box leaks, or unset the variable.\n'
	exit 3
fi
if [ -n "$watch_cgroup" ] && [ ! -r "$watch_cgroup" ]; then
	printf 'probe-mcp-fence: --cgroup %s is not readable, so nothing would be watched.\n' "$watch_cgroup" >&2
	exit 30
fi
# No --cgroup means watch where this probe is actually standing. A tick's own cgroup IS the unit's,
# so the default answers the ticket's question with no arguments; passing the unit's path from a
# terminal does not, because the probe's grandchildren are born in the terminal's cgroup, not there.
if [ -z "$watch_cgroup" ] && [ -r /proc/self/cgroup ]; then
	mcpf_here=$(awk -F'::' 'NF > 1 { print $NF; exit }' /proc/self/cgroup 2>/dev/null)
	if [ -n "$mcpf_here" ] && [ -r "/sys/fs/cgroup$mcpf_here/cgroup.procs" ]; then
		watch_cgroup="/sys/fs/cgroup$mcpf_here"
	fi
fi
printf 'probe-mcp-fence: watching %s\n' "${watch_cgroup:-nothing (--cgroup unreadable and none derived)}"
# The cgroup as this probe found it, before it started anything: the survivor report at the end
# needs a baseline that predates every leg, because the ticket's claim is about what is LEFT, and
# a per-leg baseline cannot see a process that outlived the leg that started it.
mcpf_baseline=''
if [ -n "$watch_cgroup" ]; then
	mcpf_baseline=$(mktemp "${TMPDIR:-/tmp}/probe-mcp-fence.baseline.XXXXXX")
	sort -n "$watch_cgroup/cgroup.procs" >"$mcpf_baseline" 2>/dev/null || : >"$mcpf_baseline"
fi

# probe_leg <open|fenced> -> "<count> <names>" on stdout: the HIGHEST server count seen in the
# window, so one that connects late is still counted. A session is opened first because a bare
# server answers `{"data":[]}`: connecting is something a session does.
probe_leg() {
	local leg=$1 pw="probe-$$-$leg" log dir url got best=0 names=''
	local live='' rest='' livenames='' allmap=''
	dir=$(mktemp -d "${TMPDIR:-/tmp}/probe-mcp-fence.XXXXXX")
	log=$dir/server.log
	cgroup_watch before "$dir"
	# `setsid` and a group kill, so "the leg is over" means the processes are gone: `serve` on its
	# own is a child of this shell and a server outliving its probe is the litter this issue is
	# about. There is no `--standalone` on `serve` (measured: `Unrecognized flag: --standalone in
	# command opencode serve`), so the session this leg opens lands in the caller's session store
	# -- titled, and deleted back out at the end of the leg. The fence layer rides on the fenced
	# leg only; an empty array is the open leg, which is the shape before #390.
	local layer=()
	[ "$leg" = fenced ] && layer=(OPENCODE_CONFIG_CONTENT="$FACTORY_MCP_FENCE")
	setsid env OPENCODE_SERVER_PASSWORD="$pw" "${layer[@]}" \
		opencode serve --port 0 >"$log" 2>&1 &
	local grp=$!
	local url=''
	for _ in $(seq 1 40); do
		url=$(grep -aoE 'http://(127\.0\.0\.1|localhost):[0-9]+' "$log" 2>/dev/null | head -1 || true)
		if [ -n "$url" ]; then
			break
		fi
		sleep 0.5
	done
	if [ -z "$url" ]; then
		printf 'probe-mcp-fence: the %s leg never printed a listen URL; last lines of %s:\n' "$leg" "$log" >&2
		tail -6 "$log" >&2
		kill -- -"$grp" 2>/dev/null || true
		return 2
	fi
	local A=(-s -m 25 -u "opencode:$pw" -H 'content-type: application/json')
	# The ancestry attribute wants the server's own pid, and `$!` above is `setsid`'s: util-linux
	# setsid forks when it is already a process-group leader, which is exactly what a background
	# job of an interactive shell is. Take the one process in the new group whose command is the
	# serve, and say nothing when it cannot be found -- the count does not depend on it.
	mcpf_serve_pid=$(ps -A -o pid=,pgid=,args= |
		awk -v g="$grp" '$2 == g && $3 ~ /opencode/ && $4 == "serve" { print $1; exit }')
	local sid
	sid=$(curl "${A[@]}" -X POST "$url/api/session" -d "{\"title\":\"probe-mcp-fence-$leg\"}" |
		python3 -c 'import json,sys; print((json.load(sys.stdin).get("data") or {}).get("id", ""))' 2>/dev/null || true)
	# One read every 3 s. `status` reads `connecting`, `connected`, `failed` or `disabled`; a
	# `disabled` server was switched off by a config layer and is not a leak, so it is not counted.
	# `failed` is counted: it reached the start, which is the half that owns a grandchild.
	for _ in $(seq 1 $((window / 3))); do
		got=$(curl "${A[@]}" "$url/api/mcp" 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin).get("data", [])
except Exception:
    sys.exit(0)
st = [(s.get("name"), (s.get("status") or {}).get("status")) for s in d]
live = [n for n, s in st if s != "disabled"]
print("%d\t%s\t%s" % (len(live),
                      ",".join("%s=%s" % (n, s) for n, s in st if s != "disabled"),
                      ",".join("%s=%s" % (n, s) for n, s in st)))
' 2>/dev/null || true)
		[ -n "$got" ] || { sleep 3; continue; }
		live=${got%%$'\t'*}
		rest=${got#*$'\t'}
		livenames=${rest%%$'\t'*}
		allmap=${rest#*$'\t'}
		if [ "$live" -gt "$best" ]; then
			best=$live
			names=$livenames
		fi
		sleep 3
	done
	cgroup_watch after "$dir" "$grp"
	# The throwaway session goes back out of the store, then the process group goes down TERM
	# before KILL: the MCP children are expected to die with the server they were started for.
	if [ -n "$sid" ]; then
		curl "${A[@]}" -o /dev/null -X DELETE "$url/api/session/$sid" 2>/dev/null || true
	fi
	kill -- -"$grp" 2>/dev/null || true
	sleep 1
	kill -9 -- -"$grp" 2>/dev/null || true
	# The leg's scratch directory holds the server's log. A leg that saw servers is the answer it
	# claims to be and the log has nothing left to say, so the directory goes; a leg that saw NONE
	# is the surprising shape, and whether its server started at all is the first question, so that
	# one is kept and named. A probe that litters a scratch directory per leg is the litter this
	# issue is about, in miniature.
	if [ "$best" -gt 0 ]; then
		rm -rf "$dir"
	else
		printf 'probe-mcp-fence: the %s leg saw no live server; its log is kept at %s\n' "$leg" "$dir/server.log" >&2
		# Zero has three shapes and they are not the same finding: rows present with every status
		# `disabled` is a `mcp.use` deny that bit; no rows at all is an `integration.connect` deny, or
		# a store that never answered the poll; and a row that CONNECTED is the leak. `best` can only
		# see the third, so the last poll's whole status map is printed instead of being left in the
		# count -- which is also the difference between "the fence held" and "the layer never arrived
		# and nothing was ever asked of it".
		printf 'probe-mcp-fence:   %s status map at the last poll: %s\n' "$leg" \
			"${allmap:-the API answered no rows at all}" >&2
	fi
	printf '%s %s\n' "$best" "$names"
}

# cgroup_watch before|after <dir> [pgid] -> the diff of `--cgroup` across one leg, on stderr.
# Nothing is killed: the first live run of this script had it kill what it found, and the cgroup
# being watched is the one the caller is standing in -- measured, this session's own cgroup is
# `…/app.slice/parental-lockout-factory.service` -- so it murdered the shell that ran it, and a
# tick watching its own unit would murder itself. Legitimate children are the probe's own server,
# named as such, and the group kill at the end of the leg takes it.
#
# Each new process is also attributed by ANCESTRY, not only by cgroup. A cgroup count on a shared
# machine answers "how many MCP-shaped processes are in this cgroup", and on the machine this probe
# was written on that number is not the probe's: an interactive session already holds its own
# Roblox_Studio and comfy-mcp children there. The ancestry answer is the one the ticket makes --
# `own` descends from this probe's server, `orphan` has nothing but init above it (a grandchild that
# outlived the server that started it, which is the leak), `other` belongs to somebody else.
# mcpf_ppid <pid> -> its parent's pid, empty when /proc cannot say. `comm` is paren-wrapped and may
# hold spaces, so the first field AFTER the last `)` is the ppid, not field 4.
mcpf_ppid() { sed 's/.*) //' "/proc/$1/stat" 2>/dev/null | awk '{print $1}'; }

mcpf_descends() { # <pid> -> own | orphan | other
	local p=$1 hops=0 pp
	pp=$(mcpf_ppid "$p")
	# A process born during a leg whose parent is already init has been re-parented by the death of
	# whatever started it. That is what an MCP grandchild whose launcher exits looks like, and it is
	# the shape the issue is about: a process no session owns any more, which only the cgroup's
	# teardown can reach. Asked at the FIRST hop only, because every chain ends at init eventually --
	# asked further up it would call a long-running daemon an orphan, and this session's own shell
	# sits under `systemd --user` two hops from it.
	if [ "$pp" = 1 ]; then
		printf 'orphan'
		return 0
	fi
	while [ -n "$pp" ] && [ "$hops" -lt 64 ]; do
		if [ "$pp" = "$mcpf_serve_pid" ]; then
			printf 'own'
			return 0
		fi
		if [ "$pp" = 1 ] || [ "$pp" = 0 ] || [ "$pp" = "$p" ]; then
			break
		fi
		p=$pp
		pp=$(mcpf_ppid "$p")
		hops=$((hops + 1))
	done
	printf 'other'
}

cgroup_watch() {
	local phase=$1 dir=$2 grp=${3:-}
	[ -n "$watch_cgroup" ] || return 0
	if [ "$phase" = before ]; then
		sort -n "$watch_cgroup/cgroup.procs" >"$dir/cgroup.before" 2>/dev/null || : >"$dir/cgroup.before"
		return 0
	fi
	sort -n "$watch_cgroup/cgroup.procs" >"$dir/cgroup.after" 2>/dev/null || : >"$dir/cgroup.after"
	comm -13 "$dir/cgroup.before" "$dir/cgroup.after" >"$dir/cgroup.new" || true
	local p pgid kind
	while read -r p; do
		[ -n "$p" ] || continue
		if [ -r "/proc/$p/cmdline" ]; then
			pgid=$(ps -o pgid= -p "$p" 2>/dev/null | tr -d ' ' || true)
			if [ -n "$pgid" ] && [ "$pgid" = "$grp" ]; then
				kind=own
			elif [ -z "$mcpf_serve_pid" ]; then
				kind='[??]'
			else
				kind="[$(mcpf_descends "$p")]"
			fi
			printf '    cgroup +%-7s %-8s %s\n' "$p" "$kind" \
				"$(tr -d '\0' <"/proc/$p/cmdline" | cut -c1-96)" >&2
		else
			printf '    cgroup +%-7s          (gone by the time it could be read)\n' "$p" >&2
		fi
	done <"$dir/cgroup.new"
}

printf 'probe-mcp-fence: fence = %s\n' "$FACTORY_MCP_FENCE"
printf 'probe-mcp-fence: project = %s\n' "$FACTORY_HARNESS"

probe_run() { # <leg> -> "<count> <names>" on stdout; the progress line goes to stderr, because
	# stdout of this function is the value, and the first live run mixed the two and parsed the
	# prompt as a number.
	local leg=$1 res
	printf 'probe-mcp-fence: %s leg, %s, watching %ss... ' \
		"$(printf '%s' "$leg" | tr '[:lower:]' '[:upper:]')" \
		"$([ "$leg" = fenced ] && printf 'the shipped layer' || printf 'no config layer')" "$window" >&2
	res=$(probe_leg "$leg") || exit 2
	printf '%s (%s)\n' "${res%% *}" "${res#* }" >&2
	printf '%s\n' "$res"
}

open_count=-1; fenced_count=-1; open_names=''; fenced_names=''
if [ "$open_leg" = 1 ]; then
	open_out=$(probe_run open) || exit 2
	open_count=${open_out%% *}
	open_names=${open_out#* }
fi
if [ "$fenced_leg" = 1 ]; then
	fenced_out=$(probe_run fenced) || exit 2
	fenced_count=${fenced_out%% *}
	fenced_names=${fenced_out#* }
fi

# What is still in the watched cgroup after the legs, and whose it is. The ticket's complaint is a
# lifetime, not a count at one instant: a grandchild that outlives the session it was started for
# rides in the cgroup until the unit is torn down, and that teardown is a SIGKILL. `orphan` below
# is that shape -- nothing above it but init -- and the fence is meant to take it to zero. `other`
# is a neighbour's session, printed so a reader can tell the two apart instead of counting a
# stranger: on the box this probe was written on, an interactive session holds its own four servers
# in the same cgroup, and a survivor report that cannot say which is which indicts the wrong party.
if [ -n "$mcpf_baseline" ]; then
	sleep 5
	mcpf_orphans=0
	# `tr -d '[:space:]'` would glue the pids into one line, so the split is done by the shell's
	# own word breaking on a newline-separated list and counted by the positional parameters --
	# a count of characters, or of a single line, is not a count of processes.
	set -- $(sort -n "$watch_cgroup/cgroup.procs" 2>/dev/null | comm -13 "$mcpf_baseline" -)
	if [ "$#" -gt 0 ]; then
		printf 'probe-mcp-fence: %s process(es) in %s that were not there when the probe started:\n' \
			"$#" "$watch_cgroup" >&2
		for p in "$@"; do
			if [ -r "/proc/$p/cmdline" ]; then
				mcpf_kind=$(mcpf_descends "$p")
				printf '    survivor %-7s [%-6s] %s\n' "$p" "$mcpf_kind" \
					"$(tr -d '\0' <"/proc/$p/cmdline" | cut -c1-96)" >&2
				if [ "$mcpf_kind" = orphan ]; then
					mcpf_orphans=$((mcpf_orphans + 1))
				fi
			else
				# Listed rather than skipped: the count above names every process that appeared, and
				# a report that prints two of five and calls the difference nothing leaves a reader
				# subtracting rows that are not there.
				printf '    survivor %-7s          (gone by the time the report could read it)\n' "$p" >&2
			fi
		done
	fi
	printf 'probe-mcp-fence: %s of them orphaned -- a grandchild with nothing above it but init.\n' \
		"$mcpf_orphans" >&2
	rm -f "$mcpf_baseline"
fi

case "$fenced_count$open_count" in
*[!0-9-]*)
	printf 'probe-mcp-fence: a leg answered something that is not a count (%s / %s), so no verdict\n' \
		"$fenced_count" "$open_count" >&2
	exit 2 ;;
esac
if [ "$fenced_count" = "-1" ]; then
	printf 'probe-mcp-fence: nothing was asked of the fence.\n' >&2
	exit 30
fi
if [ "$fenced_count" -gt 0 ]; then
	printf 'probe-mcp-fence: THE FENCE DOES NOT BITE -- %s server(s) reached the tick-level shape:\n  %s\n' \
		"$fenced_count" "$fenced_names" >&2
	printf '                 The action name or the resource form has most likely moved. Re-read the\n' >&2
	printf '                 shipped schema at https://opencode.ai/config.json (`policies`), take a\n' >&2
	printf '                 fresh id with factory/next-decision-id.sh, change FACTORY_MCP_FENCE in\n' >&2
	printf '                 %s, and re-run this probe before committing anything.\n' "$HERE/common.sh" >&2
	exit 1
fi
if [ "$open_leg" = 1 ] && [ "$open_count" = "0" ]; then
	printf 'probe-mcp-fence: INCONCLUSIVE -- the open leg loaded no server either, so the zero above\n' >&2
	printf '                 is this box having nothing to leak, not the fence holding. Add a server\n' >&2
	printf '                 to the operator config, or run this on the box that runs the timer.\n' >&2
	exit 4
fi
if [ "$open_leg" = 0 ]; then
	printf 'probe-mcp-fence: the fence leg is clean. Its control is the OPEN leg: a zero means\n'
	printf '                 nothing on a box with nothing to leak, so re-run without --fenced-only\n'
	printf '                 when in doubt.\n'
	exit 0
fi
printf 'probe-mcp-fence: the fence holds. %s server(s) without it, none with it.\n' "$open_count"
