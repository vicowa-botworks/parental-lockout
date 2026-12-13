# NEXT — #559 / issue-559 unit (D-0119)

State at push: branch `issue-559`, this round ships the login page's own
stylesheet (D-0119) over checkpoint `f90f1072`. Gate verdicts and the
post-push review state ride the pull-request body, never this file.

## What this unit shipped

- `internal/web/static/login.css` — the login page's own look (#559): a
  centred white box with a slight drop shadow, each input line fitting the
  box with a 1em margin all around, and a pastel-blue (#a7c7e7) submit
  button with white text. Embedded beside app.css and linked by its content
  hash through the shell's own `{{with .CSS}}` shape; the page links no
  shell stylesheet.
- `internal/web/handlers.go` — the login template links login.css and wraps
  the page in the box; the brand line reads "Parental Lockout" as the ticket
  names it. The form, its action and the two input names are unchanged.
- `internal/web/login_page_test.go` — two guards: the stylesheet is linked
  by its hashed URL (not absent, not unhashed), and the form the capture
  driver fills (`input[name=username]`, `input[name=password]`, their form
  posting to /login) survives the restructure.
- `DECISIONS/D-0119.md` — where the styling lives and what lost: the site
  CSP blocks the two inline shapes, and the shell's app.css is the wrong
  home for the pre-auth page.

## What is still owed (all of it, none silent)

1. Review of this branch's pull request. Approvals come from others; a
   human merges.
2. The contrast finding on the button, surfaced with its measurement in the
   pull-request body: white on the ticket's #a7c7e7 is 1.75:1, below WCAG
   AA. If legibility is to win over the literal pastel, the darker blue is
   a one-line change in `internal/web/static/login.css`; the entry records
   the alternative's number. The ticket's words are the spec until someone
   says otherwise, and nobody has.
3. Carried forward from the farm unit's hand-off page (its pull request
   #540 merged at 2c0f9a3f): the two items below are the ones still owed
   there. Both issues it named (#539, #529) are now closed, so each owes a
   person's answer rather than code:
   - #539's boot-console observation: a person with PVE web credentials
     looks at a hung fresh clone's boot screen and records why early boot
     stalls. Until that is answered, whether `create` verifies is luck, and
     the harness can only tell you which.
   - #529's last acceptance criterion is a manual run: on the Wayland seat
     that printed `INCONCLUSIVE: it locked and confirmed…`, the same run
     must now print the failure, with the `NOT CONFIRMED after 48s` line
     still present below it.

## Hard rules for whoever picks this up

- The full gate is `make verify`; work on a branch off `main`, review on
  the pull request, a human merges.
- The login page's styling cannot go inline: the site CSP is `default-src
  'self'` with no style-src, and the CSP guard forbids 'unsafe-inline'. An
  external stylesheet is the only shape (D-0119).
- New decision entries are filed one per file as `DECISIONS/D-NNNN.md`;
  `DECISIONS.md` is read, never appended.