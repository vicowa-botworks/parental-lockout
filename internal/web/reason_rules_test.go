package web

import (
	"net/http"
	"net/url"
	"strings"
	"testing"
)

// The reason field is gone from the web form, and these tests are the contract that
// replaces its two old rules.
//
// #581 says "Remove the option to give a reason for letting someone out, no reason is
// needed", and the handler took the field with it: an override granted from the page
// carries no reason, and a reason field in a hand-crafted request is ignored rather than
// stored. The discipline did not disappear from the product -- `plock unlock` still
// requires --reason and judges it there, in its own tests -- but the web form no longer
// asks, because a control that asks for a sentence nobody reads is exactly the kind of
// thing this ticket exists to retire.

// TestAnOverrideIsGrantedWithNoReasonAtAll is the ticket's sentence, tested: the form the
// page renders posts no reason, and the grant lands.
func TestAnOverrideIsGrantedWithNoReasonAtAll(t *testing.T) {
	f := newOverrideFixture(t)

	rec := authPost(t, f.s, "/users/casey/override", "minutes=15")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	got := f.overrides()
	if len(got) != 1 {
		t.Fatalf("overrides = %+v, want one", got)
	}
	if got[0].Reason != "" {
		t.Errorf("stored reason = %q, want empty: the form has no reason field to fill",
			got[0].Reason)
	}
	// The audit line settles the grant without a sentence after a colon, because there is
	// no colon: the line names the account, the instant and the grantor.
	joined := strings.Join(f.audited.Lines(), "\n")
	if !strings.Contains(joined, "override.granted") || !strings.Contains(joined, "casey") {
		t.Errorf("the audit trail does not carry the grant: %q", joined)
	}
}

// TestAReasonFieldInACraftedRequestIsIgnored pins the other half: the handler reads no
// reason, so a hand-crafted request that still carries one stores nothing. The field is
// gone from the contract, not merely from the page -- a request built against the old
// form is answered, and its reason is not written down.
func TestAReasonFieldInACraftedRequestIsIgnored(t *testing.T) {
	f := newOverrideFixture(t)

	rec := authPost(t, f.s, "/users/casey/override",
		"minutes=15&reason="+url.QueryEscape("hand-crafted"))
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	got := f.overrides()
	if len(got) != 1 {
		t.Fatalf("overrides = %+v, want one", got)
	}
	if got[0].Reason != "" {
		t.Errorf("stored reason = %q, want empty: the handler no longer reads a reason field",
			got[0].Reason)
	}
}

// TestTheWindowScopeNeedsNoReasonEither covers the form's other control: "until the
// window ends" is resolved from the schedule, and the ticket's sentence applies to every
// way the form grants an override, not only the duration one.
func TestTheWindowScopeNeedsNoReasonEither(t *testing.T) {
	f := newOverrideFixture(t)

	rec := authPost(t, f.s, "/users/casey/override", "scope=window")
	if rec.Code != http.StatusSeeOther {
		t.Fatalf("status = %d, want 303; body %q", rec.Code, rec.Body.String())
	}
	got := f.overrides()
	if len(got) != 1 || got[0].Reason != "" {
		t.Errorf("overrides = %+v, want one with no reason", got)
	}
}
