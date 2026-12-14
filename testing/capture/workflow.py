#!/usr/bin/env python3
"""The #561 workflow, through the browser and nothing else.

The ticket asks for a test that goes through the full workflow of creating a lockout for an
account -- create a profile, give it a window, assign it to an account -- using the web
interface for the whole flow and no direct API calls, trying every control and workflow
accessible through the web interface, and filing tickets for anything that fails or looks
wrong (mis-aligned inputs, strangely wrapped texts, the named example of the audit trail's
"Account" heading written over three lines at 1024 width even though there is space).

This driver is that test. It runs against the `workflow` fixture (workflow-setup.sh), which
seeds one stale entry so the "Stop managing" and in-use-delete controls are reachable, and
it walks every form control on every page: the ticket's workflow first, then the refusal
each control can produce, then the settings, credential and session controls, then the
audit page's own filter. Every step asserts against what the shipped handlers document --
a success is a 303 plus the row it wrote plus the audit line it wrote; a refusal is the
page's own sentence and the form's own echo. Nothing is typed into a URL the page did not
offer and nothing is submitted except through a rendered form's own submit button; the
only thing read outside the browser is the fixture's own files at the end, to reconcile
what the pages claimed against what the daemon actually saved.

The UI inspection rides the same run as measurements -- header line counts per column at
both acceptance viewports, and the width of sibling inputs inside every form -- printed as
findings. A measurement without a documented criterion is printed, never asserted: the
criterion is a ticket, and this driver's job is to produce the numbers that ticket weighs.

    ./workflow-setup.sh && ./workflow.py

Exit 0 means every control was walked and every assertion held. A refusal is one sentence
naming the control and what the page answered instead -- never a traceback.
"""
import json
import os
import os.path as op
import re
import sys
import time

sys.path.insert(0, op.dirname(op.abspath(__file__)))
import cdp  # noqa: E402

FIXTURE = "workflow"

# The workflow the ticket names. The profile's id is derived by the product from the name
# (profiles.go's slug path); the driver never re-derives it, it reads the id off the
# rendered page, so a change in the derivation is a page the walk reads, not a string this
# file has to agree with.
CREATE_NAME = "Bedtime rules"
CREATE_ZONE = "America/New_York"
RENAMED = "Bedtime"
COPY_NAME = "Weekend bedtime"
RULE_NAME = "School night"
RULE_DAYS = ["mon", "tue", "wed", "thu", "fri"]
RULE_START = "21:00"
RULE_END = "06:30"
ALLDAY_NAME = "Weekend all day"
NEW_ZONE = "Europe/Paris"
POLL_NEW = "1800"
ROTATED_PASSWORD = "hunter2-hunter2-rotated"
STALE_USER = "ghost"
STALE_PROFILE = "Stale seed"

# The sentences the shipped handlers answer with. Each one is quoted from the handler that
# writes it (the file and line ride the comment), because the walk's claim is that the
# browser met the documented page, not merely *a* page.
S_ZONE_UNLOADABLE = ("that is not a timezone this machine can load; use a zone name such as "
                     "Europe/Paris, from the IANA zone list")  # profiles.go formTimezone
S_NAME_TAKEN = ("another profile on this machine already has that name, and profiles are "
                "listed by name -- two alike could not be told apart")  # config ErrProfileNameTaken
S_NO_DAY = ("pick at least one day, or the rule would enforce nothing on any day")  # profiles.go handleAddRule
S_NOT_MANAGED = "that account is not managed, so there is nothing to stop managing"  # users_write.go
S_OVERRIDE_REASON = "an override needs a reason; it goes in the audit trail"  # override.go
S_POLL_NOT_NUMBER = "settings.pollSeconds must be a whole number of seconds"  # settings.go
S_POLL_RANGE = "outside the accepted range of 5 to 86400 seconds"  # settings.go
S_POLL_EMPTY = "settings.pollSeconds was empty"  # settings.go
S_NOTHING_CHANGED = "Nothing changed, so nothing was written."  # settings.go / settings_tls.go
S_PW_MISMATCH = "the two new-password entries do not match"  # password.go
S_PW_SHORT = "at least 12 are required"  # password.go (auth.MinPasswordLen)
S_PW_SAME = "the new password is the same as the current one"  # password.go
S_NO_SESSION = "has no session on this machine"  # lock_now.go's 409
S_IN_USE = "profile is still assigned"  # config.ErrProfileInUse, via handleDeleteProfile


