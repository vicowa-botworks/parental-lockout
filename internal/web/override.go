package web

import (
	"errors"
	"fmt"
	"net/http"
	"strconv"
	"time"

	"github.com/vicowa-botworks/parental-lockout/internal/config"
	"github.com/vicowa-botworks/parental-lockout/internal/schedule"
)

// The override routes: a parent letting one child out for a while.
//
// An override is the only mutation on this branch, and it is the one that most needs the
// discipline below, because it is the mutation a child has an incentive to try to cause and
// the one a parent needs to be able to prove afterwards. Every refusal therefore says which
// rule refused it, and every acceptance writes an audit line naming who granted it.

// overrideMinutes is the set of durations the UI may ask for.
//
// #581 replaced the ticket's three buttons with one dropdown of fifteen-minute
// steps from 15 minutes to eight hours, and this list is that dropdown: the
// template renders exactly these values, and a test ties the rendered options
// to this list so neither side can drift alone.
//
// The guardrail the original comment named still holds -- a free-form number
// is a footgun with nothing behind it -- and the range IS the guardrail:
// bounded at both ends and stepped, so the largest a hand-crafted request can
// ask for is the largest the page offers.
var overrideMinutes = overrideMinuteSteps(15, 480, 15)

// overrideMinuteSteps is the ladder overrideMinutes is built from: from, to,
// step. A thirty-two-number literal is a list a test would have to re-type to
// check against, and the function is the one place the shape is written down.
func overrideMinuteSteps(from, to, step int) []int {
	out := make([]int, 0, (to-from)/step+1)
	for m := from; m <= to; m += step {
		out = append(out, m)
	}
	return out
}

// handleOverride grants or clears an override.
//
// The username comes from the path, so it is attacker-shaped text. It is never used to build
// a path or a command -- it is compared against the accounts the daemon already knows -- and
// an unknown name is refused rather than written down, because an override for an account
// that does not exist is a record that says somebody was let out and no such person exists.
func (s *Server) handleOverride(w http.ResponseWriter, r *http.Request) {
	name := r.PathValue("name")
	if name == "" {
		s.pageRefuse(w, r, http.StatusBadRequest, "no account was named")
		return
	}

	// #581 took the reason field off this form: the ticket says no reason is needed, and
	// the handler no longer reads one. What is on file now comes only from `plock unlock`,
	// which keeps its own discipline -- its --reason is required and judged there.

	cfg, err := s.readConfig()
	if err != nil {
		s.pageError(w, r, "the configuration could not be read", err)
		return
	}
	if !knownAccount(cfg, name) {
		s.pageRefuse(w, r, http.StatusNotFound,
			"that account is not managed on this machine")
		return
	}

	until, err := s.overrideUntil(cfg, name, r)
	if err != nil {
		s.pageRefuse(w, r, http.StatusUnprocessableEntity, err.Error())
		return
	}

	by := "unknown"
	if sess, ok := s.sessionFrom(r); ok {
		by = sess.Username
	}

	if err := s.mutateConfig(func(c *config.Config) error {
		// Re-checked inside the mutation. The cfg read above is outside the write lock, so
		// a concurrent request could have removed the account between the two. The check is
		// cheap and the alternative is writing an override for a name that stopped existing.
		if !knownAccount(c, name) {
			return errUnknownAccount
		}
		c.AddOverride(config.Override{Username: name, Until: until, By: by})
		return nil
	}); err != nil {
		if errors.Is(err, errUnknownAccount) {
			s.pageRefuse(w, r, http.StatusNotFound,
				"that account is not managed on this machine")
			return
		}
		s.mutateRefused(w, r, "the override could not be saved", err)
		return
	}

	s.auditAs("override.granted", fmt.Sprintf("%s until %s by %s", name,
		until.UTC().Format(time.RFC3339), by), s.auditActor(r))
	s.logf("web: %s override granted for %s until %s", requestID(r), name, until.Format(time.RFC3339))
	http.Redirect(w, r, "/", http.StatusSeeOther)
}

