package platform

import (
	"context"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
)

// The KDE locker is a separate process, and on this desktop it is the only thing a lock
// leaves behind that the controlled user did not put there.
//
// #29 established why a second signal is needed at all. logind's Session.SetLockedHint
// is authorized by uid alone — org.freedesktop.login1.policy ships 37 actions and none
// of them covers the hint, because desktops are assumed to be the only writer — so the
// property this package confirms with is owned by the party being locked out. One file
// in ~/.config/autostart holds it true forever.
//
// What follows is narrow but real. The daemon cannot prove the screen is locked; it can
// refuse to accept a lock that left no trace in the process tree.
//
// Measured on the target (Plasma 6.x, Ubuntu, 2026-10-14), with the session genuinely
// locked:
//
//	$ ps -eo pid=,ppid=,uid=,args= | grep kscreenlocker
//	2224790    7619  1000 /usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet --graceTime 5000 --ksldfd 56
//	$ ps -o args= -p 7619
//	/usr/bin/ksmserver
//
// so on an X11 session the locker is a child of ksmserver — the process that owns
// org.freedesktop.ScreenSaver and answers the Lock call this backend sends. On a
// Wayland session the compositor spawns it instead, measured 2026-12-02 (issue #530:
// same VM, same build, one variable -- the session type): the greeter's parent is
// kwin_wayland, and ksmserver is running in the same session without being in the
// greeter's ancestry. The parent rule is keyed on that measurement and on nothing
// else: ksmserver on X11, kwin_wayland on Wayland, and every other session type --
// including one that could not be read -- takes the ksmserver-only rule, so an
// unmeasured seat fails closed rather than widening the rule on a guess.
// Requiring both halves, the locker and its session type's parent, is what makes the
// check about a process tree rather than one property. Neither half is decided by a
// name: argv[0] is whatever the caller passed to execve, and the reviewer showed that
// two execve calls as the session user produce a tree whose names are both lies.
// Identity comes from /proc/<pid>/exe, and the resolved binary must be one the session
// user could not have written. The locker runs as uid 1000, the same uid as the child,
// so that is a bar raised and not a wall; docs/platforms.md's threat model says so
// rather than implying otherwise.
const (
	kdeLockerProgram = "kscreenlocker_greet"
	ksmserverProgram = "ksmserver"
	// kwinWaylandProgram is the locker's parent on a Wayland session: the compositor
	// spawns the locker there, where ksmserver -- the session manager -- spawns it on
	// X11. Measured 2026-12-02, issue #530's table (Plasma 6.6.7, Ubuntu 26.04.1:
	// greeter pid 2407, parent 1418 kwin_wayland; the same VM's X11 seat answering
	// parent ksmserver).
	kwinWaylandProgram = "kwin_wayland"
	// sessionTypeWayland is the logind session Type the Wayland half of the parent
	// rule is keyed on. Any other value -- including the empty string a session type
	// that could not be read arrives as -- takes the ksmserver-only rule, so an
	// unmeasured seat fails closed instead of widening the rule on a guess (#530).
	sessionTypeWayland = "wayland"
)

// procRoot is /proc behind a variable so the walk can be tested against a fixture — the
// same reason lookPath exists.
//
// Reading /proc directly rather than running ps is deliberate and not only about speed.
// This is a security check, and a check whose answer comes from a PATH lookup can be
// answered by whatever the session user placed earlier in PATH; the session user owns
// the environment this backend runs commands in.
var procRoot = "/proc"

