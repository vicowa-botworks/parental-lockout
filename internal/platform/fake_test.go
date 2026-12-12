package platform

import (
	"context"
	"os"
	"reflect"
	"sync"
	"testing"
)

// call is one recorded Run.
type call struct {
	argv []string
	env  []string
	uid  uint32
}

// fakeRunner is the only way these tests see what a backend asked for.
//
// The ticket's rule is that no test executes a real binary, and the reason is not
// tidiness: the assertions that matter are the exact argv and env a lock produces,
// and the only way to check them against a real loginctl is to actually lock a
// screen.
type fakeRunner struct {
	mu      sync.Mutex
	calls   []call
	respond func(argv []string) ([]byte, error)
}

func (f *fakeRunner) Run(ctx context.Context, argv []string, env []string, uid uint32) ([]byte, error) {
	f.mu.Lock()
	// Copy what was asked for. The caller owns the slice it passed in, and a backend
	// that reuses a scratch argv would otherwise rewrite its own history — the same
	// sharing bug the config package's edit helpers had, arriving from the other side.
	rec := call{
		argv: append([]string(nil), argv...),
		uid:  uid,
	}
	if env != nil {
		rec.env = append([]string(nil), env...)
	}
	f.calls = append(f.calls, rec)
	f.mu.Unlock()

	if f.respond == nil {
		return nil, nil
	}
	return f.respond(argv)
}

func (f *fakeRunner) Calls() []call {
	f.mu.Lock()
	defer f.mu.Unlock()
	return append([]call(nil), f.calls...)
}

// Argvs is what an argv assertion usually wants: the commands, in order.
func (f *fakeRunner) Argvs() [][]string {
	var out [][]string
	for _, c := range f.Calls() {
		out = append(out, c.argv)
	}
	return out
}

// wantArgv compares the recorded commands against want and reports the first
// difference with both sides printed in full, because a wrong argv is usually one
// element off in a way that a diff of quoted slices hides.
func wantArgv(t testing.TB, got, want [][]string) {
	t.Helper()
	if len(got) != len(want) {
		t.Errorf("%d command(s) run, want %d\ngot:  %v\nwant: %v", len(got), len(want), got, want)
		return
	}
	for i := range got {
		if !reflect.DeepEqual(got[i], want[i]) {
			t.Errorf("command %d:\n got %v\nwant %v", i, got[i], want[i])
		}
	}
}

// desktopUID is the uid every fixture session and every fixture process agrees on.
//
// It is a name rather than a literal because the locker corroborator matches on it: a
// fixture that invents a locker at 1000 while the session is 1001 does not "fail to
// corroborate for a reason", it silently tests the wrong thing. The uid check is real,
// so the uid has to be shared on purpose.
//
// It is derived from the process, not written down, because the corroborator also asks
// whether the session user could have written the binary -- and the fixture's binaries
// are owned by whoever runs the tests. A literal that happens to equal the runner's uid
// makes every honest tree look forgeable. GitHub-hosted ubuntu-latest runs as `runner`,
// uid 1001, which is exactly what this constant used to be: four tests red on the runner
// and green on any developer machine, with the tempting wrong fix being to weaken the
// rule. See the self-check in linkExe, which refuses to run at all if the collision
// comes back.
var desktopUID = fixtureSessionUID()

// fixtureSessionUID picks a uid that cannot be the one running the tests.
//
// os.Getuid()+1 is enough for the collision to be impossible in the common case, and the
// writability rule then sees what a real machine shows: a root-owned locker the session
// user cannot touch.
//
// uid 0 is refused rather than worked around. Running the suite as root makes every file
// on the box owned by the session, so the writability rule would reject everything for a
// reason that has nothing to do with the code under test -- and a test that always
// rejects cannot tell an honest tree from a forged one.
func fixtureSessionUID() uint32 {
	if os.Getuid() == 0 {
		return 60000
	}
	return uint32(os.Getuid()) + 1
}

// desktopSession is the shape logind reports for a real desktop session. Tests build
// through it rather than spelling the fields out, because isLockable requires Class and
// Seat and a bare Session{Type: "x11"} is now correctly refused — a session that never
// came from a listing is not something to hand to lock-session.
func desktopSession(id string) Session {
	return Session{
		ID: id, Username: "kid", UID: desktopUID,
		Class: "user", Seat: "seat0", Type: "x11", State: "active",
	}
}

// waylandSession is desktopSession with logind's Type switched to wayland: the session
// type the locker's parent rule is keyed on (#530). Same shape, one field changed, so
// a test that needs the other type does not have to spell the session out.
func waylandSession(id string) Session {
	s := desktopSession(id)
	s.Type = "wayland"
	return s
}

// confirming makes a Mock also satisfy Confirmer.
//
// Mock itself deliberately does NOT implement Confirmer. That is not an oversight: the
// chain has a branch for "a backend accepted the request and cannot prove the screen is
// locked", and if the shared test double always confirmed, that branch would never be
// exercised by anything.
type confirming struct {
	*Mock
	yes bool
	err error
}

func (c confirming) LockConfirmed(context.Context, Session) (bool, error) { return c.yes, c.err }

// corroborating is a double whose yes the chain is told to believe even when the session
// was already reporting itself locked.
//
// The distinction is the whole of #29. LockedHint is written through a method login1
// authorizes by uid alone, so "the session says it is locked" is a statement by the party
// being locked out, and it stops being evidence about *this* lock the moment it was
// already true beforehand. A backend that can add evidence the controlled user did not
// put there says so through Corroborator; this is how a test says the same thing.
//
// Tests that want "the lock took" now have to pick one of two stories — the state changed
// under us, or someone can prove it — and that is the point: the old double could not
// tell them apart, which is how a pre-set hint defeated the chain.
type corroborating struct {
	*Mock
	yes bool
	err error
}

func (c corroborating) LockConfirmed(context.Context, Session) (bool, error) { return c.yes, c.err }
func (c corroborating) Corroborated() bool                                   { return true }

// backendAt takes one backend out of the chain New builds, for tests that need to
// exercise a backend's optional interfaces. The chain is what callers hold, so this is
// the honest route to the thing underneath it.
func backendAt(t *testing.T, c *Chain, i int) Platform {
	t.Helper()
	if i >= len(c.backends) {
		t.Fatalf("chain has %d backend(s), wanted index %d", len(c.backends), i)
	}
	return c.backends[i]
}