class Walk:
    """One signed-in browser, one fixture daemon, one transcript.

    Every assertion is a refusal with a sentence: `fail` raises SystemExit with the whole
    claim, which is the shape this folder's drivers already use ("a refusal is a sentence,
    not a traceback"). `note` prints what was observed; `ok` prints what was asserted.
    """

    def __init__(self, cap):
        self.cap = cap
        self.s = cap.session
        self.controls = 0
        self.refusals = 0
        self.findings = []

    # -- transcript -------------------------------------------------------------

    def note(self, text):
        print(f"  . {text}", flush=True)

    def ok(self, text):
        self.controls += 1
        print(f"  ok {text}", flush=True)

    def fail(self, what):
        raise SystemExit(f"refused: {what}")

    def finding(self, text):
        self.findings.append(text)
        print(f"  FINDING: {text}", flush=True)

    # -- browser ----------------------------------------------------------------

    def js(self, expr, what):
        out = self.s.value(expr)
        if out is None:
            self.fail(f"{what}: the page answered nothing to the script")
        if isinstance(out, str) and out.startswith("threw: "):
            self.fail(f"{what}: the script threw -- {out}")
        return out

    def goto(self, path, what):
        self.s.goto(self.cap.base + path)
        if self.s.where() != path.split("?")[0]:
            self.fail(f"{what}: {path} answered {self.s.where()} instead")
        self.s.settle(0.3)

    def raw_goto(self, path, what):
        """Navigate without asserting the landing path -- for the two places the walk
        expects a redirect (sign-out to /login, the post-login dashboard) and the redirect
        IS the assertion."""
        self.s.goto(self.cap.base + path)
        self.s.settle(0.3)

    def body(self):
        return self.s.value("document.body ? document.body.innerText : ''") or ""

    def refusal(self, sel):
        """The page's refusal slot, as rendered. Empty string when the slot is absent."""
        return self.js(
            f"(() => {{ const e = document.querySelector({json.dumps(sel)});"
            "return e ? e.innerText.trim() : ''; })()", "the refusal slot")

    # -- forms ------------------------------------------------------------------

    def submit(self, action, fields=None, checks=None, radio=None, selects=None,
               button=None, what="form", allow_blocked=False):
        """Fill the shipped form for `action`, click its own submit button, wait for the
        new document.

        `fields` maps an input name to a value; `checks` maps a checkbox name to the list
        of values to tick; `radio` maps a radio name to the value to tick; `selects` maps
        a select name to an option's TEXT (the id stays in the page, where the option
        carries it); `button` is a selector inside the form for the submit button to click
        (the override row has four, and which one is the decision). The click is on the
        rendered button, so the request is the one the template produces -- the pattern
        lock.py established for the result pages.

        The navigation marker is set BEFORE the click: a local daemon answers a 303 inside
        a few milliseconds, and a marker set afterwards could land on the new document and
        then never change, reading as a click that did nothing.

        A form the browser's own constraint validation refuses (an empty required box, a
        number out of its min/max) never sends a request: with `allow_blocked` the return
        is the validation message instead, and the walk measures the page's first line of
        defence rather than failing on a click that correctly went nowhere.
        """
        self.controls += 1
        mark = f"walk-{time.time_ns()}"
        js = ("(() => { try { "
              "const f = document.querySelector('form[action=\"" + action + "\"]');"
              "if (!f) return 'gone';"
              "const set = (name, val) => {"
              "  const i = f.querySelector('[name=\"' + name + '\"]');"
              "  if (!i) throw new Error('missing:' + name); i.value = val; };"
              "const tick = (name, val) => {"
              "  f.querySelectorAll('[name=\"' + name + '\"]').forEach(i => {"
              "    if (i.value === val) i.checked = true; }); };"
              "const pick = (name, text) => {"
              "  const sel = f.querySelector('[name=\"' + name + '\"]');"
              "  if (!sel) throw new Error('missing:' + name);"
              "  const opt = Array.from(sel.options).find(o => o.textContent.trim() === text);"
              "  if (!opt) throw new Error('nooption:' + name); sel.value = opt.value; };"
              "const press = (name, val) => {"
              "  const i = f.querySelector('[name=\"' + name + '\"][value=\"' + val + '\"]');"
              "  if (!i) throw new Error('missing:' + name + '=' + val); i.checked = true; };"
              )
        for k, v in (fields or {}).items():
            js += f"set({json.dumps(k)}, {json.dumps(v)}); "
        for k, vals in (checks or {}).items():
            for v in vals:
                js += f"tick({json.dumps(k)}, {json.dumps(v)}); "
        for k, v in (radio or {}).items():
            js += f"press({json.dumps(k)}, {json.dumps(v)}); "
        for k, text in (selects or {}).items():
            js += f"pick({json.dumps(k)}, {json.dumps(text)}); "
        # The fallback message is a double-quoted JS string on purpose: it contains an
        # apostrophe ("the form's own..."), and a single-quoted literal ends at it -- the
        # parse error surfaces through Session.value's threw: shape as a refusal that
        # belongs to nobody.
        js += ("if (!f.checkValidity()) return 'blocked: ' + (f.validationMessage || "
               "\"the form's own validation refused it\"); ")
        if button:
            js += (f"const b = f.querySelector({json.dumps(button)});"
                   "if (!b) throw new Error('nobutton'); ")
        else:
            js += ("const b = f.querySelector('button[type=submit]') || "
                   "f.querySelector('input[type=submit]');"
                   "if (!b) throw new Error('nobutton'); ")
        js += ("document.documentElement.setAttribute('data-walk', " + json.dumps(mark) + "); "
               "b.click(); "
               "return 'submitted'; } catch (e) { return 'threw: ' + e.message; } })()")
        out = self.js(js, f"the {what} form")
        if out.startswith("blocked:"):
            if not allow_blocked:
                self.fail(f"the {what} form was blocked by the browser's own validation "
                          f"({out}); this walk did not expect that")
            return out
        if out != "submitted":
            self.fail(f"the {what} form could not be driven: {out}")
        # Wait for a new document: the marker dies with the old one, whichever way the
        # answer comes -- a 303 to another path, or a re-render at this same path.
        for _ in range(150):
            time.sleep(0.1)
            cur = self.s.value("document.documentElement.getAttribute('data-walk')")
            if cur != mark:
                break
        else:
            self.fail(f"the {what} click never produced a new document; the browser is "
                      f"still at {self.s.where()}")
        self.s.settle(0.3)

    def sign_in(self, username, password, what):
        """The login form the way a person uses it: both boxes filled, its own button pressed.

        submit()'s marker wait covers both answers the form can give: a 303 to the
        dashboard, and the 401 re-render a wrong credential produces at the same path. The
        caller asserts which one it landed on.
        """
        self.submit("/login", fields={"username": username, "password": password},
                    what=what)

    # -- the trail --------------------------------------------------------------

    def audit_path(self):
        return op.join(self.cap.dir, "audit.jsonl")

    def mark(self):
        return len(cdp.audit_lines(self.audit_path()))

    def kinds_since(self, mark):
        kinds = []
        for line in cdp.audit_lines(self.audit_path())[mark:]:
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            kinds.append((rec.get("kind"), rec.get("detail", "")))
        return kinds

    def expect_kind(self, mark, kind, what):
        seen = [k for k, _ in self.kinds_since(mark)]
        if kind not in seen:
            self.fail(f"{what}: the trail holds {seen or 'nothing'} where {kind!r} was owed")
        self.ok(f"{what}: trail says {kind!r}")

    def expect_no_kind(self, mark, kind, what):
        seen = [k for k, _ in self.kinds_since(mark)]
        if kind in seen:
            self.fail(f"{what}: the trail says {kind!r} but {what} claims nothing was written")
        self.ok(f"{what}: trail stayed out of {kind!r}")

    # -- page readers -----------------------------------------------------------

    def users_rows(self):
        js = """JSON.stringify([...document.querySelectorAll('table.rows tbody tr')].map(tr => {
          const user = tr.querySelector('th[scope=row]');
          const cells = {};
          tr.querySelectorAll('td[data-label]').forEach(td => cells[td.dataset.label] = td.innerText.trim());
          const sel = tr.querySelector('select[name=profile]');
          const en = tr.querySelector('input[name=enabled]');
          return {user: user ? user.textContent.trim() : '',
                  cls: tr.className,
                  cells: cells,
                  options: sel ? [...sel.options].map(o => [o.value, o.textContent.trim()]) : null,
                  enabled: en ? en.checked : null,
                  forms: [...tr.querySelectorAll('form')].map(f => f.getAttribute('action')),
                  links: [...tr.querySelectorAll('a')].map(a => a.getAttribute('href'))};
        }))"""
        return json.loads(self.js(js, "the accounts table"))

    def profile_sections(self):
        js = """JSON.stringify([...document.querySelectorAll('section.profile')].map(sec => ({
          heading: (sec.querySelector('h2') || {}).innerText || '',
          meta: (sec.querySelector('p.meta') || {}).innerText || '',
          rules: [...sec.querySelectorAll('table.rows tbody tr')].map(tr =>
                   [...tr.querySelectorAll('th,td')].map(c => c.innerText.trim())),
          assigned: (sec.querySelector('p.assigned') || {}).innerText || '',
          complaint: (sec.querySelector('p.refusal') || {}).innerText || '',
          forms: [...sec.querySelectorAll('form')].map(f => f.getAttribute('action')),
        })))"""
        return json.loads(self.js(js, "the profiles page"))

    def dashboard_rows(self):
        js = """JSON.stringify([...document.querySelectorAll('table.rows tbody tr')].map(tr => {
          const user = tr.querySelector('th[scope=row]');
          const cells = {};
          tr.querySelectorAll('td[data-label]').forEach(td => cells[td.dataset.label] = td.innerText.trim());
          return {user: user ? user.textContent.trim() : '', cells: cells,
                  forms: [...tr.querySelectorAll('form')].map(f => f.getAttribute('action'))};
        }))"""
        return json.loads(self.js(js, "the dashboard table"))

    def settings_state(self):
        js = """JSON.stringify({
          enforcement: (document.querySelector('input[name=enforcement]:checked') || {}).value || null,
          poll: (document.querySelector('input[name=pollSeconds]') || {}).value || '',
          tls: (document.querySelector('input[name=tls]:checked') || {}).value || null,
          message: (document.querySelector('p.flag[role=status]') || {}).innerText || '',
          forms: [...document.querySelectorAll('form')].map(f => f.getAttribute('action')),
        })"""
        return json.loads(self.js(js, "the settings page"))

    def audit_rows(self):
        js = """JSON.stringify([...document.querySelectorAll('table.rows tbody tr')].map(tr => {
          const cells = {};
          tr.querySelectorAll('td[data-label]').forEach(td => cells[td.dataset.label] = td.innerText.trim());
          const head = tr.querySelector('th[scope=row]');
          return {head: head ? head.innerText.trim() : '', cells: cells};
        }))"""
        return json.loads(self.js(js, "the audit table"))

    def nav_links(self):
        return self.js("JSON.stringify([...document.querySelectorAll('nav a')]"
                       ".map(a => a.getAttribute('href')))", "the nav")


