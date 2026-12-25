package web

import (
	"net/http"
	"net/http/httptest"
	"net/url"
	"regexp"
	"strconv"
	"strings"
	"testing"
	"time"

	"github.com/vicowa-botworks/parental-lockout/internal/config"
)

// The override control, read out of the rendered page rather than assumed.
//
// #66's review found that nothing on any page posted to the override routes: the handler,
// the CSRF gate and the audit line were all tested, and the buttons the ticket describes
// were never in the markup, so the only way to grant an override was to hand-craft the
// request. That is the same shape as #59's dead sign-out button -- a control that exists in
// the code and not on the screen -- and it survived a green suite for the same reason: every
// test built its own body.
//
// So these tests render the dashboard, find the form in the HTML, and post what the page
// actually says to post. A dropped hidden field, a renamed action, a button that stops
// carrying its minutes, or a token that is not this session's all fail here.

// submitRe matches a named submit button. A browser posts the clicked button's name and
// value and no other button's, so the form's remaining buttons -- "Unlock" and the clear
// form's single button -- are still one request each, and the test has to pick one the
// way a finger does.
var submitRe = regexp.MustCompile(`(?s)<button\b[^>]*name="([^"]+)"[^>]*value="([^"]*)"[^>]*>`)

func formButtons(fragment string) [][2]string {
	var out [][2]string
	for _, m := range submitRe.FindAllStringSubmatch(fragment, -1) {
		out = append(out, [2]string{m[1], m[2]})
	}
	return out
}

// renderedGet fetches a page as a browser under one session and returns the body plus that
// session's token, so the caller can check the page was handed the real one.
func renderedGet(t *testing.T, s *Server, cookies []*http.Cookie) (string, *httptest.ResponseRecorder) {
	t.Helper()
	rec := httptest.NewRecorder()
	req := httptest.NewRequest("GET", "/", nil)
	req.Header.Set("Accept", "text/html")
	for _, c := range cookies {
		req.AddCookie(c)
	}
	s.Handler().ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("GET / = %d, want 200; body %q", rec.Code, rec.Body.String())
	}
	return rec.Body.String(), rec
}

// postAsRendered submits exactly the fields the page emitted, plus the one button a click
// would add, plus whatever the human typed into a blank field.
func postAsRendered(t *testing.T, s *Server, cookies []*http.Cookie, action string,
	fields map[string]string, button [2]string, typed map[string]string) *httptest.ResponseRecorder {
	t.Helper()
	form := url.Values{}
	for k, v := range fields {
		form.Set(k, v)
	}
	for k, v := range typed {
		form.Set(k, v)
	}
	if button[0] != "" {
		form.Set(button[0], button[1])
	}
	req := httptest.NewRequest("POST", action, strings.NewReader(form.Encode()))
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.Header.Set("Accept", "text/html")
	req.RemoteAddr = "192.0.2.44:5555"
	for _, c := range cookies {
		req.AddCookie(c)
	}
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	return rec
}

// pickButton finds the named button with the given value, and fails the test rather than
// silently posting without it -- a form whose buttons lost their name would otherwise be
// "tested" by a request that carries no duration at all.
func pickButton(t *testing.T, buttons [][2]string, name, value string) [2]string {
	t.Helper()
	for _, b := range buttons {
		if b[0] == name && b[1] == value {
			return b
		}
	}
	t.Fatalf("the rendered form has no %s=%s button; the page offers no way to send it. buttons: %v",
		name, value, buttons)
	return [2]string{}
}

// firstSelectValue returns the value a browser sends for the form's minutes dropdown when
// no option is marked selected: the first option's. Since #601 that is the `none`
// option's, which is legitimately empty -- the failure it refuses is a dropdown that lost
// its options altogether, which cannot be "tested" by a request that carries no duration
// at all.
func firstSelectValue(t *testing.T, fragment string) string {
	t.Helper()
	m := regexp.MustCompile(`(?s)<select\b[^>]*name="minutes"[^>]*>(.*?)</select>`).
		FindStringSubmatch(fragment)
	if m == nil {
		t.Fatalf("the rendered form has no minutes dropdown; the window button's form lost "+
			"its select. Rendered form: %s", fragment)
	}
	om := regexp.MustCompile(`<option\b[^>]*value="([^"]*)"`).FindStringSubmatch(m[1])
	if om == nil {
		t.Fatalf("the minutes dropdown offers no options; the window button would post no "+
			"duration. Rendered form: %s", fragment)
	}
	return om[1]
}

