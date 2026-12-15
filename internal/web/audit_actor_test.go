package web

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/vicowa-botworks/parental-lockout/internal/audit"
)

// The Account column's attribution (#564): the web writer records who caused a
// mutation, the page names that actor for a record that carries no target, and the
// filter finds an admin's events by the admin's name.
//
// The defect these pin: every admin event rendered "nobody" in the Account column and
// was invisible to the ?user= filter, because the writer recorded a constant Actor and
// no Username, and the page rendered Username alone. The daemon's own lockout events
// carry a Username; only the web writer's did not.

// An admin mutation is attributed to the admin who performed it. The login is real --
// authPost signs in and carries the session's CSRF token -- so the actor is the
// session's username, not a value the fixture invented, and the trail's answer to "who
// made this change" is a name an operator recognises.
func TestAnAdminMutationIsAuditedAsTheAdminWhoPerformedIt(t *testing.T) {
	f := newAssignFixture(t)
	rec := authPost(t, f.s, "/users/ada/profile", "profile=school&enabled=on")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, body %s", rec.Code, rec.Body.String())
	}
	lines := strings.Join(f.audited.Lines(), "\n")
	if !strings.Contains(lines, "user.assigned") {
		t.Fatalf("the assignment was not audited at all; audit:\n%s", lines)
	}
	if !strings.Contains(lines, "actor=parent") {
		t.Errorf("the audit line does not name the admin who performed it; the trail is what "+
			"answers \"who changed this at 2am\", and the audit was:\n%s", lines)
	}
}

// A pre-authentication event carries no actor: the failure is real and the trail must
// hold it, but no account performed it, and an empty actor is recorded as empty rather
// than guessed at -- a trail that attributes an event to an account that did not
// perform it is worse than one that says nothing.
func TestAPreAuthenticationEventIsAuditedWithNoActor(t *testing.T) {
	s, _, audited := newTestServer(t, &stubAuth{username: "parent", password: "hunter2"})
	rec := httptest.NewRecorder()
	req := httptest.NewRequest("POST", "/login",
		strings.NewReader("username=parent&password=wrong"))
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.RemoteAddr = "192.0.2.71:1"
	s.Handler().ServeHTTP(rec, req)
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("status = %d, want 401", rec.Code)
	}
	lines := strings.Join(audited.Lines(), "\n")
	if !strings.Contains(lines, "auth.failure") {
		t.Fatalf("the failed login was not audited; audit:\n%s", lines)
	}
	for _, line := range audited.Lines() {
		if !strings.Contains(line, "auth.failure") {
			continue
		}
		// The sink records an empty actor as the bare marker, so the line ends at
		// "actor=" -- nothing after it is the empty actor, not a missing capture.
		if !strings.HasSuffix(line, "actor=") {
			t.Errorf("a pre-authentication failure was attributed to someone: %q", line)
		}
	}
}

// The Account column names the account a record is about, falls back to the actor for
// a record that carries no target, and says "nobody" only for a record neither field
// names. Three rows, three cells, three different facts -- and the admin row's detail
// deliberately omits the actor's name, so the only place "parent" can come from on the
// page is the Account cell itself.
func TestTheAuditPageNamesTheActorForAnAdminEvent(t *testing.T) {
	rows := []audit.Record{
		// An admin mutation: about the machine's configuration, so it carries the actor
		// and no target.
		{At: insideWindow, Kind: "user.assigned", Actor: "parent",
			Detail: "account ada profile school enabled"},
		// The engine's own event: about a child, and no actor -- nobody did anything,
		// a window opened.
		{At: insideWindow.Add(-time.Minute), Kind: "lockout.entered", Username: "casey",
			RuleName: "weeknights"},
		// A pre-authentication event: neither field, and "nobody" is its honest cell.
		{At: insideWindow.Add(-2 * time.Minute), Kind: "auth.failure",
			Detail: "192.0.2.71"},
	}
	s, _, _ := pageWithTrail(t, audit.Tail{Records: rows, FilesRead: 1}, nil)
	body := flat(authGet(t, s, "/audit").Body.String())
	for _, want := range []string{
		`<td data-label="Account">parent</td>`,
		`<td data-label="Account">casey</td>`,
		`<td data-label="Account"><span class="muted">nobody</span></td>`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("the page never renders %s:\n%s", want, body)
		}
	}
}

// The filter finds an admin's events by the admin's name. Before #564 the filter matched
// Username alone, so every admin event -- every mutation the interface can perform --
// was invisible to it. The engine's own events are found by the target they are about,
// exactly as they were.
func TestTheAuditFilterFindsAdminEventsByTheirActor(t *testing.T) {
	rows := []audit.Record{
		{At: insideWindow, Kind: "user.assigned", Actor: "parent",
			Detail: "account ada profile school enabled"},
		{At: insideWindow.Add(-time.Minute), Kind: "lockout.entered", Username: "casey",
			RuleName: "weeknights"},
	}
	s, _, _ := pageWithTrail(t, audit.Tail{Records: rows, FilesRead: 1}, nil)

	body := flat(authGet(t, s, "/audit?user=parent").Body.String())
	if !strings.Contains(body, "user.assigned") {
		t.Errorf("the admin's own mutation is invisible to a filter on the admin's name:\n%s",
			body)
	}
	if strings.Contains(body, "casey") {
		t.Error("filtering to the admin also showed the child's lockout; the filter is exact " +
			"on either field, not a merge of the two")
	}
	if !strings.Contains(body, "1 of the 2 most recent") {
		t.Errorf("the filtered page never said it showed 1 of the 2 records it read:\n%s", body)
	}

	body = flat(authGet(t, s, "/audit?user=casey").Body.String())
	if !strings.Contains(body, "lockout.entered") {
		t.Errorf("the engine's own event is no longer found by the target it is about:\n%s",
			body)
	}
	if strings.Contains(body, "user.assigned") {
		t.Error("filtering to the child also showed the admin's mutation")
	}
}