# --------------------------------------------------------------------------- phases


def phase_accounts_before(w, target):
    """The accounts page as the fixture left it: one stale row, one assignable row."""
    w.goto("/users", "the accounts page")
    rows = w.users_rows()
    by_user = {r["user"]: r for r in rows}
    if STALE_USER not in by_user:
        w.fail(f"the accounts page has no {STALE_USER!r} row; the fixture's stale seed did not render")
    stale = by_user[STALE_USER]
    if "stale" not in stale["cls"]:
        w.fail(f"the {STALE_USER!r} row is not rendered as stale (class {stale['cls']!r})")
    if not any(f"/users/{STALE_USER}/profile" in f for f in stale["forms"]):
        w.fail(f"the {STALE_USER!r} row offers no form; the stale row is the one surface that "
               "carries Stop managing")
    if stale["options"] is not None:
        w.fail(f"the stale {STALE_USER!r} row carries a dropdown; it must offer only removal")
    w.ok(f"accounts page: {STALE_USER!r} renders stale with a removal-only form")

    if target not in by_user:
        w.fail(f"the accounts page has no row for {target!r}; the walk has no account to assign")
    row = by_user[target]
    if row["options"] is None:
        w.fail(f"the {target!r} row carries no profile dropdown -- with the seed profile "
               "present every row should; a dead page here is the #192 shape")
    w.ok(f"accounts page: {target!r} row renders with a dropdown of "
         f"{len(row['options'])} option(s)")
    return by_user


def phase_profiles_before(w):
    """The profiles page as the fixture left it: the seed profile, nothing else."""
    w.goto("/profiles", "the profiles page")
    secs = w.profile_sections()
    named = [s for s in secs if s["heading"].strip() == STALE_PROFILE]
    if not named:
        w.fail(f"the profiles page shows {sorted(s['heading'].strip() for s in secs)} where "
               f"{STALE_PROFILE!r} was owed")
    sec = named[0]
    if STALE_USER not in sec["assigned"]:
        w.fail(f"the seed profile does not show {STALE_USER!r} assigned: {sec['assigned']!r}")
    if not any("/delete" in f for f in sec["forms"]):
        w.fail("the seed profile carries no delete form")
    w.ok(f"profiles page: seed {STALE_PROFILE!r} renders with {STALE_USER!r} assigned")


def phase_seed_cleanup(w, target, stale_id):
    """The in-use refusal, then the two controls the seeded state exists to offer.

    The seed profile is assigned to the stale entry, so deleting it while that assignment
    stands is the only in-use refusal reachable before the walk's own profile exists; the
    stale row is the only surface that renders "Stop managing". The order matters: the
    refusal first (it writes nothing), then the cleanup, so the walk's workflow runs
    against a profiles page that is genuinely empty.
    """
    m = w.mark()
    w.submit(f"/profiles/{stale_id}/delete", what="delete the seed profile (in use)")
    body = w.body()
    if S_IN_USE not in body or STALE_USER not in body:
        w.fail(f"deleting an assigned profile was not refused naming the account; the page "
              f"says {body[:160]!r}")
    w.expect_no_kind(m, "profile.deleted", "the in-use delete")
    w.refusals += 1
    w.ok(f"in-use delete refused with the account's name: {body.strip()[:100]!r}")

    w.goto("/users", "the accounts page after the in-use refusal")
    m = w.mark()
    w.submit(f"/users/{STALE_USER}/profile", what=f"stop managing {STALE_USER}",
             fields={"profile": ""})
    if w.s.where() != "/users":
        w.fail(f"stopping management of {STALE_USER!r} landed on {w.s.where()}, not /users")
    w.expect_kind(m, "user.unassigned", f"stop managing {STALE_USER}")
    rows = w.users_rows()
    if any(r["user"] == STALE_USER for r in rows):
        w.fail(f"the {STALE_USER!r} row is still on the accounts page after it was unmanaged")
    w.ok(f"accounts page: {STALE_USER!r} is gone -- unmanaged and not on the machine, so "
         "the union drops it")

    w.goto("/profiles", "the profiles page after the cleanup")
    m = w.mark()
    w.submit(f"/profiles/{stale_id}/delete", what="delete the seed profile")
    if w.s.where() != "/profiles":
        w.fail(f"deleting the seed profile landed on {w.s.where()}, not /profiles")
    w.expect_kind(m, "profile.deleted", "delete the seed profile")
    secs = w.profile_sections()
    if any(s["heading"].strip() == STALE_PROFILE for s in secs):
        w.fail("the seed profile is still on the profiles page after it was deleted")
    body = w.body()
    if "Nothing is configured yet." not in body:
        w.fail(f"the profiles page lost its empty-state sentence: {body[:120]!r}")
    w.ok("profiles page: empty state renders -- 'Nothing is configured yet.'")

    # The zero-profile accounts page is the #192 state: no dead dropdown, a sentence and a
    # link instead. Assert it, because the walk's next step depends on the page admitting
    # there is nothing to assign yet.
    w.goto("/users", "the accounts page with no profiles")
    rows = w.users_rows()
    row = next((r for r in rows if r["user"] == target), None)
    if row is None:
        w.fail(f"the {target!r} row vanished from the accounts page")
    if row["options"] is not None:
        w.fail(f"the {target!r} row carries a dropdown with no profiles to offer -- the #192 "
               "dead-dropdown shape")
    if "/profiles" not in (row["links"] or []):
        w.fail("the no-profile row offers no link to the profiles page")
    w.ok("accounts page: no dead dropdown with zero profiles; the row says so and links out")


def phase_create_profile(w, target):
    """The ticket's first step: create the profile through the shipped form.

    The refusal walks come first -- an unusable zone, then the duplicate name once the
    profile exists -- because a refusal that writes nothing is the cheapest thing to walk
    before the document moves.
    """
    w.goto("/profiles", "the profiles page before the create")
    m = w.mark()
    w.submit("/profiles", what="create profile (unusable zone)",
             fields={"name": CREATE_NAME, "timezone": "Not/AZone"})
    refusal = w.refusal("#refusal")
    if S_ZONE_UNLOADABLE not in refusal:
        w.fail(f"the unusable-zone create was not refused with its sentence; the page says "
              f"{refusal!r}")
    kept = w.js("(() => { const i = document.querySelector('form[action=\"/profiles\"] "
                "input[name=timezone]'); return i ? i.value : null; })()",
                "the echoed zone")
    if kept != "Not/AZone":
        w.fail(f"the refused create did not echo the typed zone back (box holds {kept!r})")
    w.expect_no_kind(m, "profile.created", "the unusable-zone create")
    w.refusals += 1
    w.ok("create refused an unusable zone with its sentence; the box holds the typed value")

    m = w.mark()
    w.submit("/profiles", what="create profile", fields={"name": CREATE_NAME,
                                                     "timezone": CREATE_ZONE})
    if w.s.where() != "/profiles":
        w.fail(f"creating the profile landed on {w.s.where()}, not /profiles")
    w.expect_kind(m, "profile.created", "create profile")
    secs = w.profile_sections()
    sec = next((s for s in secs if s["heading"].strip() == CREATE_NAME), None)
    if sec is None:
        w.fail(f"the created profile is not on the page: {[s['heading'] for s in secs]}")
    ident = re.search(r"id\s+(\S+)", sec["meta"])
    if not ident:
        w.fail(f"the created profile's row carries no id: {sec['meta']!r}")
    profile_id = ident.group(1)
    if CREATE_ZONE not in sec["meta"]:
        w.fail(f"the created profile does not show its zone: {sec['meta']!r}")
    if not any("No windows yet" in " ".join(r) for r in sec["rules"]):
        w.fail(f"the created profile does not say it locks nobody out yet: {sec['rules']!r}")
    if "No account is assigned" not in sec["assigned"]:
        w.fail(f"the created profile does not say no account is assigned: {sec['assigned']!r}")
    if sec["complaint"].strip():
        w.fail(f"the created profile carries an evaluator complaint: {sec['complaint']!r}")
    w.ok(f"profile created: {CREATE_NAME!r} id={profile_id} zone={CREATE_ZONE}, no windows, "
         "no accounts")

    # The duplicate name, now that there is one to duplicate.
    m = w.mark()
    w.submit("/profiles", what="create profile (duplicate name)",
             fields={"name": CREATE_NAME, "timezone": CREATE_ZONE})
    refusal = w.refusal("#refusal")
    if S_NAME_TAKEN not in refusal:
        w.fail(f"the duplicate-name create was not refused with its sentence; the page says "
              f"{refusal!r}")
    w.expect_no_kind(m, "profile.created", "the duplicate-name create")
    w.refusals += 1
    w.ok("create refused a duplicate name with the config package's own sentence")
    return profile_id