// lockerRunning reports whether a KDE locker owned by uid is alive as a child of the
// parent its session type's rule accepts: ksmserver on an X11 session, kwin_wayland on
// a Wayland one (#530). sessionType is the session's logind Type -- x11, wayland, tty,
// or "" when it could not be read -- and only the wayland type has a measured parent of
// its own, so every other type, an unreadable one included, takes the ksmserver-only
// rule and fails closed.
//
// A process that vanishes mid-walk is skipped rather than reported: it was not the
// locker, and a machine under load loses short-lived processes constantly. A procRoot
// that cannot be read at all is the opposite case and returns an error, because
// "cannot look" must not arrive in the same shape as "looked and found nothing" — the
// caller treats the second as unconfirmed and the first as a fault worth naming.
// lockerCache memoizes the answer to "is the locker running" for one lock operation.
//
// The walk reads /proc/<pid>/status for every process on the machine, and one Chain.Lock
// asks the question up to eleven times per desktop backend: once, then once per poll for
// the whole settle window. The settle window is 10 reads 100 ms apart, so a single lock
// operation can walk the process table eleven times to reach the same answer eleven times.
//
// Only a YES is remembered, and that restriction is the whole design.
//
// The key is the session, not just the uid: a YES recorded on a Wayland session must
// not vouch for the same uid read on an X11 one, because the two session types have
// different parent rules (#530). Within one operation the session type is fixed --
// Chain.Lock corroborates one session -- so the extra field costs nothing and closes
// the cross-rule leak.
//
// The settle window exists because the desktop raises LockedHint asynchronously, a moment
// after the lock request returns -- and the locker process appears in the same moment. A
// cache that remembered NO would be installed before the locker spawns and would then
// suppress the exact evidence the settle is waiting for: the operation would report
// unconfirmed on a machine that had locked, forever, and the bug would look like the
// desktop ignoring us. That is why this is not a general-purpose cache and why there is no
// TTL to tune.
//
// A YES cannot go stale in the direction that matters. The locker dying between two reads
// would make the second read wrong, but the operation that saw it alive has already
// confirmed and is returning; nothing re-asks in order to decide whether to keep locking,
// because the enforcement loop re-locks on every tick regardless and starts a fresh
// operation -- with a fresh cache -- each time.
type lockerCache struct {
	mu  sync.Mutex
	yes map[lockerKey]bool
}

// lockerKey is what a cached YES is remembered against: the session's uid and the
// session type the answer was reached under (#530). Two reads of one uid under
// different session types have different parent rules, so one cannot vouch for the
// other.
type lockerKey struct {
	uid         uint32
	sessionType string
}

type cacheKey struct{}

// withLockerCache attaches a fresh cache to ctx. Chain.Lock calls this once per operation,
// which is what makes the cache per-operation without any shared mutable state on the
// backend -- two concurrent locks for different sessions cannot see each other's answer.
func withLockerCache(ctx context.Context) context.Context {
	return context.WithValue(ctx, cacheKey{}, &lockerCache{yes: map[lockerKey]bool{}})
}

// lockerRunningCached is lockerRunning with the memo applied. It is the entry point every
// caller inside a lock operation uses; lockerRunning itself stays uncached and honest so a
// caller outside an operation -- a test, or a future diagnostic -- cannot accidentally
// inherit an answer from a previous one.
func lockerRunningCached(ctx context.Context, uid uint32, sessionType string) (bool, error) {
	c, _ := ctx.Value(cacheKey{}).(*lockerCache)
	if c != nil {
		c.mu.Lock()
		found := c.yes[lockerKey{uid, sessionType}]
		c.mu.Unlock()
		if found {
			return true, nil
		}
	}

	yes, err := lockerRunning(ctx, uid, sessionType)
	// A fault is not a NO and must not be remembered as one: "cannot look" and "looked
	// and found nothing" are different sentences to the caller, and caching the first as
	// the second would turn a transient /proc problem into a permanent unconfirmed.
	if yes && err == nil && c != nil {
		c.mu.Lock()
		if c.yes == nil {
			c.yes = map[lockerKey]bool{}
		}
		c.yes[lockerKey{uid, sessionType}] = true
		c.mu.Unlock()
	}
	return yes, err
}

func lockerRunning(ctx context.Context, uid uint32, sessionType string) (bool, error) {
	dir, err := os.Open(procRoot)
	if err != nil {
		return false, fmt.Errorf("cannot open %s to look for the locker: %w", procRoot, err)
	}
	defer dir.Close()

	names, err := dir.Readdirnames(-1)
	if err != nil {
		return false, fmt.Errorf("cannot enumerate %s: %w", procRoot, err)
	}

	for _, name := range names {
		// The walk is short but it is not free, and it runs inside the lock budget.
		if err := ctx.Err(); err != nil {
			return false, err
		}
		if _, err := strconv.Atoi(name); err != nil {
			continue // not a process directory
		}
		// The uid filter runs before anything is resolved. It is the cheapest read in
		// this loop and it discards the whole machine except the session being locked,
		// and the walk runs on every confirmation inside the settle window.
		// One read of this pid, used for both the uid filter and the parent. Asking
		// twice was two snapshots of a process that can exit between them, which is not
		// a correctness problem -- a torn answer fails closed -- but it did mean the two
		// fields could disagree about which process they described, and it doubled the
		// status reads in the hottest part of the loop.
		ppid, puid, err := procParent(name)
		if err != nil || puid != uid {
			continue
		}
		// The name is only a candidate filter now. It cannot be the answer, and the
		// reason is in the next paragraph.
		argv, err := procArgv(name)
		if err != nil || len(argv) == 0 {
			continue // vanished, or a kernel thread with no argv
		}
		if filepath.Base(argv[0]) != kdeLockerProgram {
			continue
		}
		if !isLockerBinary(name, uid) {
			continue
		}
		parentArgv, err := procArgv(strconv.Itoa(ppid))
		if err != nil || len(parentArgv) == 0 {
			continue
		}
		parentName := filepath.Base(parentArgv[0])
		if !parentNameIsAccepted(parentName, sessionType) {
			continue
		}
		if !isCompositorBinary(strconv.Itoa(ppid), uid, parentName) {
			continue
		}
		return true, nil
	}
	return false, nil
}

