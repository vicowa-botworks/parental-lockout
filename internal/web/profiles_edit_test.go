package web

import (
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"

	"github.com/vicowa-botworks/parental-lockout/internal/config"
)

// Ticket #102's write against a profile: the name the page heads it with. The timezone that
// used to be the other write is retired (#582) -- profiles no longer name a zone, so the only
// field a parent edits on the profile row is the one that labels it.

// profileFrom reads one profile out of the fixture's document through the production helper,
// so a test cannot pass by looking somewhere the handler did not write.
func profileFrom(t *testing.T, f *overrideFixture, id string) (config.Profile, bool) {
	t.Helper()
	f.mu.Lock()
	defer f.mu.Unlock()
	return findProfile(f.doc, id)
}

// snapshot takes the document the way the enforcement loop takes it: through the Config seam,
// which hands back a copy of the struct over slices the next write will not touch. Holding on
// to the result is exactly what the loop does across a tick.
func snapshot(t *testing.T, f *overrideFixture) *config.Config {
	t.Helper()
	c, err := f.load()
	if err != nil {
		t.Fatalf("the config seam failed: %v", err)
	}
	return c
}

// The collision check has to count ids as well as names, because the page prints an id as a
// label whenever a name is empty -- and Validate requires an id but never a name. Renaming a
// profile to another profile's id therefore recreates the identical-heading, identical-caption,
// identical-delete-confirmation pair that the refusal exists to prevent, arriving through the
// fallback rather than through the field.
func TestARenameOntoAnotherProfilesIDIsRefusedToo(t *testing.T) {
	f := newOverrideFixture(t)
	f.doc.Profiles = append(f.doc.Profiles,
		// Listed by its id, because its name is empty -- so "curfew" is a heading on the page.
		config.Profile{
			ID: "curfew", Name: "", Rules: []config.Rule{{ID: "r9", Days: []string{"sat"},
				Start: "20:00", End: "06:00", Enabled: true}},
		},
		// Listed by its name. Its id never appears as a heading, so taking it as a name
		// collides with nothing the operator can see.
		config.Profile{
			ID: "trips", Name: "Holiday rules", Rules: []config.Rule{{ID: "r10", Days: []string{"sat", "sun"},
				Start: "09:00", End: "19:00", Enabled: true}},
		})
	before := f.savesCount()

	rec := authPost(t, f.s, "/profiles/school/rename", "name=curfew")
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("status = %d, want 404/422; body %q", rec.Code, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name == "curfew" {
		t.Error("the rename landed, and the page now heads two profiles with the same word")
	}
	if n := f.savesCount() - before; n != 0 {
		t.Errorf("the refusal saved %d documents, want none", n)
	}

	// The other half, which is what keeps the rule the size of its reason. `trips` has a name,
	// so its id is never printed as a label and nothing about the page is ambiguous after this
	// rename. A check that refused every id would be refusing a legitimate edit -- and a
	// profile called after another's id is exactly how an operator labels a set they think of
	// by its config name.
	rec = authPost(t, f.s, "/profiles/school/rename", "name=trips")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("renaming onto the id of a profile that has a name answered %d, want 303; "+
			"body %q", rec.Code, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name != "trips" {
		t.Errorf("name = %q, want trips", p.Name)
	}
}

// An id from the URL that no profile carries is a 404, and it must not be a 404 that also
// wrote something -- the same shape as the delete route's, for the same reason.
func TestAWriteToAnUnknownProfileIsANotFoundThatChangedNothing(t *testing.T) {
	f := newOverrideFixture(t)
	before := f.savesCount()

	for _, tc := range []struct{ path, form string }{
		{"/profiles/nope/rename", "name=Renamed"},
	} {
		rec := authPost(t, f.s, tc.path, tc.form)
		if rec.Code != http.StatusNotFound {
			t.Errorf("%s answered %d, want 404; body %q", tc.path, rec.Code, rec.Body.String())
		}
	}

	if p, _ := profileFrom(t, f, "school"); p.Name != "School nights" {
		t.Errorf("a write to a profile that does not exist changed the one that does: %+v", p)
	}
	if n := f.savesCount() - before; n != 0 {
		t.Errorf("the refusals saved %d documents, want none", n)
	}
	audit := strings.Join(f.audited.Lines(), "\n")
	if strings.Contains(audit, "profile.renamed") {
		t.Errorf("refused writes are in the audit trail:\n%s", audit)
	}
}

func TestARenameRelabelsTheProfileWithoutTouchingAnythingElse(t *testing.T) {
	f := newOverrideFixture(t)
	before := f.savesCount()

	// The ticket's criterion is "a profile in use can be renamed", so the fixture has to be in
	// use, and the test has to say so. The assignment happens to be there today -- it is what
	// makes the dashboard test work -- but a fixture that quietly stopped assigning casey
	// would leave every rename assertion below green while the criterion went untested. A
	// precondition stated is a precondition that fails when it stops holding.
	inUse := false
	for _, u := range f.doc.Users {
		if u.ProfileID == "school" {
			inUse = true
		}
	}
	if !inUse {
		t.Fatal("no account is assigned to the profile being renamed, so this test is not " +
			"renaming a profile in use and proves nothing about that case")
	}

	rec := authPost(t, f.s, "/profiles/school/rename", "name=+Weeknight+curfew")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}

	p, ok := profileFrom(t, f, "school")
	if !ok {
		t.Fatal("the renamed profile is gone from the document")
	}
	if p.Name != "Weeknight curfew" {
		t.Errorf("name = %q, want %q", p.Name, "Weeknight curfew")
	}
	// The id is what every account points at. A rename that re-derived it would orphan casey
	// and make Validate refuse the document.
	if p.ID != "school" {
		t.Errorf("the rename changed the id to %q; accounts point at it", p.ID)
	}
	if n := f.savesCount() - before; n != 1 {
		t.Errorf("the rename saved %d documents, want exactly one", n)
	}
	audit := strings.Join(f.audited.Lines(), "\n")
	if !strings.Contains(audit, "profile.renamed") ||
		!strings.Contains(audit, `"School nights" -> "Weeknight curfew"`) {
		t.Errorf("the audit trail does not name the change it made:\n%s", audit)
	}
}

// The invariant the ticket names: two rules may already share a name, and a rename must not
// renumber or reorder them. Nothing here re-derives an id, and that is the point -- but "nothing
// here" is exactly what a later refactor breaks, so it is asserted.
func TestARenameLeavesTheRuleIDsAndOrderAlone(t *testing.T) {
	f := newOverrideFixture(t)
	f.mu.Lock()
	p, _ := findProfile(f.doc, "school")
	// Two rules of the same name, the shape TestTwoRulesOfTheSameNameGetDifferentIDs pins.
	p.Rules = append(append([]config.Rule(nil), p.Rules...),
		config.Rule{ID: "r2", Name: "weeknights", Days: []string{"fri"},
			AllDay: true, Enabled: true},
		config.Rule{ID: "r3", Name: "weeknights", Days: []string{"sat"},
			AllDay: true, Enabled: true})
	f.doc.UpsertProfile(p)
	before := append([]string(nil), ruleIDs(p.Rules)...)
	f.mu.Unlock()

	rec := authPost(t, f.s, "/profiles/school/rename", "name=Weeknights")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}

	after, _ := profileFrom(t, f, "school")
	if got := ruleIDs(after.Rules); strings.Join(got, ",") != strings.Join(before, ",") {
		t.Errorf("the rename renumbered or reordered the rules: was %v, now %v", before, got)
	}
}