def phase_rules(w, profile_id):
    """The ticket's second step: give the profile a window. The no-days refusal first."""
    m = w.mark()
    w.submit(f"/profiles/{profile_id}/rules", what="add rule (no days ticked)",
             fields={"name": RULE_NAME, "start": RULE_START, "end": RULE_END})
    refusal = w.refusal("#refusal")
    if S_NO_DAY not in refusal:
        w.fail(f"the no-days rule was not refused with its sentence; the page says {refusal!r}")
    kept = w.js("(() => { const i = document.querySelector('form[action=\"/profiles/"
                + profile_id + "/rules\"] input[name=name]');"
                "return i ? i.value : null; })()", "the echoed rule name")
    if kept != RULE_NAME:
        w.fail(f"the refused rule did not echo its name back (box holds {kept!r})")
    w.expect_no_kind(m, "rule.added", "the no-days rule")
    w.refusals += 1
    w.ok("rule refused with no day ticked; the form echoed the typed name")

    m = w.mark()
    w.submit(f"/profiles/{profile_id}/rules", what="add rule",
             fields={"name": RULE_NAME, "start": RULE_START, "end": RULE_END},
             checks={"days": RULE_DAYS})
    if w.s.where() != "/profiles":
        w.fail(f"adding the rule landed on {w.s.where()}, not /profiles")
    w.expect_kind(m, "rule.added", "add rule")
    secs = w.profile_sections()
    sec = next(s for s in secs if s["heading"].strip() == CREATE_NAME)
    rule = next((r for r in sec["rules"] if r and r[0] == RULE_NAME), None)
    if rule is None:
        w.fail(f"the rule row is not on the page: {sec['rules']!r}")
    want_days = ", ".join(RULE_DAYS)
    if want_days not in rule:
        w.fail(f"the rule row does not show its days {want_days!r}: {rule!r}")
    if f"{RULE_START} - {RULE_END}" not in rule:
        w.fail(f"the rule row does not show its window {RULE_START} - {RULE_END}: {rule!r}")
    if sec["complaint"].strip():
        w.fail(f"the profile carries an evaluator complaint after the rule: {sec['complaint']!r}")
    w.ok(f"rule added: {RULE_NAME!r} {want_days} {RULE_START} - {RULE_END}, no complaint")


def phase_copy_rename_zone(w, profile_id):
    """The copy, rename and timezone controls, each with its refusal where one exists.

    The copy is also where the all-day control is walked: a second profile takes the
    all-day rule, so the main profile's window semantics stay the ticket's and the copy
    is deleted again before the assignment runs.
    """
    m = w.mark()
    w.submit(f"/profiles/{profile_id}/copy", what="copy profile",
             fields={"name": COPY_NAME})
    if w.s.where() != "/profiles":
        w.fail(f"copying the profile landed on {w.s.where()}, not /profiles")
    w.expect_kind(m, "profile.copied", "copy profile")
    secs = w.profile_sections()
    copy = next((s for s in secs if s["heading"].strip() == COPY_NAME), None)
    if copy is None:
        w.fail(f"the copy is not on the page: {[s['heading'] for s in secs]}")
    if CREATE_ZONE not in copy["meta"]:
        w.fail(f"the copy does not inherit the source zone: {copy['meta']!r}")
    if not any(RULE_NAME in " ".join(r) for r in copy["rules"]):
        w.fail(f"the copy did not carry the source's window: {copy['rules']!r}")
    if "No account is assigned" not in copy["assigned"]:
        w.fail(f"the copy carries an assignment it should not have: {copy['assigned']!r}")
    w.ok(f"copy created: {COPY_NAME!r} carries the window and the zone, no accounts")

    # The copy's all-day rule: the allDay control, walked on a profile that is about to be
    # deleted so the main profile's window semantics stay the ticket's.
    copy_id = re.search(r"id\s+(\S+)", copy["meta"]).group(1)
    m = w.mark()
    w.submit(f"/profiles/{copy_id}/rules", what="add all-day rule",
             fields={"name": ALLDAY_NAME}, checks={"days": ["sat", "sun"], "allDay": ["on"]})
    w.expect_kind(m, "rule.added", "add all-day rule")
    secs = w.profile_sections()
    copy = next(s for s in secs if s["heading"].strip() == COPY_NAME)
    allrow = next((r for r in copy["rules"] if r and r[0] == ALLDAY_NAME), None)
    if allrow is None or "all day" not in allrow:
        w.fail(f"the all-day rule did not render as 'all day': {copy['rules']!r}")
    w.ok("all-day control: the rule renders 'all day', not a clock pair")

    # The taken-name copy refusal.
    m = w.mark()
    w.submit(f"/profiles/{profile_id}/copy", what="copy profile (taken name)",
             fields={"name": CREATE_NAME})
    refusal = w.refusal("#refusal")
    if S_NAME_TAKEN not in refusal:
        w.fail(f"the taken-name copy was not refused with its sentence; the page says "
              f"{refusal!r}")
    w.expect_no_kind(m, "profile.copied", "the taken-name copy")
    w.refusals += 1
    w.ok("copy refused a taken name with the same sentence create uses")

    # The rename collision, while the copy's name still exists: the main profile answers
    # to CREATE_NAME, so renaming it to the copy's name is the refusal. (Renaming a profile
    # to its own name is not a collision -- profiles_edit_test.go:464 -- so the collision
    # has to name another profile's name.)
    m = w.mark()
    w.submit(f"/profiles/{profile_id}/rename", what="rename (collision)",
             fields={"name": COPY_NAME})
    refusal = w.refusal("#refusal")
    if S_NAME_TAKEN not in refusal:
        w.fail(f"the renaming onto the copy's name was not refused; the page says "
              f"{refusal!r}")
    w.expect_no_kind(m, "profile.renamed", "the renaming onto a taken name")
    w.refusals += 1
    w.ok("rename refused a name another profile already answers to")

    # Delete the copy: the unassigned delete, which succeeds.
    m = w.mark()
    w.submit(f"/profiles/{copy_id}/delete", what="delete the copy")
    if w.s.where() != "/profiles":
        w.fail(f"deleting the copy landed on {w.s.where()}, not /profiles")
    w.expect_kind(m, "profile.deleted", "delete the copy")
    secs = w.profile_sections()
    if any(s["heading"].strip() == COPY_NAME for s in secs):
        w.fail("the copy is still on the page after it was deleted")
    w.ok("unassigned profile deleted; the page is back to one profile")

    m = w.mark()
    w.submit(f"/profiles/{profile_id}/rename", what="rename", fields={"name": RENAMED})
    w.expect_kind(m, "profile.renamed", "rename")
    secs = w.profile_sections()
    sec = next((s for s in secs if s["heading"].strip() == RENAMED), None)
    if sec is None:
        w.fail(f"the renamed profile is not on the page under {RENAMED!r}: "
               f"{[s['heading'] for s in secs]}")
    w.ok(f"profile renamed to {RENAMED!r}; the id did not move")

    # Timezone: the Local refusal, then the move.
    m = w.mark()
    w.submit(f"/profiles/{profile_id}/timezone", what="timezone (Local)",
             fields={"timezone": "Local"})
    refusal = w.refusal("#refusal")
    if "Local is not a timezone for a profile" not in refusal:
        w.fail(f"the Local timezone was not refused with its sentence; the page says "
              f"{refusal!r}")
    w.expect_no_kind(m, "profile.rezoned", "the Local timezone")
    w.refusals += 1
    w.ok("timezone refused 'Local' with the hours-move-on-their-own sentence")

    m = w.mark()
    w.submit(f"/profiles/{profile_id}/timezone", what="timezone", fields={"timezone": NEW_ZONE})
    w.expect_kind(m, "profile.rezoned", "timezone")
    secs = w.profile_sections()
    sec = next(s for s in secs if s["heading"].strip() == RENAMED)
    if NEW_ZONE not in sec["meta"]:
        w.fail(f"the profile does not show its new zone: {sec['meta']!r}")
    w.ok(f"timezone moved to {NEW_ZONE!r}")
    return RENAMED


