#!/bin/sh
# Probe for issue #246 (see /tmp/opencode/plock246/NOTES.md).
#
# Stamps wall-clock time on entry, leaks one descendant that ignores SIGTERM, then exits 4 -- the
# same shape the 8 Nov pass left behind: main process gone with `END rc=4`, a stubborn grandchild
# still in the unit's cgroup.
#
# PLOCK246_OUT   stamp file (default /tmp/opencode/plock246/runs.log)
# PLOCK246_LEAKS how many entries may leak a descendant (default 1: a timer-driven re-run is clean)
# PLOCK246_SEQ   per-unit counter file; the entry number of this run is read from it

out=${PLOCK246_OUT:-/tmp/opencode/plock246/runs.log}
seq_file=${PLOCK246_SEQ:-/tmp/opencode/plock246/seq}
tag=${PLOCK246_TAG:-probe}

n=$(cat "$seq_file" 2>/dev/null)
case "$n" in ('' | *[!0-9]*) n=0 ;; esac
n=$((n + 1))
printf '%s\n' "$n" >"$seq_file"

printf '%s %s run=%s pid=%s ppid=%s cgroup=%s\n' \
	"$(date -u +%s.%N)" "$tag" "$n" "$$" "$PPID" \
	"$(sed -n 's/^[0-9]*:[^:]*:\(.*\)$/\1/p' /proc/self/cgroup 2>/dev/null | head -n 1)" >>"$out"

if [ -n "${PLOCK246_SILENCE_FROM:-}" ] && [ "$n" -ge "$PLOCK246_SILENCE_FROM" ]; then
	# A timer anchored only on OnUnitInactiveSec= re-arms on every deactivation, so a probe whose
	# target keeps finishing would cascade every interval forever and there is no way to disarm a
	# transient timer without asking the manager. Holding this unit active instead: the anchor has
	# no new inactivation to count from, so the probe goes quiet.
	printf '%s %s run=%s holding-active pid=%s\n' "$(date -u +%s.%N)" "$tag" "$n" "$$" >>"$out"
	while :; do sleep 3600; done
fi

if [ "$n" -le "${PLOCK246_LEAKS:-1}" ]; then
	# A new session, same cgroup: KillMode=control-group still reaches it, and it ignores the
	# signal systemd sends first. That is the whole `winedevice.exe` shape.
	setsid /bin/sh -c 'trap "" TERM INT HUP; i=0; while [ "$i" -lt 20000 ]; do i=$((i + 1)); sleep 1; done' \
		>/dev/null 2>&1 &
	printf '%s %s leaked run=%s pid=%s\n' "$(date -u +%s.%N)" "$tag" "$n" "$!" >>"$out"
fi

exit 4
