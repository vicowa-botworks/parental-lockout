#!/usr/bin/env bash
# Fixture for the #561 workflow walk: create a profile, give it a window, assign it to an
# account -- all through the shipped forms -- with every other control walked beside them.
#
# Two deliberate differences from the POST fixtures (post-fixture.sh), both load-bearing:
#
#   enforcement: true          — the workflow asserts the dashboard schedules the account
#                               ("not now; next at ..." or "locked out"), which is only true
#                               of a daemon that is enforcing. The rule the walk adds is a
#                               weekday evening curfew, and the lock backend below is the
#                               /bin/true command backend, so even a live window cannot
#                               touch this machine's screens: the command exits 0 and the
#                               daemon has no lockable session to aim it at anyway.
#   the stale seed             — one configured entry for an account no machine has ("ghost")
#                               plus the profile it names ("stale-seed"). The stale row is the
#                               only surface that renders "Stop managing" (users.tmpl), and
#                               deleting a profile that something is assigned to is the only
#                               way to walk the in-use refusal; both need a seed. config.Validate
#                               refuses a users[] entry whose profileID names no existing
#                               profile (validate.go:281), so the seed profile has to travel
#                               with the seed entry. The driver stops managing ghost and
#                               deletes stale-seed before the ticket's workflow runs, so the
#                               flow starts against a profiles page that is genuinely empty.
#
# The rule is all-day-free on purpose: a curfew window is what the dashboard's "scheduled"
# sentence is about, and an all-day rule would make the walk's "is it locked out now" answer
# a function of the clock rather than of the workflow.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=testing/capture/fixture.sh
. "$HERE/fixture.sh"

capture_begin workflow 8504 9336

# Declared the same way the POST fixtures declare it, for the same reason: a frame or a
# transcript taken with the page's scripts running is a different measurement, and this
# folder's criterion is the page as shipped.
CAPTURE_SCRIPTS="${PLOCK_CAPTURE_SCRIPTS:-off}"

cat > "$CONFIG" <<JSON
{
  "version": 1,
  "admin": {},
  "settings": {
    "listen": "127.0.0.1:$RUN_PORT",
    "tls": "off",
    "pollSeconds": 3600,
    "enforcement": true,
    "lockBackends": ["command"],
    "lockCommandPath": "/bin/true"
  },
  "profiles": [
    {
      "id": "stale-seed",
      "name": "Stale seed",
      "timezone": "UTC",
      "rules": []
    }
  ],
  "users": [
    {"username": "ghost", "profileID": "stale-seed", "enabled": true}
  ]
}
JSON
chmod 600 "$CONFIG"

capture_admin

# The trail starts empty on purpose, for the reason the POST fixtures give: every row after
# this point was written by this run, so the driver can attribute each line to the click
# that wrote it and refuse a page that looked right while the trail says nothing happened.
: > "$AUDIT"

capture_env
capture_done