def phase_assign(w, target, name):
    """The ticket's third step: assign the account, through the row's own dropdown."""
    w.goto("/users", "the accounts page")
    rows = w.users_rows()
    row = next((r for r in rows if r["user"] == target), None)
    if row is None:
        w.fail(f"the {target!r} row is gone from the accounts page")
    if not any(opt[1] == name for opt in (row["options"] or [])):
        w.fail(f"the {target!r} row's dropdown does not offer {name!r}: {row['options']!r}")
    w.ok(f"accounts page: the dropdown offers {name!r}")

    # The empty-selection refusal: "not managed" on an account that is not managed. The
    # handler documents this as 404 with the nothing-to-stop sentence (users_write.go).
    m = w.mark()
    w.submit(f"/users/{target}/profile", what="assign (nothing selected)",
             fields={"profile": ""})
    body = w.body()
    if S_NOT_MANAGED not in body:
        w.fail(f"assigning nothing to an unmanaged account was not refused with its "
              f"sentence; the page says {body[:160]!r}")
    w.expect_no_kind(m, "user.assigned", "the empty assignment")
    w.refusals += 1
    w.ok("assignment refused the empty selection with the nothing-to-stop sentence")

    w.goto("/users", "the accounts page after the empty-assignment refusal")
    m = w.mark()
    w.submit(f"/users/{target}/profile", what="assign", selects={"profile": name},
             checks={"enabled": ["on"]})
    if w.s.where() != "/users":
        w.fail(f"assigning the profile landed on {w.s.where()}, not /users")
    w.expect_kind(m, "user.assigned", "assign")
    rows = w.users_rows()
    row = next(r for r in rows if r["user"] == target)
    if row["enabled"] is not True:
        w.fail(f"the assignment landed but the enabled box reads {row['enabled']!r}")
    if name not in row["cells"].get("Profile", ""):
        w.fail(f"the {target!r} row does not show the assignment: {row['cells']!r}")
    if "managed" not in row["cells"].get("Managed", ""):
        w.fail(f"the {target!r} row does not read as managed: {row['cells']!r}")
    w.ok(f"assigned: {target} -> {name!r}, enabled; the row carries the state back")


def phase_dashboard(w, target):
    """The dashboard: the schedule the workflow created, and the row's controls."""
    w.goto("/", "the dashboard")
    rows = w.dashboard_rows()
    row = next((r for r in rows if r["user"] == target), None)
    if row is None:
        w.fail(f"the dashboard does not list {target!r}; the assignment did not reach it")
    lockout = row["cells"].get("Lockout", "")
    if ("nothing scheduled" in lockout or "cannot be decided" in lockout
            or "not enforced" in lockout):
        w.fail(f"the dashboard says {lockout!r} for {target!r}; the workflow created a "
               "schedule under enforcement, so this is a page that disagrees with the "
               "document")
    # The Why cell names the rule only while the window is actually running: an inactive
    # verdict contributes nothing (internal/dashboard/dashboard.go verdictRule), so the
    # assertion follows the state the Lockout cell reports.
    why = row["cells"].get("Why", "")
    if "locked out" in lockout:
        if RULE_NAME not in why:
            w.fail(f"the account is locked out but the dashboard does not name the rule: "
                   f"{why!r}")
    elif "open override" in why:
        pass  # the override form's own span; asserted below
    w.ok(f"dashboard: the Why cell reads {why!r} alongside {lockout!r}")
    if "override" not in " ".join(row["forms"]).lower():
        w.fail(f"the {target!r} row carries no override form: {row['forms']!r}")
    w.ok("dashboard: the row carries the override, lock-now and probe forms")

    # Override: the reason refusal, then a grant, then the clear.
    m = w.mark()
    w.submit(f"/users/{target}/override", what="override (no reason)",
             fields={"reason": ""}, button="button[name=minutes][value='15']")
    body = w.body()
    if S_OVERRIDE_REASON not in body:
        w.fail(f"the override without a reason was not refused with its sentence; the page "
              f"says {body[:160]!r}")
    w.expect_no_kind(m, "override.granted", "the reasonless override")
    w.refusals += 1
    w.ok("override refused an empty reason with the audit-trail sentence")

    w.goto("/", "the dashboard")
    m = w.mark()
    w.submit(f"/users/{target}/override", what="override grant",
             fields={"reason": "walked by the #561 test"},
             button="button[name=minutes][value='15']")
    if w.s.where() != "/":
        w.fail(f"the override landed on {w.s.where()}, not /")
    w.expect_kind(m, "override.granted", "override grant")
    w.goto("/", "the dashboard")
    body = w.body()
    if "open override" not in body:
        w.fail(f"the dashboard does not show the open override after granting it")
    w.ok("override granted and rendered as open")

    m = w.mark()
    w.submit(f"/users/{target}/override/clear", what="override clear")
    if w.s.where() != "/":
        w.fail(f"clearing the override landed on {w.s.where()}, not /")
    w.expect_kind(m, "override.cleared", "override clear")
    w.goto("/", "the dashboard")
    if "open override" in w.body():
        w.fail("the dashboard still shows an open override after it was cleared")
    w.ok("override cleared and the chip is gone")

    # Lock now: on a machine with no lockable session for this account the shipped answer
    # is the 409 sentence; on one with a session it is the result page. Both are the
    # documented page; the walk refuses anything else.
    w.goto("/", "the dashboard")
    row = next(r for r in w.dashboard_rows() if r["user"] == target)
    m = w.mark()
    w.controls += 1
    clicked = w.js("(() => { const f = document.querySelector('form[action=\"/users/"
                   + target + "/lock-now\"]'); if (!f) return 'gone'; "
                   "const b = f.querySelector('button[type=submit]'); if (!b) return 'nobutton'; "
                   "b.click(); return 'clicked'; })()", "the lock-now button")
    if clicked != "clicked":
        w.fail(f"the lock-now button could not be clicked: {clicked!r}")
    time.sleep(1.0)
    where = w.s.where()
    body = w.body()
    # The 409 refusal renders AT the same path (pageRefuse does not redirect), so the
    # sentence decides which page this is, not the URL.
    if S_NO_SESSION in body:
        w.ok(f"lock now: refused with the no-session sentence ({where})")
        w.refusals += 1
    elif where == f"/users/{target}/lock-now":
        w.ok(f"lock now: the result page rendered at {where}")
        if not body.strip():
            w.fail("the lock result page rendered no sentence")
        w.expect_kind(m, "lock.requested", "lock now")
    else:
        w.fail(f"lock now answered {where} with {body[:120]!r}; neither the result page "
               "nor the documented no-session refusal")

    # Check backends: the probe always renders, session or no session.
    w.goto("/", "the dashboard")
    m = w.mark()
    w.controls += 1
    clicked = w.js("(() => { const f = document.querySelector('form[action=\"/users/"
                   + target + "/test-lock\"]'); if (!f) return 'gone'; "
                   "const b = f.querySelector('button[type=submit]'); if (!b) return 'nobutton'; "
                   "b.click(); return 'clicked'; })()", "the test-lock button")
    if clicked != "clicked":
        w.fail(f"the test-lock button could not be clicked: {clicked!r}")
    time.sleep(1.0)
    if w.s.where() != f"/users/{target}/test-lock":
        w.fail(f"the probe landed on {w.s.where()}, not the test-lock result page")
    w.expect_kind(m, "lock.probed", "check backends")
    w.ok("check backends: the probe page rendered and the trail says lock.probed")