// TestTheDashboardOverrideFormGrantsAsRendered is the whole point: the button on the screen
// produces a granted override through the real chain.
func TestTheDashboardOverrideFormGrantsAsRendered(t *testing.T) {
	f := newOverrideFixture(t)
	resp, wantToken := login(t, f.s, "parent", "hunter2")
	cookies := resp.Cookies()

	body, _ := renderedGet(t, f.s, cookies)
	action, fields := parseForm(t, body, "/users/casey/override")

	got, ok := fields["csrf"]
	if !ok {
		t.Fatalf("the rendered override form carries no csrf field, so every click is refused by the "+
			"CSRF gate. Rendered form: %s", formFragment(body, action))
	}
	if got != wantToken {
		t.Errorf("the form carries csrf %q, want this session's token %q", got, wantToken)
	}
	// #581 took the reason field off this form: no reason is needed, so the page offers no
	// way to give one, and the handler reads none.
	if regexp.MustCompile(`(?s)<input\b[^>]*name="reason"`).MatchString(formFragment(body, action)) {
		t.Errorf("the rendered form still carries a reason field the ticket removed. "+
			"Rendered form: %s", formFragment(body, action))
	}

	// The duration is a dropdown now, not buttons: the form's `minutes` field is a select
	// whose options are the durations, and a grant posts the chosen option's value.
	m := regexp.MustCompile(`(?s)<select\b[^>]*name="minutes"[^>]*>(.*?)</select>`).
		FindStringSubmatch(formFragment(body, action))
	if m == nil {
		t.Fatalf("the rendered form has no minutes dropdown; the ticket replaced the duration "+
			"buttons with one. Rendered form: %s", formFragment(body, action))
	}
	var options []string
	for _, om := range regexp.MustCompile(`(?s)<option\b[^>]*value="([^"]*)"`).
		FindAllStringSubmatch(m[1], -1) {
		options = append(options, om[1])
	}
	// #601 put `none` in front of the server's set: the initial selection is the
	// absence of a choice, and the durations after it are exactly what the handler
	// accepts, in order. A list on either side that drifts is the failure this check
	// exists to name.
	if len(options) != len(overrideMinutes)+1 {
		t.Fatalf("the dropdown offers %d options and the handler accepts %d durations: "+
			"the page must offer `none` plus every duration, in order: %v",
			len(options), len(overrideMinutes), options)
	}
	if options[0] != "" {
		t.Errorf("option 0 is %q, want the empty value: #601 makes \"none\" the initial "+
			"selection, and the browser sends the first option's value with the window click",
			options[0])
	}
	for i, want := range overrideMinutes {
		if options[i+1] != strconv.Itoa(want) {
			t.Errorf("option %d is %q, want the handler's %d", i+1, options[i+1], want)
		}
	}

	rec := postAsRendered(t, f.s, cookies, action, fields, [2]string{},
		map[string]string{"minutes": "15"})
	if rec.Code == http.StatusForbidden {
		t.Fatal("the rendered override form was rejected by the CSRF check; the button does nothing")
	}
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("POST as rendered = %d, want 303; body %q", rec.Code, rec.Body.String())
	}

	got2 := f.overrides()
	if len(got2) != 1 {
		t.Fatalf("the document holds %d overrides after one rendered grant, want 1: %+v", len(got2), got2)
	}
	if got2[0].Username != "casey" {
		t.Errorf("granted %+v, want casey", got2[0])
	}
	if got2[0].Reason != "" {
		t.Errorf("granted %+v with a reason, want none: the form has no reason field", got2[0])
	}
	// 15 minutes: the option the test chose, posted the way the page's form posts it.
	if d := got2[0].Until.Sub(insideWindow); d != 15*time.Minute {
		t.Errorf("the override runs %v from now, want 15m (the option that was chosen)", d)
	}
}

