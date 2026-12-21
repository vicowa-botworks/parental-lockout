package schedule

import (
	"strings"
	"testing"
	"time"

	"github.com/vicowa-botworks/parental-lockout/internal/config"
)

// A rule that enforces nothing on every day of the year is reported, not silently
// skipped.
//
// The evaluator's own answer for the shape is "empty", which is right — reading
// the same time in both boxes as an overnight window would lock the child out
// around the clock. But a rule that never fires is indistinguishable, on screen,
// from a rule that fires and is being obeyed, and the parent has no way to find
// out. This is the case the skip-is-visible justification depends on.
func TestProfileErrorsReportsARuleThatEnforcesNothing(t *testing.T) {
	pinLocal(t, "UTC")
	for _, tc := range []struct{ start, end string }{
		{"22:00", "22:00"},
		{"00:00", "00:00"},
		{"06:30", "06:30"},
	} {
		p := profile(rule("typo", []string{"mon"}, tc.start, tc.end))

		errs := ProfileErrors(p)
		if len(errs) != 1 {
			t.Fatalf("%s-%s: ProfileErrors = %v, want one problem", tc.start, tc.end, errs)
		}
		if msg := errs[0].Error(); !strings.Contains(msg, "enforces nothing") {
			t.Errorf("%s-%s: %q, want it to say the rule enforces nothing", tc.start, tc.end, msg)
		}

		// Reported and still skipped: the rule must not lock anyone out.
		if v := Evaluate(p, at(time.UTC, 2026, 10, 12, 12, 0)); v.Active {
			t.Errorf("%s-%s locked the account out on a Monday: %+v", tc.start, tc.end, v)
		}
	}
}

// A rule that is legal and merely emptied by the clock on one date is not
// reported. The parent typed two valid times; the calendar is what moved, and a
// warning every March would train everyone to ignore the list.
func TestProfileErrorsStaysQuietAboutARuleTheClockEmptied(t *testing.T) {
	transitionDay(t, pinLocal(t, "Europe/Berlin"), 23*time.Hour)

	// Both ends inside the deleted hour: empty on that date, ordinary on every
	// other day of the year.
	p := profile(daily("02:15", "02:45"))
	if errs := ProfileErrors(p); errs != nil {
		t.Errorf("ProfileErrors = %v, want nil: the rule is legal, the clock is not", errs)
	}
}

// A malformed rule and an unresolvable zone are different problems and both are
// reported, so a parent fixing the zone still sees the typo in the rule.
// A malformed rule is reported by name, so a parent fixing the file sees which
// rule is the one not doing anything. #582 retired the second problem this
// test used to carry beside it -- the unresolvable zone -- with the field that
// could hold one.
func TestProfileErrorsReportsAMalformedRule(t *testing.T) {
	p := &config.Profile{
		ID: "kid",
		Rules: []config.Rule{
			rule("good", []string{"mon"}, "09:00", "10:00"),
			rule("bad", []string{"Tues"}, "09:00", "10:00"),
		},
	}

	errs := ProfileErrors(p)
	if len(errs) != 1 {
		t.Fatalf("ProfileErrors = %v, want the bad rule reported", errs)
	}
	if !strings.Contains(errs[0].Error(), "Tues") {
		t.Errorf("reported %v, want the error to name the bad day", errs)
	}
}