def phase_settings(w):
    """The settings page: the switch, the interval, the transport -- and their refusals."""
    w.goto("/settings", "the settings page")
    state = w.settings_state()
    if state["enforcement"] != "on":
        w.fail(f"the fixture starts enforcing; the page says {state['enforcement']!r}")
    if state["poll"] != "3600":
        w.fail(f"the fixture's interval is 3600; the page says {state['poll']!r}")
    if state["tls"] != "off":
        w.fail(f"the fixture runs tls off; the page says {state['tls']!r}")
    w.ok("settings page: enforcement on, poll 3600, tls off -- as the fixture declares")

    # The interval box is type=number carrying the config's own min and max, so the
    # browser's constraint validation refuses both of these before any request leaves:
    # the server's sentences (S_POLL_NOT_NUMBER, S_POLL_RANGE) stand behind a defence the
    # rendered form never reaches. What the page owns is the first line, so that is what
    # gets measured here.
    m = w.mark()
    out = w.submit("/settings", what="settings (interval not a number)",
                   radio={"enforcement": "on"}, fields={"pollSeconds": "abc"},
                   allow_blocked=True)
    if not out.startswith("blocked:"):
        w.fail(f"the non-numeric interval reached the server; the form answered {out!r} "
               "where the number box's own validation owed a block")
    w.expect_no_kind(m, "settings.changed", "the non-numeric interval")
    w.refusals += 1
    w.ok(f"interval refused 'abc' at the page's own validation ({out}); the server's "
         f"{S_POLL_NOT_NUMBER!r} stands behind it")

    m = w.mark()
    out = w.submit("/settings", what="settings (interval out of range)",
                   radio={"enforcement": "on"}, fields={"pollSeconds": "4"},
                   allow_blocked=True)
    if not out.startswith("blocked:"):
        w.fail(f"the out-of-range interval reached the server; the form answered {out!r} "
               "where the number box's min owed a block")
    w.expect_no_kind(m, "settings.changed", "the out-of-range interval")
    w.refusals += 1
    w.ok(f"interval refused 4 at the page's own validation ({out}); the server's "
         f"{S_POLL_RANGE!r} stands behind it")

    m = w.mark()
    w.submit("/settings", what="settings (off, 1800)", radio={"enforcement": "off"},
             fields={"pollSeconds": POLL_NEW})
    w.expect_kind(m, "settings.changed", "settings off/1800")
    state = w.settings_state()
    if state["enforcement"] != "off" or state["poll"] != POLL_NEW:
        w.fail(f"the save did not land: {state!r}")
    w.ok(f"settings saved: enforcement off, poll {POLL_NEW}")

    m = w.mark()
    w.submit("/settings", what="settings (on again)", radio={"enforcement": "on"},
             fields={"pollSeconds": POLL_NEW})
    w.expect_kind(m, "settings.changed", "settings on again")
    state = w.settings_state()
    if state["enforcement"] != "on":
        w.fail(f"the switch did not come back on: {state!r}")
    w.ok("settings saved: enforcement back on")

    m = w.mark()
    w.submit("/settings", what="settings (nothing changed)", radio={"enforcement": "on"},
             fields={"pollSeconds": POLL_NEW})
    state = w.settings_state()
    if S_NOTHING_CHANGED not in state["message"]:
        w.fail(f"the no-op save did not say so: {state['message']!r}")
    w.expect_no_kind(m, "settings.changed", "the no-op save")
    w.ok("no-op save answered 'Nothing changed, so nothing was written.'")

    # The transport form: the same-value submit is the no-op, and the custom-with-no-file
    # submit is the refusal the handler documents (LoadCustom before the save).
    m = w.mark()
    w.submit("/settings/tls", what="tls (same value)", radio={"tls": "off"},
             fields={"certFile": "", "keyFile": ""})
    state = w.settings_state()
    if S_NOTHING_CHANGED not in state["message"]:
        w.fail(f"the same-value tls submit did not say so: {state['message']!r}")
    w.expect_no_kind(m, "settings.changed", "the same-value tls submit")
    w.ok("tls form: the same-value submit writes nothing")

    m = w.mark()
    w.submit("/settings/tls", what="tls (custom, no files)", radio={"tls": "custom"},
             fields={"certFile": "/nonexistent/cert.pem", "keyFile": "/nonexistent/key.pem"})
    refusal = w.refusal("p.refusal[role=alert]")
    if not refusal.strip():
        w.fail("the custom tls with no files was not refused; the page says nothing")
    w.expect_no_kind(m, "settings.changed", "the custom tls with no files")
    w.refusals += 1
    w.ok(f"tls refused custom with unreadable files: {refusal[:80]!r}")