// TestTheDashboardWindowButtonEndsAtTheWindow covers the fourth button. It is the one whose
// value the page cannot compute -- the instant comes from the schedule -- so a form that
// posted a stale end time would look identical in the HTML.
func TestTheDashboardWindowButtonEndsAtTheWindow(t *testing.T) {
	f := newOverrideFixture(t)
	resp, _ := login(t, f.s, "parent", "hunter2")
	cookies := resp.Cookies()

	body, _ := renderedGet(t, f.s, cookies)
	action, fields := parseForm(t, body, "/users/casey/override")
	click := pickButton(t, formButtons(formFragment(body, action)), "scope", "window")

	// A browser posts the select's value with every button of the form it submits, and no
	// option is marked selected, so the browser sends the first option's value along with
	// the window click. parseForm reads only <input> elements, so the test carries that
	// field the way the page carries it: a handler that ever read `minutes` before
	// `scope` would change what this button does, and a request that never carried the
	// select would stay green through it.
	rec := postAsRendered(t, f.s, cookies, action, fields, click,
		map[string]string{"minutes": firstSelectValue(t, formFragment(body, action))})
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("POST as rendered = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	got := f.overrides()
	if len(got) != 1 {
		t.Fatalf("overrides = %+v, want one", got)
	}
	// The fixture's window closes 06:30 the next day; the override must land on that instant
	// rather than on a duration, which is the difference this button exists for.
	if d := got[0].Until.Sub(insideWindow); d.Minutes() != 450 {
		t.Errorf("the window override ends %v from now, want 7h30m (the window end)", d)
	}
}

// TestTheDashboardClearFormRemovesTheOverrideAsRendered runs the pair end to end: grant with
// the form the page renders, then clear with the form that replaces it once an override is
// open. The clear form is a second piece of markup and can be broken on its own.
func TestTheDashboardClearFormRemovesTheOverrideAsRendered(t *testing.T) {
	f := newOverrideFixture(t)
	resp, _ := login(t, f.s, "parent", "hunter2")
	cookies := resp.Cookies()

	body, _ := renderedGet(t, f.s, cookies)
	action, fields := parseForm(t, body, "/users/casey/override")
	// The setup grant posts the dropdown's 30-minute option the way the page posts it.
	if rec := postAsRendered(t, f.s, cookies, action, fields, [2]string{},
		map[string]string{"minutes": "30"}); rec.Code != http.StatusSeeOther {
		t.Fatalf("setup grant = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	if len(f.overrides()) != 1 {
		t.Fatal("setup did not grant an override, so the clear form has nothing to clear")
	}

	// Re-render: the clear form only exists on a row that says "open override".
	body, _ = renderedGet(t, f.s, cookies)
	clearAction, clearFields := parseForm(t, body, "/users/casey/override/clear")
	if _, ok := clearFields["csrf"]; !ok {
		t.Fatalf("the rendered clear form carries no csrf field, so taking an override away is "+
			"impossible from the page. Rendered form: %s", formFragment(body, clearAction))
	}
	rec := postAsRendered(t, f.s, cookies, clearAction, clearFields, [2]string{}, nil)
	if rec.Code == http.StatusForbidden {
		t.Fatal("the rendered clear form was rejected by the CSRF check")
	}
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("POST clear as rendered = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	if got := f.overrides(); len(got) != 0 {
		t.Errorf("overrides = %+v after the rendered clear, want none", got)
	}
}

// TestTheDashboardCarriesOneFormPerAccount is what stops a single hand-written row from
// standing in for the page. A form built outside the range would render one control for the
// whole table and still pass every test above.
func TestTheDashboardCarriesOneFormPerAccount(t *testing.T) {
	f := newOverrideFixture(t)
	f.mu.Lock()
	f.doc.Users = append(f.doc.Users,
		config.User{Username: "alexis", ProfileID: "school", Enabled: true},
		config.User{Username: "robin", ProfileID: "school", Enabled: true})
	f.mu.Unlock()

	resp, _ := login(t, f.s, "parent", "hunter2")
	body, _ := renderedGet(t, f.s, resp.Cookies())

	for _, name := range []string{"casey", "alexis", "robin"} {
		if !strings.Contains(body, `action="/users/`+name+`/override"`) {
			t.Errorf("no override form for %q on the rendered dashboard; the page controls one "+
				"account and not the others", name)
		}
	}
}

// TestTheDashboardLockoutCellNamesTheBonusEnd is #601's lockout column, in the two states
// the fixture's clock can reach: a row locked out inside the window answers "Locked out
// until" with the window's end, and a row whose bonus is open answers "Will lock at" with
// the bonus's own end -- ahead of the "scheduled, not enforced" the row switch also marks
// an in-window bonus row with, which is the order the ticket's last item exists to pin. The
// old wording ("not now; next at") is gone from the page.
func TestTheDashboardLockoutCellNamesTheBonusEnd(t *testing.T) {
	f := newOverrideFixture(t)
	resp, _ := login(t, f.s, "parent", "hunter2")
	cookies := resp.Cookies()

	body, _ := renderedGet(t, f.s, cookies)
	// The fixture's clock is insideWindow (23:00, inside the 21:00-06:30 window), so
	// casey is held and the column's answer is the window's end.
	if cell := lockoutCellOf(t, body); !strings.HasPrefix(cell, "Locked out until ") {
		t.Errorf("the held row's Lockout cell reads %q; #601 has it answer \"Locked out until\" "+
			"with the unlock time", cell)
	}
	if strings.Contains(body, "not now; next at") {
		t.Error("the dashboard still says \"not now; next at\"; #601 renamed the column's wording")
	}

	// Grant 30 minutes of bonus time: the fixture's clock is insideWindow, so the bonus
	// ends at 23:30, and casey is inside the window -- the switch marks the row
	// ScheduledButNotEnforcing too, and the bonus end is the answer the ticket asks the
	// column for.
	action, fields := parseForm(t, body, "/users/casey/override")
	rec := postAsRendered(t, f.s, cookies, action, fields, [2]string{},
		map[string]string{"minutes": "30"})
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("setup grant = %d, want 303; body %q", rec.Code, rec.Body.String())
	}

	body, _ = renderedGet(t, f.s, cookies)
	cell := lockoutCellOf(t, body)
	want := "Will lock at " + insideWindow.Add(30*time.Minute).Format("15:04")
	if !strings.Contains(cell, want) {
		t.Errorf("the bonus row's Lockout cell reads %q; want %q: the bonus ends at now+30m "+
			"and #601 has the column say so, ahead of \"scheduled, not enforced\"", cell, want)
	}
}

// TestTheDashboardLockoutCellNamesTheNextLock is #601's other half of the column: a row
// that is not held answers "Will lock at" with the schedule's next start. The fixture's
// frozen clock sits inside the window, so this test moves the clock to a noon outside it --
// after logging in under the new instant, so the session is minted against the clock the
// page is rendered under.
func TestTheDashboardLockoutCellNamesTheNextLock(t *testing.T) {
	s := pageServer(t, pageConfig(), nil, nil, nil, nil)
	// Noon the day after the fixture's day: outside the 21:00-06:30 window, and past
	// the login the render will do under this clock.
	s.Now = func() time.Time { return time.Date(2026, 3, 19, 12, 0, 0, 0, time.Local) }

	rec := authGet(t, s, "/")
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want 200: %s", rec.Code, rec.Body.String())
	}
	cell := lockoutCellOf(t, rec.Body.String())
	// The next window start after Thursday noon is the rule's own 21:00.
	if !strings.Contains(cell, "Will lock at 21:00") {
		t.Errorf("the unlocked row's Lockout cell reads %q; want \"Will lock at 21:00\": #601 "+
			"has the column answer with the schedule's next start when nothing is held", cell)
	}
}

// TestTheBonusDropdownShipsItsOwnApplier pins the other half of #601: the dropdown has no
// submit button any more, so the only thing on the page that can send it is the change
// listener app.js registers. If that listener goes, the form is a decoration -- it
// renders, it offers durations, and nothing a parent can reach ever grants one, which is
// #59's dead control wearing a dropdown. The button it replaced was pinned by its markup;
// this is the same pin, moved to the script that carries the gesture now.
func TestTheBonusDropdownShipsItsOwnApplier(t *testing.T) {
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
		`addEventListener("change"`,
		`select.name !== "minutes"`,
		`post(form.action, { minutes: value })`,
	} {
		if !strings.Contains(body, needle) {
			t.Errorf("the served app.js has no %s: the bonus dropdown renders but nothing on "+
				"the page can send it, so no grant is reachable from the screen", needle)
		}
	}
}
