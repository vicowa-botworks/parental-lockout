package web

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// TestTheLockoutCountdownKeepsTheUntilTime pins #620: the countdown script may
// add the wait to the cell, but it may never replace the until time the server
// rendered. The old script overwrote the element's whole text with the bare
// delta, so the held row read "Locked out until 7h 11m" -- a duration wearing an
// "until"'s sentence, which is the defect #620 names. The fix caches the
// server's clock into data-clock on the first pass and re-prints it beside the
// wait on every pass after, leaving the server the only writer of the until time
// (D-0185). The gate has no JavaScript runtime, so the pin is on the served
// script's needles -- the same pin TestTheBonusDropdownShipsItsOwnApplier
// carries for #601's gesture, for the same reason: the script is the only place
// the defect lives.
func TestTheLockoutCountdownKeepsTheUntilTime(t *testing.T) {
	s := pageServer(t, pageConfig(), nil, nil, nil, nil)
	// pageServer wires the asset map but not the tree it reads from -- New does both,
	// and handleStatic refuses every request while the tree is nil.
	s.Static = Assets()
	// The script is served under its content hash -- the URL the page's own script tag
	// carries -- so the pin goes through the same hashed route a browser fetches.
	url, err := AssetURL(Assets(), "app.js")
	if err != nil {
		t.Fatalf("assets: %v", err)
	}
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, httptest.NewRequest("GET", url, nil))
	if rec.Code != http.StatusOK {
		t.Fatalf("GET %s = %d, want 200", url, rec.Code)
	}
	body := rec.Body.String()
	for _, needle := range []string{
		`el.getAttribute("data-clock")`,
		`el.setAttribute("data-clock", clock)`,
		`el.textContent = clock + wait`,
	} {
		if !strings.Contains(body, needle) {
			t.Errorf("the served app.js has no %s: #620 asks the countdown to keep the "+
				"server's until time and carry the wait beside it, and without this the "+
				"cell is a bare delta wearing an \"until\"'s sentence again", needle)
		}
	}
	// The defect's own line must not come back: replacing the element's whole text
	// with the delta is what #620 reports, whatever the rest of the script does.
	if strings.Contains(body, `el.textContent = seconds > 0 ? format(seconds) : "now"`) {
		t.Errorf("the served app.js has grown back #620's defect: the countdown replaces " +
			"the until time with the bare delta instead of keeping it beside the wait")
	}
}
