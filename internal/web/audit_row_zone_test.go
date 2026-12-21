package web

import (
	"context"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/vicowa-botworks/parental-lockout/internal/audit"
)

// #210: the audit row's stamp must belong to the row, not to whoever reads it.
//
// The trail stores an instant and an offset -- `Writer.marshal` writes `Format(time.RFC3339Nano)`
// (`internal/audit/audit.go:264`), so `2026-03-18T21:33:05.000-04:00` -- and no zone name. The page
// used to ask for a name anyway (`{{.At.Format "2006-01-02 15:04:05 MST"}}`), and what `MST`
// prints for a parsed instant depends on the process's `time.Local`: `time.Parse` hands back a value
// carrying the *local* zone when the parsed offset happens to match that zone's abbreviation at that
// instant, and a zone whose name is the bare offset when it does not. Measured, one stored string,
// three values of `TZ` on the same nine lines of Go:
//
//	TZ=America/New_York  MST=2026-03-18 21:33:05 EDT    Z07=2026-03-18 21:33:05-04:00
//	TZ=UTC               MST=2026-03-18 21:33:05 -0400  Z07=2026-03-18 21:33:05-04:00
//	TZ=Asia/Kolkata      MST=2026-03-18 21:33:05 -0400  Z07=2026-03-18 21:33:05-04:00
//
// So the offset is the row's and the abbreviation is the reader's. A daemon started by the service
// manager inherits no `TZ` (`deploy/plock.service` sets none), which means the common host renders
// every row in the trail with a name it invented on the spot -- and the one column a parent quotes
// when they telephone about a lockout is the one column that is a coincidence of the environment.

// oneRowTrail is a trail file as the writer leaves it: an RFC3339Nano instant with a numeric offset
// and no zone name anywhere. It is written to a real file and read by the real `audit.Reader` rather
// than assembled as a `Record`, because the defect lives in the step between those two -- the
// `time.Parse` in `decodeRecord` (`internal/audit/reader.go:310`) -- and a hand-built `Record` with
// `time.UTC` renders `UTC` on every host: a fixture that cannot see the thing it claims to pin.
const oneRowTrail = `{"at":"2026-03-18T21:33:05.000-04:00","kind":"auth.success","username":"parent","actor":"parent"}` + "\n"

// zonePinEnv marks a process that was re-exec'd to run under one pinned zone. A child carrying it
// runs the body of its zone test directly; a process without it is the parent that re-execs. #587.
const zonePinEnv = "PLOCK_WEB_ZONE_PIN"

// zoneChildTimeout bounds one zone-pinned child. A single zone test is sub-second; this is a hang
// net, not a budget.
const zoneChildTimeout = 2 * time.Minute

// inZone reports whether this process is a zone-pinned child re-exec'd by runInZone.
func inZone() bool { return os.Getenv(zonePinEnv) != "" }

// zoneChildEnv is the parent's environment with any existing TZ dropped, so the child carries
// exactly one TZ. A duplicate would leave which zone the runtime loads undefined.
func zoneChildEnv(tz string) []string {
	out := make([]string, 0, len(os.Environ())+2)
	for _, e := range os.Environ() {
		if !strings.HasPrefix(e, "TZ=") {
			out = append(out, e)
		}
	}
	return append(out, "TZ="+tz, zonePinEnv+"=1")
}

// runInZone re-executes this test binary under TZ=name, running only the test matched by runPattern,
// and fails t unless the child passes.
//
// The zone is applied the way a host applies it: TZ is in the child's environment from its first
// instruction, so the runtime loads time.Local from it at startup. Measured on this host: TZ=Asia/
// Kolkata at exec gives the child time.Local=Asia/Kolkata, and an in-process os.Setenv afterwards
// does not move it -- which is the half the old useZone had to assign by hand. Nothing writes the
// process global while the child runs.
//
// That is the point of #587. It is a -race report of an in-process time.Local write -- the old
// useZone pin -- racing the runtime's delayed-timer delivery, which reads time.Local through
// time.Now (time.sendTime). A write made during the run cannot be made race-free against a clock
// reader the test does not own, so the write leaves the process: the child is a fresh process whose
// zone is its startup zone. internal/platform's forged-tree test already re-execs this same binary
// the same way; the zone now rides on that mechanism instead of on a global.
//
// The child is the same race-instrumented binary (os.Executable under `go test -race`), so a race
// inside the child is reported too. After this change the child holds no in-process time.Local write
// for the detector to catch.
func runInZone(t *testing.T, name, runPattern string) {
	t.Helper()
	if _, err := time.LoadLocation(name); err != nil {
		t.Skipf("no tzdata for %s on this host (%v); the zones this test compares are exactly what "+
			"it is about, so skipping is honest and failing on a zoneless container is not", name, err)
	}
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), zoneChildTimeout)
	defer cancel()
	cmd := exec.CommandContext(ctx, self, "-test.run="+runPattern, "-test.v")
	cmd.Env = zoneChildEnv(name)
	out, err := cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("the %s zone-pinned child did not pass: %v\n%s", name, err, out)
	}
	if !strings.Contains(string(out), "=== RUN") {
		t.Fatalf("the %s zone-pinned child ran no test; -test.run=%q matched nothing, and a rename "+
			"that dropped the pattern would otherwise pass silently\n%s", name, runPattern, out)
	}
	t.Logf("zone %s child output:\n%s", name, strings.TrimSpace(string(out)))
}