// isLockerBinary and isCompositorBinary decide whether a pid is what its argv[0] claims,
// by asking the kernel rather than the process.
//
// argv[0] is whatever the caller passed to execve. The session user can therefore build
// the exact process tree this check used to accept with two execve calls and no
// privilege at all — a helper started from ~/.config/autostart with
// argv[0] = "/usr/bin/ksmserver" that spawns /bin/sleep with
// argv[0] = "kscreenlocker_greet" is a parent and child whose names are both lies, and
// the old check reported a corroborated lock. That is #29's failure mode arriving
// through the mitigation, so the name is kept only as a cheap pre-filter.
//
// /proc/<pid>/exe is a symlink the kernel maintains and a user cannot point at
// something else, so it answers "what is actually running". Two things are then
// required of the resolved path, for both halves of the tree:
//
//   - its basename is the program expected, so a copy installed under another name is
//     not accepted, and
//   - the file is not writable by the session user — not owned by them, and not
//     group- or world-writable.
//
// The second requirement is what actually raises the bar. It is not the path: the
// canonical location differs by distribution (/usr/lib/x86_64-linux-gnu/libexec on
// Ubuntu, /usr/libexec on Fedora), so pinning one absolute path would break the real
// desktop in order to stop the fake one. What does not vary is that the session user
// cannot write to the directory the real locker lives in, while they can put a binary
// anywhere they do own. So the impostor now needs a binary named
// kscreenlocker_greet that the session user cannot modify, parented by one named
// ksmserver -- or kwin_wayland on a Wayland session -- that the session user cannot
// modify, which means either the real pair, or a write that needs root.
func isLockerBinary(pid string, uid uint32) bool {
	return resolvedBinaryIsTrusted(pid, kdeLockerProgram, procRoot, uid)
}

// parentNameIsAccepted is the argv[0] half of the parent rule, and it is session-type
// aware (#530): ksmserver parents the locker on an X11 session, and on a Wayland
// session the compositor spawns it, so kwin_wayland parents it there. Nothing has been
// measured about which process parents the locker on any other session type, so the
// rule accepts nothing else -- an unmeasured seat fails closed rather than widening on
// a guess. The name is only a pre-filter: the resolved binary behind it is checked by
// isCompositorBinary, which is the half a forged argv[0] cannot pass.
func parentNameIsAccepted(name, sessionType string) bool {
	if name == ksmserverProgram {
		return true
	}
	return sessionType == sessionTypeWayland && name == kwinWaylandProgram
}

// isCompositorBinary checks the parent process's resolved binary the same way the
// locker itself is checked. It is called with the program name the session-type rule
// already accepted (#530) -- ksmserver on X11, kwin_wayland on Wayland -- and refuses
// a parent whose exe resolves to anything else. ksmserver is the process that owns
// org.freedesktop.ScreenSaver on an X11 session and answers the Lock call, so it is
// exactly the process a forged locker would need to be a child of.
func isCompositorBinary(pid string, uid uint32, program string) bool {
	return resolvedBinaryIsTrusted(pid, program, procRoot, uid)
}

func resolvedBinaryIsTrusted(pid, wantProgram, root string, uid uint32) bool {
	exe, err := procExe(root, pid)
	if err != nil || exe == "" {
		return false
	}
	if filepath.Base(exe) != wantProgram {
		return false
	}
	return !binaryWritableBy(exe, uid)
}

