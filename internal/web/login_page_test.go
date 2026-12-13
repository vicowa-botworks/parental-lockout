package web

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

// The login page links its own stylesheet by its hashed URL (#559), the way the shell links
// app.css -- and not by the shell's: the login document is the one page that is not the shell,
// and app.css carries the shell's layout and its dark-mode variables, neither of which the
// pre-auth page asks for.
//
// The hashed link is also the only shape the page's styling can take. The site CSP is
// `default-src 'self'` with no style-src, so an inline <style> block and every style=""
// attribute are blocked by the browser; TestThePageHasNoInlineScriptOrStyleToBeBlockedByTheCSP
// keeps the markup on that side of the line, and this test keeps the page's styling linked
// rather than absent -- the failure where the stylesheet exists, is embedded, and is simply
// never referenced.
func TestTheLoginPageLinksItsStylesheetByItsHashedURL(t *testing.T) {
	s := pageServer(t, pageConfig(), nil, nil, nil, nil)
	// No session cookie: handleLoginPage renders the page to a caller it has not agreed with,
	// and redirects a signed-in one to /.
	req := httptest.NewRequest("GET", "/login", nil)
	req.Header.Set("Accept", "text/html")
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("GET /login = %d, want the page", rec.Code)
	}
	body := rec.Body.String()
	if !strings.Contains(body, "/static/login.") {
		t.Errorf("the login stylesheet is not linked:\n%s", body)
	}
	if strings.Contains(body, `href="/static/login.css"`) {
		t.Error("the login stylesheet is linked unhashed; a content hash is the reason the " +
			"immutable header on /static/ assets is honest")
	}
}

// The capture driver signs in the way a person does: it fills `input[name=username]` and
// `input[name=password]` and submits their form (testing/capture/cdp.py, sign_in()). #559
// restructured the page around a centred box, and a restructure is exactly where those
// selectors would quietly go: the form still posts to /login and both inputs still carry the
// names, or the capture run dies somewhere far from the edit that broke it -- and the run is
// the only thing that sees the page in a browser.
func TestTheLoginPageKeepsTheFormTheCaptureDriverFills(t *testing.T) {
	s := pageServer(t, pageConfig(), nil, nil, nil, nil)
	req := httptest.NewRequest("GET", "/login", nil)
	req.Header.Set("Accept", "text/html")
	rec := httptest.NewRecorder()
	s.Handler().ServeHTTP(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("GET /login = %d, want the page", rec.Code)
	}
	body := rec.Body.String()

	formAt := strings.Index(body, "<form")
	endAt := strings.Index(body, "</form>")
	if formAt < 0 || endAt < formAt {
		t.Fatalf("the page has no <form> to fill:\n%s", body)
	}
	form := body[formAt:endAt]
	for _, want := range []string{
		`method="post"`,
		`action="/login"`,
		`name="username"`,
		`name="password"`,
		`type="password"`,
	} {
		if !strings.Contains(form, want) {
			t.Errorf("the login form lost %q, which the capture driver (and every browser) signs in through:\n%s", want, body)
		}
	}
}