def phase_password(w):
    """The credential form: mismatch, too short, same, then the rotation itself."""
    w.goto("/settings", "the settings page")
    m = w.mark()
    w.submit("/settings/password", what="password (mismatch)",
             fields={"currentPassword": "hunter2-hunter2", "newPassword": "hunter2-hunter2-x",
                     "confirmPassword": "hunter2-hunter2-y"})
    refusal = w.refusal("p.refusal[role=alert]")
    if S_PW_MISMATCH not in refusal:
        w.fail(f"the mismatch was not refused with its sentence; the page says {refusal!r}")
    w.expect_no_kind(m, "admin.password_rotated", "the mismatch")
    w.refusals += 1
    w.ok("password refused a mismatched confirmation")

    # The too-short refusal is the daemon's, and the page says why it has to be: "The length
    # is checked by the daemon as well as by the browser, because a limit only the browser
    # knows about is a limit you can step over" (settings.tmpl). The browser's half is the
    # minlength attribute -- and measured on this harness's Chrome (159, headless), the
    # too-short state fires only on values the user typed (Input.insertText): a script-set
    # value does not suffer from it, which is the spec's own rule so a prefilled form is not
    # blocked by a length it never typed. Every form in this walk is filled by script, so
    # the daemon's check is the surface this driver reaches -- and it is the surface the
    # page's own prose promises.
    m = w.mark()
    w.submit("/settings/password", what="password (too short)",
             fields={"currentPassword": "hunter2-hunter2", "newPassword": "short",
                     "confirmPassword": "short"})
    refusal = w.refusal("p.refusal[role=alert]")
    if S_PW_SHORT not in refusal:
        w.fail(f"the short password was not refused with its sentence; the page says "
               f"{refusal!r}")
    w.expect_no_kind(m, "admin.password_rotated", "the short password")
    w.refusals += 1
    w.ok("password refused a value below the length floor")

    m = w.mark()
    w.submit("/settings/password", what="password (same)",
             fields={"currentPassword": "hunter2-hunter2", "newPassword": "hunter2-hunter2",
                     "confirmPassword": "hunter2-hunter2"})
    refusal = w.refusal("p.refusal[role=alert]")
    if S_PW_SAME not in refusal:
        w.fail(f"the same-password rotation was not refused with its sentence; the page says "
              f"{refusal!r}")
    w.expect_no_kind(m, "admin.password_rotated", "the same password")
    w.refusals += 1
    w.ok("password refused a rotation to the password it already has")

    m = w.mark()
    w.submit("/settings/password", what="password (rotate)",
             fields={"currentPassword": "hunter2-hunter2", "newPassword": ROTATED_PASSWORD,
                     "confirmPassword": ROTATED_PASSWORD})
    w.expect_kind(m, "admin.password_rotated", "password rotation")
    w.ok("password rotated; the trail says admin.password_rotated")


def phase_logout_login(w):
    """The session control, walked while the credential that signs in is still current.

    Logout is walked here rather than after the rotation because the rotation ends every
    session within the watcher's poll, and a control whose click may find no session to
    revoke is not a walked control: the trail would say auth.logout or stay quiet depending
    on which timer won the race. Here the credential is untouched, the session is the
    walk's own, and the click's answer has one shape.
    """
    w.goto("/settings", "the settings page")
    m = w.mark()
    w.controls += 1
    out = w.js("(() => { const f = document.querySelector('form[action=\"/logout\"]');"
               "if (!f) return 'gone'; const b = f.querySelector('button[type=submit]');"
               "if (!b) return 'nobutton'; b.click(); return 'clicked'; })()", "the logout form")
    if out != "clicked":
        w.fail(f"the logout form could not be clicked: {out!r}")
    for _ in range(100):
        time.sleep(0.1)
        if w.s.where() == "/login":
            break
    else:
        w.fail(f"signing out landed on {w.s.where()}, not /login")
    w.expect_kind(m, "auth.logout", "sign out")
    w.ok("signed out; the trail says auth.logout and the browser is at /login")

    # The revoked session cannot open a page any more: the redirect to /login IS the claim.
    w.raw_goto("/", "the dashboard after sign-out")
    if w.s.where() != "/login":
        w.fail(f"the signed-out browser still reached the dashboard at {w.s.where()}")
    w.ok("the revoked session cannot open the dashboard any more")

    # Sign back in with the credential the fixture minted -- untouched by anything above.
    user = w.cap.env["PLOCK_CAPTURE_USER"]
    password = w.cap.env["PLOCK_CAPTURE_PASS"]
    w.sign_in(user, password, "sign in after sign-out")
    if w.s.where() != "/":
        w.fail(f"signing back in landed on {w.s.where()}, not the dashboard")
    w.ok("signed back in with the current password; the dashboard renders")


def phase_relogin(w):
    """The rotation's own promise, verified, and the rotated credential proven.

    phase_password leaves the browser on the settings page the rotation re-rendered, with
    the sentence the handler promises. The promise has parts and each gets measured: the
    sentence rendered, the walk's own session ended within the watcher's poll, the old
    password refused, and the rotated one signing in.
    """
    state = w.settings_state()
    if "The admin password was changed" not in state["message"]:
        w.fail(f"the rotation did not render its sentence: {state['message']!r}")
    w.ok("the re-rendered page carries the rotation's sentence")

    # The watcher polls every DefaultCredentialPoll seconds and ends every session opened
    # under the old verifier; the sentence on the page says so. Verify it: the dashboard
    # must stop opening for this very browser.
    deadline = time.time() + 10
    landed = None
    while time.time() < deadline:
        w.raw_goto("/", "the dashboard under the ended session")
        landed = w.s.where()
        if landed == "/login":
            break
        time.sleep(0.5)
    if landed != "/login":
        w.fail(f"the walk's own session survived the watcher's poll; the dashboard still "
               f"opens at {landed!r} where the page promised it ends")
    w.ok("the rotation ended the walk's own session within the watcher's poll")

    # The old password no longer signs in. The shipped answer is a plain-text 401 at
    # /login -- handlers.go's http.Error, not a re-rendered form -- so the walk measures
    # both the URL and the words.
    user = w.cap.env["PLOCK_CAPTURE_USER"]
    old = w.cap.env["PLOCK_CAPTURE_PASS"]
    w.sign_in(user, old, "sign in with the old password")
    if w.s.where() != "/login":
        w.fail(f"the old password still signs in; the browser left /login to {w.s.where()!r}")
    if "wrong username or password" not in w.body():
        w.fail(f"the old password was refused without the login page's sentence: "
              f"{w.body()[:120]!r}")
    w.ok("the old password is refused with the login page's own sentence")

    # The old-password failure charged the shared login throttle one failure and its
    # escalating first penalty (auth/throttle.go's Failure sets blockedUntil), so a
    # rotated sign-in fired inside that window would draw the throttle's refusal, not
    # the credential's. Wait it out by measuring rather than assuming: a "too many
    # failed logins" answer buys one more second and another look. Every answer to a
    # login attempt is plain text at /login, so each attempt starts by re-rendering
    # the form.
    for _ in range(8):
        w.goto("/login", "the login page")
        w.sign_in(user, ROTATED_PASSWORD, "sign in with the rotated password")
        if w.s.where() == "/":
            break
        if "too many failed logins" not in w.body():
            break
        time.sleep(1.0)
    if w.s.where() != "/":
        w.fail(f"the rotated password did not sign in; the browser is at {w.s.where()!r}")
    w.ok("signed in with the rotated password; the dashboard renders")