// procExe resolves the binary a process is actually running.
//
// The kernel appends " (deleted)" when the file was unlinked or replaced under a
// running process. That is not a locker we can vouch for — the bytes at that path are
// gone and whatever is there now was put there by somebody else — so it is reported as
// no answer rather than a path.
func procExe(root, pid string) (string, error) {
	link, err := os.Readlink(filepath.Join(root, pid, "exe"))
	if err != nil {
		return "", err
	}
	if strings.HasSuffix(link, " (deleted)") {
		return "", fmt.Errorf("%s: the binary was deleted while running", pid)
	}
	return link, nil
}

// binaryWritableBy reports whether uid could have put these bytes here.
//
// Owned by the target uid is disqualifying on its own: they chose the contents. So is
// group- or world-writable, because a binary anybody can append to is a binary the
// session user can change without touching its owner. A root-owned 0755 binary under
// /usr passes both, which is the real desktop.
//
// A file that cannot be stat'ed is not trusted. "Cannot tell" is answered on the side
// of not corroborating, because the cost of a false "locked" is an audit line saying a
// child was locked out when they were not.
func binaryWritableBy(path string, uid uint32) bool {
	// The file's own mode is not the question. Who can change a binary is decided by
	// the directory it sits in: a root-owned 0755 kscreenlocker_greet inside a shared
	// prefix installed root:staff 0775 is a locker whose bytes the session group owns,
	// and nothing about the file says so. Checking the file alone would pass that tree
	// while the comment claimed the rule was about authorship.
	for _, p := range []string{path, filepath.Dir(path)} {
		if writableByOneOf(p, uid) {
			return true
		}
	}
	return false
}

// writableByOneOf reports whether uid could replace or edit this one path: it owns it,
// or the mode lets the session's group or the world write it.
//
// Group and world bits are included because the session user is a member of ordinary
// groups (users, video) and a directory writable by those is writable by them.
func writableByOneOf(path string, uid uint32) bool {
	owner, ok := fileOwner(path)
	if !ok {
		return true
	}
	if owner == uid {
		return true
	}
	fi, err := os.Stat(path)
	if err != nil {
		return true
	}
	return fi.Mode().Perm()&0o022 != 0
}

// procArgv reads /proc/<pid>/cmdline: NUL-separated, with a trailing NUL after the last
// argument, and empty for a kernel thread.
func procArgv(pid string) ([]string, error) {
	raw, err := os.ReadFile(filepath.Join(procRoot, pid, "cmdline"))
	if err != nil {
		return nil, err
	}
	fields := strings.Split(string(raw), "\x00")
	// The final NUL leaves one empty field, and some kernels emit several. Keeping
	// them would make argv[1] an empty string on every process on the machine.
	for len(fields) > 0 && fields[len(fields)-1] == "" {
		fields = fields[:len(fields)-1]
	}
	return fields, nil
}

// procParent returns a process's parent pid and its effective uid, both from
// /proc/<pid>/status.
//
// status rather than stat: field 4 of stat is the parent pid, but field 2 is the
// command name in parentheses and a command name may contain spaces and parentheses,
// which shifts every field after it for anything parsing by position. status is
// line-oriented and keyed by name, which is the same reason the loginctl parser maps
// its columns by header.
func procParent(pid string) (ppid int, uid uint32, err error) {
	raw, err := os.ReadFile(filepath.Join(procRoot, pid, "status"))
	if err != nil {
		return 0, 0, err
	}
	seen := 0
	for _, line := range strings.Split(string(raw), "\n") {
		key, val, ok := strings.Cut(line, ":")
		if !ok {
			continue
		}
		val = strings.TrimSpace(val)
		switch key {
		case "PPid":
			if ppid, err = strconv.Atoi(val); err != nil {
				return 0, 0, fmt.Errorf("/proc/%s/status has an unparsable PPid %q: %w", pid, val, err)
			}
			seen++
		case "Uid":
			// real, effective, saved, filesystem. The effective uid is the one that
			// owns the locker's D-Bus connection, and is what a setuid helper would
			// differ on.
			fields := strings.Fields(val)
			if len(fields) < 2 {
				return 0, 0, fmt.Errorf("/proc/%s/status has an unparsable Uid %q", pid, val)
			}
			u, err := strconv.ParseUint(fields[1], 10, 32)
			if err != nil {
				return 0, 0, fmt.Errorf("/proc/%s/status has an unparsable effective uid %q: %w", pid, fields[1], err)
			}
			uid = uint32(u)
			seen++
		}
	}
	if seen < 2 {
		return 0, 0, fmt.Errorf("/proc/%s/status carries neither PPid nor Uid", pid)
	}
	return ppid, uid, nil
}