// handleOverrideClear removes an active override.
//
// Clearing is not the same as the override expiring: the child goes back under enforcement
// immediately, so this is a tightening and it is audited like one.
func (s *Server) handleOverrideClear(w http.ResponseWriter, r *http.Request) {
	name := r.PathValue("name")
	if name == "" {
		s.pageRefuse(w, r, http.StatusBadRequest, "no account was named")
		return
	}

	removed := false
	if err := s.mutateConfig(func(c *config.Config) error {
		removed = c.RemoveOverride(name)
		return nil
	}); err != nil {
		s.mutateRefused(w, r, "the override could not be cleared", err)
		return
	}
	if !removed {
		// Not an error, and not silence either: the page said "clear the override" and the
		// honest answer is that there was none, which the operator needs to hear because it
		// means the child is already back under enforcement.
		s.pageRefuse(w, r, http.StatusNotFound, "that account has no override to clear")
		return
	}

	by := "unknown"
	if sess, ok := s.sessionFrom(r); ok {
		by = sess.Username
	}
	s.auditAs("override.cleared", fmt.Sprintf("%s by %s", name, by), s.auditActor(r))
	http.Redirect(w, r, "/", http.StatusSeeOther)
}

// errUnknownAccount distinguishes "the account vanished under the write lock" from a save
// failure, so the handler can answer 404 rather than 503.
var errUnknownAccount = errors.New("the account is no longer managed")

// overrideUntil turns the form into an instant.
//
// "Until the current window ends" is resolved here rather than stored as a sentinel, because
// a stored sentinel would have to be re-resolved on every tick by whoever enforces it, and
// the window can change underneath it -- a parent editing the rule would silently extend or
// shorten an override that was supposed to be bounded. A concrete instant cannot drift.
func (s *Server) overrideUntil(cfg *config.Config, name string, r *http.Request) (time.Time, error) {
	now := s.now()

	if r.FormValue("scope") == "window" {
		end, ok := windowEnd(cfg, name, now)
		if !ok {
			return time.Time{}, errors.New("that account is not inside a window right now, " +
				"so there is no window end to unlock until")
		}
		return end, nil
	}

	raw := r.FormValue("minutes")
	m, err := strconv.Atoi(raw)
	if err != nil {
		return time.Time{}, fmt.Errorf("the override length %q is not a number of minutes", raw)
	}
	for _, ok := range overrideMinutes {
		if m == ok {
			return now.Add(time.Duration(m) * time.Minute), nil
		}
	}
	// The unit rides inside the range string ("... in fifteen-minute steps"); a
	// " minutes" here composes "steps minutes" -- the doubling the review at
	// 0cef297b measured, which four substring needles passed anyway.
	return time.Time{}, fmt.Errorf("an override may be %s, not %d",
		overrideMinutesRange(), m)
}

// overrideMinutesRange names the offered set the way a refusal has to name it:
// the endpoints and the step, because thirty-two numbers in a refusal is a
// refusal nobody reads. The unit rides in the string itself, so the caller's
// format supplies no unit of its own.
//
// No short-ladder arm: the ladder is a fixed compile-time value nothing shortens
// (overrideMinuteSteps(15, 480, 15)), so the endpoints exist by construction --
// a guard for a ladder that cannot happen would render "an override may be
// none", a sentence no reader could parse.
func overrideMinutesRange() string {
	return fmt.Sprintf("%d, %d, ..., %d in fifteen-minute steps",
		overrideMinutes[0], overrideMinutes[1], overrideMinutes[len(overrideMinutes)-1])
}

// knownAccount is the set of names an override may be granted for: an account the daemon
// manages in the config.
//
// Deliberately not the machine's whole account list. A human account with no config entry is
// not under enforcement, so an override for it would be a record of letting out somebody who
// was never held -- and the audit trail is the artifact a parent reads to find out what
// happened.
func knownAccount(c *config.Config, name string) bool {
	for i := range c.Users {
		if c.Users[i].Username == name {
			return true
		}
	}
	return false
}

// windowEnd finds when the account's current lockout window closes, through the same
// evaluator the enforcement loop uses so the two cannot disagree about when a child is free.
func windowEnd(c *config.Config, name string, now time.Time) (time.Time, bool) {
	var profileID string
	for i := range c.Users {
		if c.Users[i].Username == name {
			profileID = c.Users[i].ProfileID
			break
		}
	}
	if profileID == "" {
		return time.Time{}, false
	}
	for i := range c.Profiles {
		if c.Profiles[i].ID != profileID {
			continue
		}
		v := schedule.Evaluate(&c.Profiles[i], now)
		if !v.Active {
			return time.Time{}, false
		}
		return v.EndsAt, true
	}
	return time.Time{}, false
}