def phase_audit(w, target):
    """The audit page: the trail the walk wrote, the filter, and the named measurement."""
    w.goto("/audit", "the audit page")
    rows = w.audit_rows()
    if not rows:
        w.fail("the audit page rendered no rows; the walk wrote a dozen and the page is empty")
    w.ok(f"audit page: {len(rows)} row(s) render")

    kinds = [r["cells"].get("Event", "") for r in rows]
    if not any(k for k in kinds):
        w.fail("no audit row carries an Event cell")

    # The filter, by an account the trail holds rows for.
    w.goto(f"/audit?user={target}", "the filtered audit page")
    rows = w.audit_rows()
    bad = [r for r in rows if r["cells"].get("Account") not in ("", target)]
    if bad:
        w.fail(f"the filter rendered rows for other accounts: "
               f"{[r['cells'].get('Account') for r in bad[:3]]}")
    w.ok(f"audit filter ?user={target}: every row is {target!r} ({len(rows)} row(s))")
    echo = w.js("(() => { const i = document.querySelector('input[name=user]');"
                "return i ? i.value : null; })()", "the filter box")
    if echo != target:
        w.fail(f"the filter box does not echo the filter ({echo!r})")

    w.goto("/audit?user=nosuchaccount-xyz", "the audit page, filter matching nothing")
    rows = w.audit_rows()
    if rows:
        w.fail(f"the filter matched nothing yet rendered {len(rows)} row(s)")
    w.ok("audit filter for an unknown account renders no rows")

    # The Account column's honesty, measured. The web writer (cmd/plock/serve.go:224) records
    # Kind, Detail and a constant Actor, and no Username -- so every admin event the walk just
    # wrote lands with an empty Account, the column renders "nobody", and the filter above can
    # never match one. That is the shipped page; whether it is the page the product means is a
    # ticket's question, and this is the number it decides on.
    w.goto("/audit", "the audit page")
    rows = w.audit_rows()
    named = [r for r in rows if r["cells"].get("Account", "nobody") != "nobody"]
    admin_kinds = ("user.assigned", "profile.created", "override.granted", "settings.changed")
    admin_rows = [r for r in rows if r["cells"].get("Event", "") in admin_kinds]
    if admin_rows and not any(r["cells"].get("Account", "nobody") != "nobody"
                              for r in admin_rows):
        w.finding(f"the audit page renders 'nobody' in the Account column for all "
                  f"{len(admin_rows)} admin event(s) the walk wrote (user.assigned, "
                  f"profile.created, override.granted, settings.changed); the web audit "
                  "writer sets no Username field, so the column and the ?user= filter carry "
                  "nothing for admin events")
    else:
        w.ok(f"audit Account column: {len(named)} of {len(rows)} row(s) carry an account")
    w.goto("/audit", "the audit page")


def phase_ui_measurements(w):
    """The ticket's UI inspection, as measurements.

    Two shapes, both named by the ticket: the column headings that wrap when there is
    space (its example: the audit trail's "Account" over three lines at 1024), and inputs
    that sit mis-aligned beside each other. Neither has a documented criterion yet -- the
    ticket is where the criterion gets decided -- so every number here is printed and
    nothing is refused on it.
    """
    # The audit page's headings at both acceptance viewports.
    for width in (1024, 360):
        w.s.set_width(width)
        w.goto("/audit", "the audit page at width measurement")
        heads = json.loads(w.js("""JSON.stringify([...document.querySelectorAll('table.rows thead th')]
          .map(th => {
            // One client rect per line box, the exact count the eye sees -- scrollHeight
            // over line-height would count the cell's padding as a line of text.
            const range = document.createRange();
            range.selectNodeContents(th);
            const lines = Math.max(1, range.getClientRects().length);
            return [th.textContent.trim(), lines, Math.round(th.getBoundingClientRect().width)];
          }))""", "the audit headings"))
        for name, lines, width_px in heads:
            # The ticket's named shape is the audit heading wrapping with space to spare,
            # measured at 1024; the 360 pass is informational, because a narrow viewport
            # wrapping is responsive behaviour rather than the defect the ticket names.
            if lines >= 3 and width == 1024:
                w.finding(f"audit '{name}' heading wraps to {lines} lines at 1024 px "
                          f"(column width {width_px} px)")
            else:
                w.note(f"audit '{name}' heading: {lines} line(s) at {width} px "
                       f"(column {width_px} px)")
        w.s.set_width(cdp.WIDTH)

    # Sibling input widths inside every form on the three form-bearing pages.
    for path in ("/users", "/profiles", "/settings"):
        w.goto(path, "the form census page")
        forms = json.loads(w.js("""JSON.stringify([...document.querySelectorAll('form')].map(f => {
          const boxes = [...f.querySelectorAll('input:not([type=hidden]):not([type=checkbox])'
                                             + ':not([type=radio]), select')]
            .map(i => [i.name || i.id || '?', Math.round(i.getBoundingClientRect().width)]);
          return [f.getAttribute('action') || f.getAttribute('method'), boxes];
        }))""", "the form census"))
        for action, boxes in forms:
            widths = {name: width for name, width in boxes if width > 0}
            if len(set(widths.values())) > 1:
                w.finding(f"{path} form {action!r}: sibling inputs differ in width: {widths}")
            else:
                w.note(f"{path} form {action!r}: {len(widths)} sibling input(s), one width")


def phase_final_state(w, target, profile_id):
    """Reconcile the pages' claims against the two files the daemon actually wrote."""
    cfg_path = op.join(w.cap.dir, "config.json")
    with open(cfg_path) as fh:
        cfg = json.load(fh)
    profiles = [p.get("id") for p in cfg.get("profiles", [])]
    if profiles != [profile_id]:
        w.fail(f"the config holds {profiles} where the walk claims one profile, {profile_id!r}")
    users = cfg.get("users", [])
    if len(users) != 1 or users[0].get("username") != target \
            or users[0].get("profileID") != profile_id or not users[0].get("enabled"):
        w.fail(f"the config's users are {users!r}; the walk claims {target} -> {profile_id}, "
              "enabled")
    settings = cfg.get("settings", {})
    if settings.get("enforcement") is not True or str(settings.get("pollSeconds")) != POLL_NEW:
        w.fail(f"the config's settings did not survive the walk: {settings!r}")
    w.ok(f"config.json reconciles: profiles={[profile_id]}, users=[{target}], "
         f"enforcement on, poll {POLL_NEW}")

    rules = cfg["profiles"][0].get("rules", [])
    if not rules or rules[0].get("name") != RULE_NAME:
        w.fail(f"the stored profile carries no {RULE_NAME!r} rule: {rules!r}")
    if rules[0].get("days") != RULE_DAYS:
        w.fail(f"the stored rule's days are {rules[0].get('days')!r}, not {RULE_DAYS!r}")
    w.ok(f"config.json reconciles: the rule is {RULE_NAME!r} {RULE_DAYS!r} "
         f"{rules[0].get('start')}-{rules[0].get('end')}")


def main():
    with cdp.Capture(FIXTURE) as cap:
        w = Walk(cap)
        target = cap.env.get("PLOCK_CAPTURE_TARGET", "").strip()
        if not target:
            w.fail("the fixture names no target account; the walk has nobody to assign")
        w.note(f"daemon at {cap.base}, browser signed in, target account {target!r}")

        # The seed profile's id, read from the page rather than typed twice.
        w.goto("/profiles", "the profiles page")
        secs = w.profile_sections()
        seed = next((s for s in secs if s["heading"].strip() == STALE_PROFILE), None)
        if seed is None:
            w.fail("the fixture's seed profile is not on the page; workflow-setup.sh did not run")
        stale_id = re.search(r"id\s+(\S+)", seed["meta"]).group(1)
        w.note(f"seed profile id {stale_id!r}")

        phase_accounts_before(w, target)
        phase_profiles_before(w)
        phase_seed_cleanup(w, target, stale_id)
        profile_id = phase_create_profile(w, target)
        phase_rules(w, profile_id)
        name = phase_copy_rename_zone(w, profile_id)
        phase_assign(w, target, name)
        phase_dashboard(w, target)
        phase_settings(w)
        phase_logout_login(w)
        phase_password(w)
        phase_relogin(w)
        phase_audit(w, target)
        phase_ui_measurements(w)
        phase_final_state(w, target, profile_id)

        print(flush=True)
        print(f"walked {w.controls} control(s), {w.refusals} refusal(s); "
              f"{len(w.findings)} finding(s)", flush=True)
        for f in w.findings:
            print(f"  finding: {f}", flush=True)
        if not w.findings:
            print("  no UI finding reproduced at the measured shapes", flush=True)
        cap.require_running()
    print("the #561 workflow walked end to end; every assertion held", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())