func ruleIDs(rules []config.Rule) []string {
	out := make([]string, 0, len(rules))
	for _, r := range rules {
		out = append(out, r.ID)
	}
	return out
}

// config.Validate checks ids, never names, and nothing else will: the page heads each profile
// with its name and falls back to the id only when the name is empty, so two profiles called
// the same thing render two identical headings, two identical captions and two identical
// delete confirmations for different documents.
func TestARenameOntoAnotherProfilesNameIsRefused(t *testing.T) {
	f := newOverrideFixture(t)
	before := f.savesCount()
	f.mu.Lock()
	f.doc.UpsertProfile(config.Profile{ID: "weekend", Name: "Weekend rules",
		Rules: []config.Rule{{ID: "w1", Name: "sat",
			Days: []string{"sat"}, AllDay: true, Enabled: true}}})
	f.mu.Unlock()

	rec := authPost(t, f.s, "/profiles/school/rename", "name=Weekend+rules")
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("status = %d, want 422; body %q", rec.Code, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name != "School nights" {
		t.Errorf("the collision was stored anyway: %q", p.Name)
	}
	if p, _ := profileFrom(t, f, "weekend"); p.Name != "Weekend rules" {
		t.Errorf("the collision check wrote through the other profile: %q", p.Name)
	}
	if n := f.savesCount() - before; n != 0 {
		t.Errorf("the refusal saved %d documents, want none", n)
	}
	audit := strings.Join(f.audited.Lines(), "\n")
	if strings.Contains(audit, "profile.renamed") {
		t.Errorf("a refused rename is in the audit trail:\n%s", audit)
	}
}

// Saving the name that is already there is not a collision. Without the id check in the loop
// this is the refusal an operator cannot get out of: open the page, press Save name, be told
// the name is taken by a profile that is the one being edited.
func TestSavingAProfileItsOwnNameIsNotACollision(t *testing.T) {
	f := newOverrideFixture(t)

	rec := authPost(t, f.s, "/profiles/school/rename", "name=School+nights")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name != "School nights" {
		t.Errorf("name = %q, want it unchanged", p.Name)
	}
}

// A blank name is refused rather than stored. The template falls back to the id when the name
// is empty, so a blank field would not clear anything -- it would silently change what the
// heading says while looking like a form that had not been filled in.
func TestABlankNameIsRefusedRatherThanStoredAsEmpty(t *testing.T) {
	f := newOverrideFixture(t)
	before := f.savesCount()

	rec := authPost(t, f.s, "/profiles/school/rename", "name=+++")
	if rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("status = %d, want 422; body %q", rec.Code, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name != "School nights" {
		t.Errorf("the blank name was stored: %q", p.Name)
	}
	if n := f.savesCount() - before; n != 0 {
		t.Errorf("the refusal saved %d documents, want none", n)
	}
}

// The write has to survive the trip through the page: the form is what an operator actually
// submits, and a form whose action does not match a registered route, or that posts a field the
// handler does not read, is invisible to every test above. #582 retired the timezone write that
// used to share this test's table; the rename form is the one left, and it is the one that
// carries the profile's only remaining label.
func TestTheProfilePageCarriesAWorkingFormForTheRename(t *testing.T) {
	f := newOverrideFixture(t)

	// One session for the whole test. authGet logs in again, and a second login mints a
	// second session with its own token -- extracting the token from one page and posting it
	// under another is a csrf failure that has nothing to do with the form.
	resp, _ := login(t, f.s, "parent", "hunter2")
	c := cookieOf(t, resp)
	body := getWithSession(t, f.s, "/profiles", c)
	for _, want := range []string{
		`action="/profiles/school/rename"`,
		`name="name"`,
		`value="School nights"`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("the profiles page does not carry %s", want)
		}
	}

	// Submit the controls the page actually emitted, not a body the test assembled. The names
	// come off the rendered form; only the value being typed and the session's token are
	// supplied. That distinction is the whole point: a test that writes `name="name"` into its
	// own body is asserting that a string it typed matches a handler, which is true whether or
	// not the template emits that field at all. Rename the input in the template and the page
	// posts a field the handler never reads -- every real press of the button answers 422 --
	// while an assembled body keeps passing.
	//
	// TestEveryFormOnEveryPageCarriesTheToken already proves a token is present on every
	// rendered form; what nothing else proves is that this form round-trips -- that the field
	// the template emits is the field the handler reads, and that the answer is a saved write
	// rather than a refusal wearing the same 303. The Location is the assertion, not a detail:
	// a refusal to authenticate and a saved write are both 303, and only where it points tells
	// them apart.
	token := csrfTokenIn(body)
	if token == "" {
		t.Fatal("the rendered page carries no CSRF token to submit")
	}
	rec := submitWithSession(t, f.s, c, "/profiles/school/rename",
		encodeRenderedForm(renderedFormFields(t, body, "/profiles/school/rename"),
			map[string]string{"name": "Weeknight curfew"}, token))
	if loc := rec.Header().Get("Location"); rec.Code != http.StatusSeeOther || loc != "/profiles" {
		t.Fatalf("submitting the rendered rename form answered %d Location=%q, want 303 to "+
			"/profiles; body %q", rec.Code, loc, rec.Body.String())
	}
	if p, _ := profileFrom(t, f, "school"); p.Name != "Weeknight curfew" {
		t.Errorf("the rendered rename form wrote %q, want Weeknight curfew", p.Name)
	}
}

// renderedFormFields reads the named controls a browser would submit from the <form> on the
// page whose action is action, in document order. It reuses the same regexes the route-coverage
// guard reads forms with, so the two cannot disagree about what a form contains.
//
// It refuses a <select> rather than skipping it. A helper that silently drops a control type
// would hand back a short list and the submission would fail for a reason that has nothing to
// do with the field the test is trying to pin.
func renderedFormFields(t *testing.T, body, action string) []string {
	t.Helper()
	for _, blk := range formBlockRe.FindAllStringSubmatch(body, -1) {
		tag := formTagRe.FindString(blk[0])
		a := actionAttr.FindStringSubmatch(tag)
		if a == nil || a[1] != action {
			continue
		}
		var names []string
		for _, c := range controlRe.FindAllStringSubmatch(blk[1], -1) {
			if strings.EqualFold(c[1], "select") {
				t.Fatalf("the form posting to %s carries a <select>, which this helper refuses "+
					"to read rather than drop", action)
			}
			n := nameAttr.FindStringSubmatch(c[2])
			if n == nil {
				continue // a control with no name posts nothing, so it identifies nothing
			}
			names = append(names, n[1])
		}
		if len(names) == 0 {
			t.Fatalf("the form posting to %s emits no named control at all", action)
		}
		return names
	}
	t.Fatalf("the page carries no form posting to %s", action)
	return nil
}

// encodeRenderedForm turns those names into the body the browser would send: every emitted
// field is posted, the token the page carries goes in the csrf field, and the typed values
// replace the prefilled ones. A field the template stopped emitting is absent from the body
// because it is absent from the page -- which is exactly the failure this round-trip exists to
// catch, so it is not filled in here.
func encodeRenderedForm(names []string, typed map[string]string, token string) string {
	form := url.Values{}
	for _, n := range names {
		if n == csrfField {
			form.Set(n, token)
			continue
		}
		form.Set(n, typed[n])
	}
	return form.Encode()
}

// getWithSession fetches a page under a session the caller already holds, so the token read
// out of the body belongs to the same session the form is submitted with.
func getWithSession(t *testing.T, s *Server, path string, c *http.Cookie) string {
	t.Helper()
	req := httptest.NewRequest("GET", path, nil)
	req.Header.Set("Accept", "text/html")
	req.AddCookie(c)
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("GET %s under the session = %d, want 200", path, rec.Code)
	}
	return rec.Body.String()
}

// submitWithSession posts a body a real page emitted, under the session that page was fetched
// with, changing nothing about the body. authPost appends its own token, which is right for
// testing the gate and wrong for testing a form: the point here is that the token the page put
// in the field is the one the handler accepts, and that the field names match.
func submitWithSession(t *testing.T, s *Server, c *http.Cookie, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest("POST", path, strings.NewReader(body))
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.Header.Set("Accept", "text/html")
	req.AddCookie(c)
	req.RemoteAddr = "192.0.2.71:1"
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	return rec
}

func csrfTokenIn(body string) string {
	const marker = `name="csrf" value="`
	i := strings.Index(body, marker)
	if i < 0 {
		return ""
	}
	rest := body[i+len(marker):]
	end := strings.Index(rest, `"`)
	if end < 0 {
		return ""
	}
	return rest[:end]
}