// whenCell returns the text of the row's `<time>` element and its `datetime` attribute, with the
// whitespace the template's own indentation adds taken out. Both halves are returned because the
// claim being tested is the relationship between them: the attribute has always carried the numeric
// offset, and the human-readable text is what disagreed with it.
func whenCell(t *testing.T, body string) (text, attr string) {
	t.Helper()
	start := strings.Index(body, `<time datetime="`)
	if start < 0 {
		t.Fatalf("the page has no <time> element at all:\n%s", flat(body))
	}
	head := body[start:]
	end := strings.Index(head, "</time>")
	if end < 0 {
		t.Fatalf("an unterminated <time>: %q", head[:min(len(head), 200)])
	}
	open := strings.Index(head, ">")
	// The attribute's closing quote, searched for AFTER the opening one: the first `"` in the
	// string is the one that opens the attribute value, and slicing to it is a range [16:15] panic
	// (measured, on the first run of this helper).
	const open2 = `<time datetime="`
	attrEnd := strings.Index(head[len(open2):], `"`)
	if attrEnd < 0 {
		t.Fatalf("an unterminated datetime attribute: %q", head[:min(len(head), 200)])
	}
	return flat(head[open+1 : end]), head[len(open2) : len(open2)+attrEnd]
}

// The row says the same thing whoever reads it, and says it the way the file says it.
//
// Each zone runs in its own re-exec'd child (runInZone), so the zone is the child's startup zone
// rather than an in-process write to time.Local (#587). The parent runs one child per zone and fails
// if any of them fails, which is the same claim the in-process version made: the When cell reads the
// stored instant's offset under every reader zone.
func TestTheAuditRowIsStampedTheSameWhoeverReadsIt(t *testing.T) {
	if inZone() {
		auditRowUnderTheStartupZone(t)
		return
	}
	for _, zone := range []string{"America/New_York", "UTC", "Asia/Kolkata", "Asia/Kathmandu"} {
		zone := zone
		t.Run(zone, func(t *testing.T) {
			runInZone(t, zone, "^TestTheAuditRowIsStampedTheSameWhoeverReadsIt$")
		})
	}
}

// auditRowUnderTheStartupZone is the child half: this process's time.Local was loaded from TZ at
// startup, so it renders the page once under that zone and asserts the When cell carries the stored
// instant's offset and the datetime attribute the instant.
func auditRowUnderTheStartupZone(t *testing.T) {
	t.Helper()
	path := filepath.Join(t.TempDir(), "audit.jsonl")
	if err := os.WriteFile(path, []byte(oneRowTrail), 0o600); err != nil {
		t.Fatal(err)
	}
	want := "2026-03-18 21:33:05 -04:00"
	s, _ := pageWithSeams(t)
	s.Trail = &audit.Reader{Path: path}
	rec := authGet(t, s, "/audit")
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, body %q", rec.Code, rec.Body.String())
	}
	text, attr := whenCell(t, rec.Body.String())
	t.Logf("TZ=%s rendered the When cell as %q", os.Getenv("TZ"), text)
	if text != want {
		t.Errorf("the When cell reads %q under TZ=%s; the stored instant is %q, so the cell "+
			"is printing something the trail does not contain", text, os.Getenv("TZ"), want)
	}
	// The attribute is the same instant in ISO form. If the two ever disagree, the page is
	// showing a reader one time and a machine another, and only one of them is in the HTML.
	if attr != "2026-03-18T21:33:05-04:00" {
		t.Errorf("datetime=%q, want the instant the file holds", attr)
	}
}

// The mechanism, pinned separately so the fix above cannot be "fixed" by pinning a local zone.
//
// This test asserts the thing that stays true whichever way the template renders: the offset a row
// carries is the row's, the abbreviation it prints is the reader's. A future change that answered
// #210 by forcing `time.Local` to America/New_York on the way in would make the test above pass on
// every host this developer owns, and would still be wrong for a parent whose events were recorded
// across a clock change in a zone the daemon has never heard of.
//
// As with the test above, each zone is its own re-exec'd child (#587), so the reader zone is the
// child's startup zone and no goroutine in this process races an in-process write to time.Local.
func TestTheReaderGivesTheOffsetAndNotTheName(t *testing.T) {
	if inZone() {
		readerOffsetUnderTheStartupZone(t)
		return
	}
	for _, zone := range []string{"America/New_York", "UTC", "Asia/Kolkata"} {
		zone := zone
		t.Run(zone, func(t *testing.T) {
			runInZone(t, zone, "^TestTheReaderGivesTheOffsetAndNotTheName$")
		})
	}
}

// readerOffsetUnderTheStartupZone is the child half: it parses the stored instant and formats it
// under this process's startup zone, asserting the offset is the row's and the abbreviation is the
// reader's. The zone it compares against comes from TZ, which is also what loaded time.Local.
func readerOffsetUnderTheStartupZone(t *testing.T) {
	t.Helper()
	const stored = "2026-03-18T21:33:05.000-04:00"
	zone := os.Getenv("TZ")
	at, err := time.Parse(time.RFC3339Nano, stored)
	if err != nil {
		t.Fatal(err)
	}
	if got := at.Format("2006-01-02 15:04:05Z07:00"); got != "2026-03-18 21:33:05-04:00" {
		t.Errorf("the offset moved with the reader: %s", got)
	}
	name := at.Format("MST")
	if zone == "America/New_York" {
		if name != "EDT" {
			t.Errorf("under TZ=America/New_York the abbreviation is %q, want EDT -- if this "+
				"ever reports UTC for a -04:00 instant then the premise of #210 has changed and "+
				"the template decision should be revisited, not this assertion quietly flipped", name)
		}
		return
	}
	if name != "-0400" {
		t.Errorf("under TZ=%s the abbreviation is %q, want the bare offset -0400", zone, name)
	}
}
