#!/usr/bin/env python3
"""Pin a committed 360 px screenshot to the page it depicts (#144).

`docs/screenshots/360/*.png` are acceptance evidence for "every page is usable at 360 px with
JavaScript off". Until now nothing in the repository tied a committed PNG to the page it shows, so
a screenshot could sit in `docs/` describing a page that had since grown two forms and `make
verify` stayed green. That is not a hypothetical: `profiles.png` on `main` predates #141, which
changed `profiles.tmpl` and committed no new photograph.

The driver cannot catch this and never could. `pages.py` refuses to write anything when any page
overflows, so the failure mode is not a bad write -- it is NO write, in a run whose PR still
merges. #108's lesson was "a screenshot with no driver behind it is an assertion nobody can
re-run"; this is the same failure one step later, a driver that ran, on a different page, leaving
the old picture where the new one belongs.

So the manifest records what a photograph was taken OF, and `check` refuses when that has moved:

    {
      "schema": "capture-manifest/2",
      "viewport": 360,
      "head": "<HEAD at capture>",
      "captured_at": "<UTC>",
      "pages": [{"page": "/profiles", "png": "profiles.png", "png_sha256": "...",
                 "sources": [...], "sources_rev": "<commit>",
                 "capture": {"fixture": "pages", "stamp": "2026-03-18T21:34:05",
                             "zone": "-04:00", "tz": "America/New_York", "rows": 8,
                             "census": "testing/capture/bin", "scripts": "off",
                             "state": [["casey", "no profile"]]}}]
    }

`sources_rev` is `git log -1 --format=%H` over the files that page is rendered from, and the check
recomputes it. A commit that touches a template or the stylesheet therefore retires the
photographs of every page that reads them -- which is the truth, and the reason the shared layout
and `app.css` are in every page's source set rather than in none.

The `capture` block (#211) is the second half of "evidence": the same page rendered under a
different clock, zone, row count, session census, or with page scripts on, is a different
photograph. `capture-manifest/1` -- every manifest committed so far -- answers "which page is this"
and nothing about the conditions, so a /1 manifest can be read as current by someone with no way to
know the frame was taken with page scripts running, on the capturing machine's clock, from a census
of whatever `loginctl` reported that day. That is #207's finding, one layer down from the one it
fixed. /1 therefore stays *readable* (a filed document does not become a finding because the tool
grew a field) while /2 promises a block per entry and `check` holds every entry to it.

`schema` describes the file, not the program that wrote it: the value is /2 only when **every**
entry carries a block, and /3 (#302) only when every entry carries a `taken` block as well. The nine
committed artifacts come from three drivers and only `pages.py` records, so a re-take of one page
cannot say what `lock.png` was taken under; that directory stays /1, keeps the blocks it really has,
and `check` says how many of the frames state their conditions.
An absent condition is never filled in with a default -- `scripts: "off"` recorded because the driver
disables scripts today would be #211 repeated one layer down. The two POST artifacts are the case study
in doing it twice: their value was inferred first from commit dates and then from nine reproduced
digests, and neither inference could have been checked, because the driver did not read the declaration
until D-0025 and neither page renders anything the page's own scripts could change. Their `off` is true
now because the frames were re-taken (#213) by a driver that honours it -- which is a statement about the
run, the most the field can mean; see the scripts section of testing/capture/README.md.

Two things the check refuses that a "compare the dates" design would miss:

  - **mtimes are not evidence.** A checkout's mtimes are the checkout's, not the capture's; a
    clone made today would find every PNG "newer" than every template. The comparison is against
    git history, which is the only clock here that means what it says.
  - **an uncommitted edit is the common case.** `git log` cannot see a template you changed five
    minutes ago, so the working tree is asked as well. That is what makes `make verify` refuse
    while you are still holding the edit, instead of after it has merged.

A third thing, which is #302 and which no amount of reading history can supply: `sources_rev` is the
newest commit touching the frame's PAGE, so a frame whose own pixels were committed earlier is dated
at something its bytes predate, and `check`'s `recorded == current` arm asks nothing about that -- the
value it compares is the one `record` wrote. `7e65d3b` is the specimen: nine frames named eighteen
seconds after a page commit landed, no pixel moved, no browser ran, and `check` answered *9 photographs
current*. `--shot` cannot close it either, because it says a frame was taken and nothing about when its
bytes were committed relative to the page (D-0055 said so at the time). So the run that publishes frames
now says so: `cdp.publish(fixture=...)` appends one line per frame to `runs/<fixture>/capture.jsonl`,
naming the file, the digest of the bytes as they landed, the UTC time, and the commit the run was
standing in. `record --capture-receipt` reads those lines and copies the match into a `taken` block on
the row it certifies; a claimed frame whose pixels are older than its page and no receipt covers is
refused, and `check` holds a committed `taken` to the bytes and the commit it names. A directory where
every row is attested is `capture-manifest/3`, and a frame the run did not name keeps the rev it had --
`carried_from` beside it, plus a note when that inherited rev is newer than the frame's own pixels,
because `7e65d3b` proved the inheritance is the normal case, and a re-take cannot repair it: the
byte-identical re-take measured on #302 produced no commit touching a PNG. The transcript lives in
`runs/`, uncommitted and written by the recorder's own sibling: a receipt `record` would have to be
told about is a receipt that could have been written after the fact, and the guard is a bar on the
ordinary path, not a lock.

Run it two ways:

    python3 testing/capture/manifest.py record --dir docs/screenshots/360 \\
        --fixture-env testing/capture/runs/pages/fixture.env          # after a capture
    python3 testing/capture/manifest.py record --dir docs/screenshots/360 \\
        --fixture-env testing/capture/runs/pages/fixture.env \\
        --shot profiles --capture-receipt testing/capture/runs/pages/capture.jsonl
    python3 testing/capture/manifest.py check                               # in `make verify`
    python3 testing/capture/manifest.py --self-test                         # the contract

`pages.py` passes the env of every fixture it photographed, so an ordinary capture records the
conditions without being told to. `--fixture-env` is for recording a directory the drivers did not
all record themselves -- the committed set, which takes one env per fixture involved -- and omitting
it is what keeps a manifest at /1 rather than making it claim something.
"""

import argparse
import hashlib
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MANIFEST = "manifest.json"
# Three schemas, because the difference between each pair is a fact a reader can use.
#
# `capture-manifest/1` says which page a PNG depicts and what it was rendered from. That is what
# #144 needed and it is still true of every entry written before #211 -- and it is also exactly how
# far behind the capture itself had fallen: a manifest that names no conditions can be read as "this
# PNG is current" by someone with no way to know the frame was taken with page scripts running, under
# a host clock, from a census of whatever machine ran the driver (#207). So /1 stays *readable* -- a
# committed manifest does not become a finding because the tool grew a field -- while /2 adds a
# `capture` block per entry and `check` then requires one.
#
# `capture-manifest/3` adds the field #302 is about: a `taken` block per entry, copied by `record`
# from the receipt the driver wrote when it published those bytes. It is the difference between "the
# page was at commit X when this row was written" and "a run looked at the page at commit X and wrote
# these pixels" -- the first is what `sources_rev` has always said, and it is the sentence a bare
# `record --shot <every frame>` could mint for nine frames that had not moved (#294's residual,
# `7e65d3b`, and M1 on #302). The number means what /2 means: EVERY entry promises it, which is why
# it is a third document rather than a third field -- a set re-taken through one fixture attests the
# frames that fixture published and nothing about the two POST frames nobody re-took, and holding
# that directory to the promise is #144's trap again. Same `all`-not-`any` reasoning as the schema
# choice in `record`.
SCHEMA = "capture-manifest/2"
SCHEMA_PLAIN = "capture-manifest/1"
SCHEMA_ATTESTED = "capture-manifest/3"
SCHEMAS_READABLE = (SCHEMA_ATTESTED, SCHEMA, SCHEMA_PLAIN)
# The driver's own list of what it published, written by `cdp.publish` before the bytes land. Named
# the way `fixture.env` is: by the fixture's run directory, beside it, in the gitignored `runs/`.
RECEIPT = "capture.jsonl"
ARTIFACT_WIDTH = 360

# The fixture.env keys that state a CONDITION on the frame, and the field each one takes in a manifest
# entry. Deliberately not the whole env: PLOCK_CAPTURE_USER, _PASS, _TARGET, _PORT and _CDP say how to
# reach a daemon, which is gone the moment the setup script exits, and a password has no business in a
# file that is committed.
#
# A key the fixture did not write produces no field. Absent means "this fixture declared nothing about
# it" and NEVER a default: the whole defect #211 closes is a reader filling in a condition nobody
# stated, and a `scripts: "off"` written by the recorder because the driver disables scripts today would
# be the same mistake one layer down. `cdp.scripts_disabled` is what makes the difference visible: the
# declaration decides the browser now, so an `off` in a block reports a run, not this file's preference.
CONDITION_KEYS = (
    ("PLOCK_CAPTURE_STAMP", "stamp"),
    ("PLOCK_CAPTURE_ZONE", "zone"),
    ("PLOCK_CAPTURE_TZ", "tz"),
    ("PLOCK_CAPTURE_AUDIT_ROWS", "rows"),
    ("PLOCK_CAPTURE_PATH_PREPEND", "census"),
    ("PLOCK_CAPTURE_SESSIONS", "sessions"),
    ("PLOCK_CAPTURE_SCRIPTS", "scripts"),
)
# Values a manifest is allowed to assert about the page's own scripts, read out of the driver that
# acts on them. Written here as well until 6 Nov, and the failure that buys is #211 in miniature: the
# driver renames or adds a spelling, the recorder goes on certifying the old one, and a manifest full
# of a condition nothing can produce stays green. Read the same lazy way as `driver_pages()`, for the
# same reason -- `check` still answers when the browser half cannot be imported.


def script_values():
    """`("on", "off")`, from `cdp.SCRIPT_VALUES` -- the one table of the two spellings."""
    sys.path.insert(0, HERE)
    import cdp
    return cdp.SCRIPT_VALUES

# Every page is rendered from its own template plus the shared shell and the stylesheet. The
# shared files are in every page's set on purpose: a rule in `app.css` or a change to `page.tmpl`
# moves the rendering of all five pages, and a manifest that pretended otherwise would keep
# calling four stale photographs current.
SHARED_SOURCES = ("internal/web/templates/page.tmpl",
                  "internal/web/static/app.css",
                  "internal/web/static/app.js")


def template_for(artifact, page=None):
    """Which template a photograph is evidence about -- the PAGE decides, not the file name.

    `profiles-refused.png` is the `/profiles` page in the state a refused write answers with. It is
    a second STATE of one page, not a second template, and deriving the template from the stem sent
    `record` looking for `internal/web/templates/profiles-refused.tmpl` and refusing to write the
    manifest: "a PNG named after a page with no template is not evidence about anything" -- true,
    and the wrong conclusion, because the page has a template and the file name does not.

    An artifact the driver does not declare (`lock`, `testlock`, taken by their own drivers) keeps
    the stem rule, which is the only thing known about it.
    """
    if page is None:
        return artifact
    return page.strip("/").split("/")[0] or "dashboard"


def sources_for(artifact, page=None):
    """The files a page's photograph is evidence about: its template, and what wraps it."""
    return [f"internal/web/templates/{template_for(artifact, page)}.tmpl"] + list(SHARED_SOURCES)


def pages_by_artifact():
    """`{png stem: url}` for every artifact the capture driver says it takes.

    The driver is the only thing that knows what each photograph depicts, and it already declares
    both halves -- `Page("/profiles", "profiles-refused", ...)` -- so this reads the pair rather
    than re-deriving one from the other. Same import seam as `driver_pages()`, so there is still
    exactly one list of pages in this repository.
    """
    return {spec.artifact: spec.url for spec in driver_pages()}


def post_captures():
    """`(artifact, fixture)` for the artifacts whose drivers are not `pages.py`.

    `lock.png` and `testlock.png` are photographed by `lock.py` and `testlock.py`, so the page table
    cannot say which fixture their frames are evidence about -- and a `capture` block guessed from the
    file name would attribute the wrong fixture's clock to them, which is the failure this whole field
    exists to prevent. Each of those drivers therefore declares the pair beside the code that uses it
    (`ARTIFACT` and `FIXTURE`, in the same words `Page.fixture` uses).

    Read lazily and forgivingly, in the same spirit as `driver_pages()`: if a driver cannot be
    imported, its artifact simply has no binding, and `record` refuses to invent one rather than
    pretending the question was never asked.
    """
    sys.path.insert(0, HERE)
    pairs = []
    for name in ("lock", "testlock"):
        try:
            mod = __import__(name)
        except ImportError:
            continue
        artifact = getattr(mod, "ARTIFACT", None)
        fixture = getattr(mod, "FIXTURE", None)
        if artifact and fixture:
            pairs.append((artifact, fixture))
    return pairs


def captures_by_artifact():
    """`{png stem: fixture name}` -- which fixture each frame is evidence about.

    One projection of the drivers' own declarations, for the same reason `pages_by_artifact` is a
    projection: a second table of these pairs is a second thing to forget to update, and the update
    that gets forgotten is the one that silently attributes a condition to the wrong frame.
    """
    binding = {spec.artifact: spec.fixture for spec in driver_pages()}
    for artifact, fixture in post_captures():
        binding.setdefault(artifact, fixture)
    return binding


def _source_of(fn):
    """The source of a function in this file, for the rules that can only check a clause is present.

    A rule that calls a function cannot see the caller. Both uses below are CLI wiring -- a flag, and
    the argument that carries it -- whose deletion leaves every behavioural rule green while the
    feature stops existing for the person who runs it from a shell. `inspect` is stdlib, and this
    repository's rule is about third-party dependencies (`scripts/check-deps.sh`, Go side).
    """
    import inspect
    return inspect.getsource(fn)


def read_fixture_env(path):
    """One fixture's declared conditions, as `(fixture name, {field: value})`.

    The name is the run directory's name, which is what `Page.fixture` names and what `cdp.fixture`
    resolves to a `fixture.env` -- so a caller can hand over `runs/pages/fixture.env` and the recorder
    knows, without being told twice, which entries those conditions belong to.

    The parse is `cdp.fixture`'s, not `cdp.fixture`: this runs inside `make verify` against a tree that
    may have no run directory at all, and the five keys that half is strict about (the account, the
    password, the port) are how to reach a daemon that stopped existing when the setup script exited.
    Asking an env for a *condition* it never declared is a refusal; asking it for credentials it
    correctly withholds from a committed file would be nonsense.
    """
    directory, name = os.path.split(os.path.normpath(path))
    parent = os.path.basename(directory)
    if name != "fixture.env" or not parent:
        raise SystemExit(
            f"{path} is not a fixture env. Name the file a setup script wrote -- "
            f"<repo>/testing/capture/runs/<fixture>/fixture.env -- because the directory's name is "
            f"the only thing that says which pages these conditions belong to.")
    try:
        with open(path, encoding="utf-8") as fh:
            lines = fh.readlines()
    except OSError as exc:
        raise SystemExit(f"{path} cannot be read: {exc}. Run {parent}-setup.sh first, or name the "
                         f"fixture whose conditions you mean to record.")
    env = {}
    for line in lines:
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            env[key] = value.strip().strip('"')
    conditions = {}
    for key, field in CONDITION_KEYS:
        value = env.get(key)
        if not value:
            continue
        if field == "rows":
            conditions[field] = int(value)
        elif field == "census":
            conditions[field] = repo_relative(value)
        else:
            conditions[field] = value
    return parent, conditions


def repo_relative(path):
    """A path the manifest is allowed to carry: the repository's, not the capturing machine's.

    The env holds `$CAPTURE_DIR/bin`, absolute, because it is fed to the daemon's PATH and a PATH
    entry has to be one. The manifest is a committed file, and a committed file that says
    `/home/rodney/prj/…/testing/capture/bin` is a claim about one checkout on one machine -- it makes
    the manifest differ per clone for a condition that is the same everywhere, and it publishes a
    local path. Measured on the first end-to-end run: `census` came out
    `/tmp/opencode/wt-211/testing/capture/bin`, which is both problems in one string.

    A path outside the repository is passed through rather than rewritten with `..` segments: a
    daemon whose PATH really does start somewhere else has that somewhere else as a condition, and
    inventing a repo-relative spelling for it is the mistake this function exists to stop.
    """
    if not path.startswith(os.sep):
        return path
    try:
        inside = os.path.commonpath([os.path.realpath(ROOT), os.path.realpath(path)]) \
            == os.path.realpath(ROOT)
    except ValueError:
        # Paths on different drives, or otherwise not comparable to ROOT.
        return path
    if not inside:
        return path
    return os.path.relpath(os.path.realpath(path), os.path.realpath(ROOT))


def git(args, cwd=None):
    """One git call, as text. Raises OSError when there is no git to ask."""
    out = subprocess.run(["git"] + args, cwd=cwd or ROOT, capture_output=True, text=True,
                         encoding="utf-8", timeout=60)
    if out.returncode != 0:
        raise SystemExit(f"git {' '.join(args)} failed: {out.stderr.strip()}")
    # Newlines only. A bare strip() also eats the leading space of ` M path`, which is the first
    # of the three characters `git status --porcelain` puts before a filename, and a caller that
    # counts on them then reports the source as "nternal/web/static/app.css" -- a sentence with a
    # path in it that names nothing, printed by the one check whose job is to name the file.
    return out.stdout.strip("\r\n")


def newest_commit(sources, run=git):
    """The commit that last touched any of `sources` -- the thing a photograph ages against.

    An EMPTY answer is not "nothing has touched these files". It means no commit this checkout can
    see has, and in a depth-1 clone that is the normal answer for every file in the repository.
    Callers have to tell those apart, which is why this returns "" rather than refusing: the
    refusal belongs where the reader can be told the check did not run.
    """
    return run(["log", "-1", "--format=%H", "--"] + list(sources))


def history_is_shallow(run=git):
    """Is this a shallow clone, so the history the manifest ages against is not here at all?

    `actions/checkout@v4` defaults to `fetch-depth: 1`, and a depth-1 checkout does not merely make
    the clock coarse -- it removes every commit except one, so `newest_commit` answers with that
    one for some files and with nothing for the rest. Reported as drift, that is seven stale
    screenshots on a tree whose screenshots may all be current, and it sends the reader to the
    capture package instead of to the workflow. Same distinction `check-deps.sh` draws about its
    own scanners: an empty result is "did not scan", never "found nothing".
    """
    try:
        return run(["rev-parse", "--is-shallow-repository"]).strip() == "true"
    except SystemExit:
        # A git too old to answer (the flag is 2.15, from 2015). Not shallow as far as this can
        # tell; the empty-history refusal below still catches a real depth-1 checkout, so the
        # verdict stays honest on a machine that cannot answer the cheap question.
        return False


def is_ancestor(older, newer, run=git):
    """Is `older` at or before `newer` in history?

    Answered with `rev-list --count newer..older`, which counts what `older` has that `newer` does
    not: zero means `older` brings nothing the other side lacks, so it is at or before `newer` in
    history and a photograph taken at `newer` saw the page as of `older`.

    The range, not the `newer ^older` spelling, and the difference is the whole answer: `--count
    newer ^older` is zero for an ANCESTOR and also zero for a DESCENDANT, because both have
    nothing the other lacks in that direction. Written that way the check accepts exactly the case
    it exists to refuse -- a page that moved while its photograph stayed put -- and stays green
    doing it. Measured: with the caret spelling, the drift rule below stops firing.

    Not `merge-base --is-ancestor` either, whose answer IS a non-zero exit code -- and `git()`
    turns a non-zero exit into a refusal, correctly, for every command where silence would be a
    lie. A helper that raised on "no, it is not an ancestor" would be worse than useless here,
    because "no" is the finding this file exists to print.
    """
    if not older or not newer or len(older) < 7 or len(newer) < 7:
        return False
    return run(["rev-list", "--count", f"{newer}..{older}"]).strip() == "0"


def dirty_sources(sources, run=git):
    """Which of `sources` have an uncommitted change, so a live edit retires the PNG too."""
    out = run(["status", "--porcelain", "--"] + list(sources))
    paths = []
    for line in out.splitlines():
        if not line.strip():
            continue
        # Split rather than sliced: the status column is two characters and a space, and a parser
        # that counts them is one leading-space difference away from naming a file that does not
        # exist. `-> ` is a rename, and the page is rendered from where the file went.
        path = line.split(maxsplit=1)[1] if " " in line.strip() else ""
        paths.append(path.rsplit(" -> ", 1)[-1].strip())
    return [p for p in paths if p]


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def manifest_path(directory):
    return os.path.join(directory, MANIFEST)


def read_manifest(directory):
    try:
        with open(manifest_path(directory), encoding="utf-8") as fh:
            return json.load(fh)
    except FileNotFoundError:
        return None
    except (OSError, ValueError) as exc:
        raise SystemExit(f"{manifest_path(directory)} cannot be read: {exc}")


def pngs_in(directory):
    return sorted(f for f in os.listdir(directory) if f.endswith(".png"))


def _is_sha(value, length):
    return isinstance(value, str) and len(value) == length and all(c in "0123456789abcdef"
                                                                   for c in value.lower())


def read_receipt(path):
    """One fixture's published frames, as `(fixture name, [row, ...])` (#302).

    Written by `cdp.publish` at the moment bytes land, and appended to, never rewritten: a run adds
    its own lines and cannot date anyone else's. The fixture is the run directory's name, exactly as
    `read_fixture_env` takes it, and each line repeats it so a receipt copied out of place says which
    fixture it came from rather than being read as whatever directory now holds it.

    A line this function cannot read is a REFUSAL, not a skipped line. A receipt with a hole in it is
    the empty answer that reads as "nothing was published here", which is the mistake this file calls
    out about `newest_commit` and about shallow clones: an empty result means the question went
    unanswered, and answering with it is how a guard goes green on a parse error.
    """
    directory, name = os.path.split(os.path.normpath(path))
    parent = os.path.basename(directory)
    if name != RECEIPT or not parent:
        raise SystemExit(
            f"{path} is not a capture receipt. Name the file a driver wrote -- "
            f"<repo>/testing/capture/runs/<fixture>/{RECEIPT} -- because the directory's name is the "
            f"only thing on the path that says which fixture published these frames.")
    try:
        with open(path, encoding="utf-8") as fh:
            lines = fh.readlines()
    except OSError as exc:
        raise SystemExit(f"{path} cannot be read: {exc}. Run {parent}.py to produce it, or name the "
                         f"fixture whose frames you mean to certify.")
    rows = []
    for n, line in enumerate(lines, 1):
        line = line.strip()
        if not line:
            continue
        try:
            row = json.loads(line)
        except ValueError as exc:
            raise SystemExit(f"{path}:{n} is not a receipt line ({exc}). A receipt that cannot be "
                             f"read is not evidence, and skipping the line would turn a broken "
                             f"transcript into a silent one.")
        if not isinstance(row, dict):
            raise SystemExit(f"{path}:{n} is a JSON value, not a receipt row.")
        png = str(row.get("png", ""))
        if not png:
            raise SystemExit(f"{path}:{n} names no PNG, so it says nothing was published rather "
                             f"than naming what was.")
        if not _is_sha(row.get("sha256"), 64):
            raise SystemExit(f"{path}:{n} ({os.path.basename(png)}) has no 64-hex sha256, so its "
                             f"line cannot be matched against the bytes it claims to describe -- a "
                             f"digest with a typo in it is a lie with a plausible shape (#213).")
        if row.get("head") and not _is_sha(row["head"], 40):
            raise SystemExit(f"{path}:{n} names head {str(row['head'])[:20]!r}, which is not a "
                             f"commit id. An unparseable head cannot be compared against a page.")
        row["fixture"] = row.get("fixture") or parent
        rows.append(row)
    return parent, rows


def attestation_for(png, digest, current, receipts, fixture=None, run=git):
    """The receipt line that certifies THESE bytes at THIS commit, or the sentence saying none does.

    Returns `(row, None)` when a run published them and was standing at or after `current` -- the
    page's newest commit -- and `(None, why)` otherwise. Three separate refusals, because they are
    three different mistakes and the operator has to be able to tell them apart:

      * no line names the frame at all -- the frame was not published by any run handed over;
      * a line names it with a different digest -- these bytes came from somewhere else, which is
        #294's substituted frame seen from the receipt side;
      * a line matches the bytes but its head is not at or after `current` -- a real run, an old
        one: it photographed the page as it was, and the page has moved since. That is the exact
        case D-0055 left open ("`record --shot lock` typed three commits after `lock.py` ran mints
        the current rev"), and the head comparison is what closes it: an old run cannot certify a
        newer page, however recently the flag was typed.
    """
    why = []
    for name, rows in receipts:
        for row in rows:
            png_name = os.path.basename(str(row.get("png", "")))
            if png_name != png:
                continue
            head = str(row.get("head") or "")
            if row.get("sha256") != digest:
                why.append(f"{name}'s receipt for {png} carries "
                           f"{str(row.get('sha256'))[:12]}..., which is not the digest of the file on "
                           f"disk -- those bytes were not published by that run")
                continue
            if fixture and row.get("fixture") and row["fixture"] != fixture:
                why.append(f"{png}'s receipt came from fixture {row['fixture']!r} while the driver "
                           f"photographs it from {fixture!r}: the frame was certified by a run of "
                           f"another fixture, which is the wrong conditions and the wrong date at "
                           f"once (#211)")
                continue
            if not head:
                why.append(f"{png}'s receipt from {name} names no commit, so it cannot say what "
                           f"the page looked like when the run took the frame")
                continue
            if not is_ancestor(current, head, run=run):
                why.append(f"{name}'s run stood at {head[:9]}..., which is not at or after the "
                           f"page's newest commit {current[:9]}...: that run photographed an older "
                           f"page, so it cannot certify this one")
                continue
            return row, None
    return None, ("; ".join(why) if why else
                  f"none of the receipts handed over names {png} at all")


def attestation_problems(name, entry, recorded, digest, run=git):
    """What a committed `taken` block has to answer true, as a list of sentences (#302).

    A row that carries an attestation is held to it whatever schema the file declares: the block is a
    claim, and a claim made in a /2 manifest is not a weaker claim than the same claim in a /3 one.
    What the schema decides is the other question -- whether the *absence* of one is a problem -- and
    that promise is what /3 buys.
    """
    taken = entry.get("taken")
    if taken is None:
        return []
    out = []
    if not isinstance(taken, dict):
        return [f"{name} carries a `taken` block that is not an object ({taken!r}), so nothing in it "
                f"can be checked and the row reads as attested when it is not (#302)"]
    head, want = str(taken.get("head") or ""), taken.get("sha256")
    at = str(taken.get("at") or "")
    if not _is_sha(want, 64):
        out.append(f"{name}'s attestation names a sha256 that is not a digest "
                   f"({str(want)[:20]!r}), so it cannot be matched against the photograph it "
                   f"certifies (#302)")
    elif want != digest:
        out.append(f"{name} is attested against {str(want)[:12]}... and the file on disk is "
                   f"{digest[:12]}...: the run that wrote those bytes did not write these, so the "
                   f"attestation belongs to a different photograph (#302)")
    if not _is_sha(head, 40):
        out.append(f"{name}'s attestation names head {head[:20]!r}, which is not a commit id, so "
                   f"nothing can say the run that took the frame saw the page it is dated at (#302)")
    elif not commit_exists(head, run=run):
        out.append(f"{name}'s attestation names commit {head[:12]}..., which this checkout cannot "
                   f"see. Nothing can be said about a date it cannot read, so the row certifies "
                   f"nothing (#302)")
    elif recorded and not is_ancestor(recorded, head, run=run):
        out.append(f"{name} is dated at {recorded[:12]}... -- the page's newest commit -- while the "
                   f"run that attests it stood at {head[:12]}..., which is older: a photograph taken "
                   f"before the page moved cannot be evidence about the page after it moved (#302)")
    if not at:
        out.append(f"{name}'s attestation says no time, so a reader cannot ask when the run that "
                   f"took it ran (#302)")
    return out


def commit_exists(rev, run=git):
    """Is `rev` a commit this checkout can see? Asked so that a `no` is an answer, not a refusal.

    `git()` turns a non-zero exit into a refusal, which is right everywhere except here: "no such
    commit" is the finding, in the same way `is_ancestor` refuses `merge-base --is-ancestor` for
    answering a question with an exit code.
    """
    try:
        run(["rev-parse", "--verify", "--quiet", f"{rev}^{{commit}}"])
        return True
    except SystemExit:
        return False


def pixels_older_than_the_page(current, pixels, run=git):
    """Is the photograph's own newest commit strictly behind the page's? That is a mint's shape.

    An empty `pixels` is NOT an answer to that: a frame this run photographed and nobody has
    committed yet has no history to be behind, and refusing it is refusing `make capture` (#144's
    trap -- D-0056 measured 23 of the 44 self-test rules going red when this arm was keyed on the
    absence instead of the comparison). Equal revs are not older either: that is the atomic case,
    a page and its re-take in one commit.
    """
    return bool(pixels) and not is_ancestor(current, pixels, run=run)


def pixel_history(directory, name, run=git):
    """The newest commit touching the photograph itself -- the frame's own date, not its page's.

    `""` for a directory outside this repository as well as for a frame with no history: git refuses
    a pathspec outside its worktree, and a refusal that escapes here would be a traceback where the
    honest answer is "this checkout has nothing to say about these pixels".
    """
    path = os.path.join(directory, name)
    rel = os.path.relpath(path, ROOT)
    if rel.startswith(os.pardir + os.sep) or rel == os.pardir:
        return ""
    return newest_commit([rel], run=run)


def record(directory, head=None, run=git, now=None, envs=(), shot=(), takes=()):
    """Write the manifest for the PNGs sitting in `directory`, then return it.

    Called by `pages.py` on the path that has already published its staged files. It is not
    called on the refusal path, and it must not be: a manifest written over a run that refused
    would certify photographs this run did not take.

    `envs` names the `fixture.env` files whose conditions describe these frames, one per fixture
    (#211). Each file says which fixture it belongs to by the directory it sits in, and the driver
    says which pages that fixture photographs, so neither half has to be restated -- which is the
    only reason a nine-entry manifest can carry per-fixture conditions without a per-row guess.

    `shot` names the artifacts (PNG stems, no extension) THIS run photographed. It is what makes the
    conditions describe the truth rather than the bytes: a frame the driver just re-took was taken
    under this run's conditions even when those conditions left the pixels alone -- move the fixture's
    declared clock and `settings.png` comes back byte-identical, and the honest statement about it is
    today's clock, not the one in the file. Digest comparison alone cannot see that, and getting it
    the other way round makes a fixture change refuse its own capture.

    So the precedence is: photographed by this run -> stamped from the env this run was given;
    untouched -> keeps the block the manifest already had, because the manifest is the only remaining
    evidence about how those bytes were taken and today's fixture says nothing about yesterday's
    frame. An untouched frame whose env now contradicts the block it carries is said out loud rather
    than quietly reconciled either way -- usually the fixture moved and the frame is right, sometimes
    (measured, 4 Nov: `scripts` on the two POST fixtures) the old declaration was the bug.

    `shot` is also what makes an unclaimed frame REFUSABLE instead of guessable (#294). A frame whose
    bytes differ from the entry the manifest carries, and that this run did not name, is refused:
    there is no prior rev worth carrying and no honest rev to mint, so every other outcome is the
    invented date #222 was filed to stop -- and `check` cannot catch it afterwards, because the value
    it compares is the one this function just wrote.

    With no `envs` at all this writes what it used to, under `capture-manifest/1`. Recording
    conditions is a choice the caller makes by handing over the files that state them. What no `envs`
    does NOT buy is silence about the frames: both #294 refusals below fire from `shot` and the
    manifest being read, and the bare command's honesty is a property of the set it is pointed at,
    not of the flags it was given.

    `takes` names the receipts of the runs that published these frames (#302) -- one
    `runs/<fixture>/capture.jsonl` per fixture, written by `cdp.publish` as the bytes landed. It is
    what `sources_rev` has never been able to say on its own. A frame is dated at the newest commit
    touching its PAGE, so a frame whose own pixels were last committed earlier is dated at something
    its bytes predate, and the only input that says "a run looked at the page at that commit and
    wrote these pixels" is the run itself. Without it three measurements are one finding: `7e65d3b`
    named all nine frames eighteen seconds after a page commit landed, moved no pixel, launched no
    browser, and `check` answered *9 photographs current* -- because the value it would compare is
    the one this function wrote, and `if recorded == current: continue` asks history nothing. So a
    frame this run CLAIMS (`shot`) and whose pixels are older than its page has to be attested:
    a receipt line naming the frame, carrying the digest of the bytes on disk, and standing at a
    commit at or after the page's newest one. `--shot` alone no longer buys a date.

    What that deliberately does not do is demand a receipt where history has nothing to say. A frame
    with no committed pixels yet -- every frame of a `make capture` that has not been committed, the
    ordering `fixture.sh` calls "Commit last" -- has nothing to be older than; a page move and its
    re-take in one commit are the same commit; and a carried frame keeps the rev and the attestation
    it already had rather than being asked to re-prove them. Keying the demand on the comparison and
    not on the absence is the same discipline D-0056 states for arm B, and it fails the same way if
    it is forgotten: #144's trap, a workflow that does the right thing made red.
    """
    shot = set(shot)
    receipts = [read_receipt(path) for path in takes]
    fixtures = {}
    for path in envs:
        name, conditions = read_fixture_env(path)
        if name in fixtures:
            raise SystemExit(
                f"{path} states conditions for fixture {name!r}, which an earlier --fixture-env "
                f"already stated. One env per fixture: two files claiming one fixture is either a "
                f"copy left in the wrong run directory or a fixture that was renamed halfway.")
        fixtures[name] = conditions

    present = {name[:-len(".png")] for name in pngs_in(directory)}
    unknown = sorted(shot - present)
    if unknown:
        raise SystemExit(
            f"--shot names {', '.join(unknown)}, and {directory} holds no such PNG. A driver that "
            f"reports photographing a frame it did not write would have its conditions recorded "
            f"against a file that is not there.")

    entries = []
    declared = pages_by_artifact()
    specs = {spec.artifact: spec for spec in driver_pages()}
    binding = captures_by_artifact()
    prior_doc = read_manifest(directory) or {}
    prior = {e.get("png"): e for e in prior_doc.get("pages", []) if e.get("png")}
    used = set()
    notes = []
    replaced = []
    unclaimed = []
    unattested = []
    inherited = []
    for name in pngs_in(directory):
        artifact = name[:-len(".png")]
        page = declared.get(artifact)
        sources = sources_for(artifact, page)
        missing = [s for s in sources if not os.path.exists(os.path.join(ROOT, s))]
        if missing:
            raise SystemExit(f"{name}: its manifest cannot be written, because {missing[0]} "
                             f"does not exist. A PNG named after a page with no template is not "
                             f"evidence about anything.")
        digest = sha256(os.path.join(directory, name))
        before = prior.get(name)
        current = newest_commit(sources, run=run)
        # The frame's own date, asked once and used three times below: by arm B, by the mint demand,
        # and by the note that keeps a carried `carried_from` honest. `""` means this checkout has
        # never seen these pixels, which is the shape of a capture that has not been committed yet
        # and never a finding (see `pixels_older_than_the_page`).
        pixels = pixel_history(directory, name, run=run)
        # "Unchanged" is a byte comparison with the entry the manifest already carries, not a guess
        # from timestamps: the only thing that makes re-attribution safe is knowing these exact pixels
        # were certified before.
        unchanged = bool(before) and before.get("png_sha256") == digest
        # #294, the substitution half. A frame whose bytes are NOT the ones this manifest certified,
        # and that this run did not name in `shot`, has no honest `sources_rev` to write at all: the
        # pixels came from somewhere no declaration covers. The mint below would write the commit it
        # is standing in, and `recorded == current` is exactly the arm `check` short-circuits on, so
        # the mint does not merely mis-date the frame -- it switches the refusal off. Measured 11 Nov
        # at d7a5149 through real git over a throwaway repository: nine frames recorded at `A`, the
        # shared masthead moved at `B` with `profiles.png` re-taken in that commit, `audit.png` then
        # replaced with another page's frame, one `record --shot profiles`. `check` refused the swap on
        # identity before the record and said nothing about `audit.png` after it, its rev now the
        # current commit; with the env supplied the frame also gained this run's `capture` block,
        # conditions this run never applied to those pixels (#211 reopened for one frame). Nothing
        # downstream can undo it either: the swap's own commit is the newest commit touching that PNG
        # now, so `check`'s ancestry arm reads a substituted frame as a re-take. `--shot` is the only
        # input that separates the two, which is why the refusal is here and cannot live in `check`.
        # A refusal and not a carry, because there is no prior rev worth keeping -- the entry's old
        # rev describes the file that used to be there, and pointing new bytes at it would be the same
        # invented date with a longer pedigree.
        if before and not unchanged and artifact not in shot:
            replaced.append(name)
        # #294, the other half: a frame the manifest has NEVER seen, that this run does not claim
        # either. Nothing is here to carry, so the only value available is again the commit the run
        # stands in -- and minting it also disarms the one gate that does see a frame like this:
        # `check`'s `is committed with no entry in` arm stops firing the moment an entry exists, and
        # the arm that replaces it opens `if recorded == current: continue`.
        #
        # It has to be a COMPARISON, not the absence, because "no entry" is also the ordinary shape of
        # an honest run: every frame of an uncommitted capture is new to the manifest, and that is the
        # documented ordering (`pages.py` records before anything of its run is committed; `fixture.sh`
        # says "Commit last"). Refusing the absence is refusing `make capture`, which is #144's trap --
        # see the rule below, which is written to fail if this clause ever stops being conditioned.
        #
        # The live specimen of this mint, measured 11 Nov on this branch, has an entry already and so
        # is the clause above's class rather than this one's: `docs/screenshots/360/manifest.json`
        # dates `lock.png` and `testlock.png` at `2088043cb`, they are the only two of the nine entries
        # with no `carried_from` (both revs minted, not carried), `7e65d3b` is the commit that wrote
        # them -- two minutes after `2088043` landed -- and the newest commit over each PNG's own pixels
        # is `3bcbfdd`, an ANCESTOR of `2088043`. By this file's own model those two frames predate
        # their page, and `check` answers `9 photographs current`, rc 0, because the rev it would
        # compare is the one the record minted for them. `lock.py` and `testlock.py` write no manifest
        # (they export `FIXTURE`/`ARTIFACT` for the pairing and leave the recording to whoever notices),
        # so this clause is the same mint one step earlier: a frame nobody has ever recorded, from
        # pixels older than its page.
        if before is None and artifact not in shot and current:
            if pixels_older_than_the_page(current, pixels, run=run):
                unclaimed.append(f"{name} (its pixels were last committed at {pixels[:9]}..., "
                                 f"its page at {current[:9]}...)")
        # `sources_rev` names the commit these pixels were rendered from, so it belongs to the frame
        # and not to whoever ran `record` last (#222) -- the same rule `shot` already applies to the
        # conditions block, extended to the field the gate reads. Without it a run that photographs
        # one frame writes the CURRENT commit over every frame in the directory, and `check`'s drift
        # arm opens `if recorded == current: continue`, so the re-dating is the one value that
        # short-circuits the refusal: measured on this file's own code, five frames, one page moved
        # and re-taken, one bare `record`, and `check` answered 0 problems over four frames whose
        # bytes predate the page. Carrying the prior rev instead turns that into 4 refusals, and it
        # is the only spelling under which the field still means what its name says after a partial
        # re-capture -- the property D-0023, D-0028 and D-0030 each lost a sentence to.
        #
        # `shot` used to be the way out for the honest case, and the sentence above said so until
        # #302 measured what that bought: a word typed at a keyboard. A frame re-taken under moved
        # conditions can come back byte-identical (`settings.png` does, D-0028) and only the run knows
        # it looked at the page -- so the run's receipt is the way out now, and `--shot` on its own
        # buys conditions but not a date. A carried frame whose page really has moved is still refused
        # by the drift arm with the carried rev in the sentence, which is the evidence, not a
        # cover-up. Nothing here can make a stale frame look current; the worst this does is refuse a
        # frame that was re-taken by a run whose transcript was not handed over, and the message names
        # the file to hand over.
        if unchanged and artifact not in shot and before.get("sources_rev"):
            entry = {"sources_rev": before["sources_rev"]}
            if before.get("taken"):
                # The attestation travels with the rev it certifies. Splitting the pair -- carrying
                # the date and dropping the proof, or the other way round -- would leave a row that
                # claims more than the file can show, and `check` would read the survivor as a
                # contradiction of the row's own bytes.
                entry["taken"] = before["taken"]
            elif pixels_older_than_the_page(before["sources_rev"], pixels, run=run):
                # #302's third requirement, said rather than refused: this carry is inheriting a date
                # no run attests to, and the field's own promise -- "so a reader can ask that commit
                # what the frame was rendered from" -- is false of it. Refusing here would make a
                # partial re-take of one fixture red over the frames it left alone, which is the
                # `all`-not-`any` trap this file already names for the schema; so it is said, on every
                # record, until somebody re-takes the set and the sentence goes away by itself.
                inherited.append(f"{name} (dated {before['sources_rev'][:9]}..., its pixels "
                                 f"{pixels[:9]}...)")
            if prior_doc.get("head"):
                # Which manifest these pixels were certified at, so a reader can ask that commit what
                # the frame was rendered from. Omitted rather than null when the file has no `head`:
                # a provenance field that is always the same placeholder proves nothing, and there is
                # such a placeholder in this file's own self-test (`_fake_git` used to answer
                # `rev-parse HEAD` with the shallow verdict).
                entry["carried_from"] = prior_doc["head"]
        else:
            entry = {"sources_rev": current}
            # The mint, refused where the value is written rather than committed. `shot` says this run
            # took the frame; only the receipt says when the bytes were committed relative to the page,
            # and a claim this function cannot check is one it must not write (#302, D-0055's residual:
            # "`--shot` says whether a run took a frame and nothing about when it took it").
            if artifact in shot and pixels_older_than_the_page(current, pixels, run=run):
                row, why = attestation_for(name, digest, current, receipts,
                                           fixture=binding.get(artifact), run=run)
                if row is None:
                    unattested.append(f"{name} (page at {current[:9]}..., its own pixels last "
                                      f"committed at {pixels[:9]}...; {why})")
                else:
                    entry["taken"] = {k: row[k] for k in ("at", "head", "sha256", "fixture")
                                      if row.get(k)}
                    for extra in ("browser", "pid"):
                        if row.get(extra):
                            entry["taken"][extra] = row[extra]
        entry = {
            "page": page if page is not None
            else ("/" if artifact == "dashboard" else "/" + artifact),
            "png": name,
            "png_sha256": digest,
            "sources": sources,
            **entry,
        }
        carried = before.get("capture") if unchanged and before.get("capture") else None
        fixture = binding.get(artifact)
        if artifact in shot and fixtures:
            # Photographed by this run: its conditions are this run's, whatever the bytes did.
            if not fixture or fixture not in fixtures:
                raise SystemExit(
                    f"{name}: this run photographed it and no env handed over states the conditions "
                    f"{'its fixture ' + repr(fixture) + ' was taken' if fixture else 'it was taken'} "
                    f"under. Recording it from another fixture's env is the confident wrong answer; "
                    f"recording it from nothing is #207. Run {fixture or 'the matching'}-setup.sh and "
                    f"pass its runs/{fixture or '<fixture>'}/fixture.env.")
            carried = None  # this run's env outranks what the file said about these pixels
        if carried and carried.get("fixture") == fixture:
            disagree = sorted((k, carried[k], v) for k, v in (fixtures.get(fixture) or {}).items()
                              if k in carried and carried[k] != v)
            for key, was, now_value in disagree:
                # Said, not reconciled. The frame was not taken by this run, so the manifest's block
                # is the only evidence about it and today's fixture cannot overrule that evidence --
                # but a declaration that has moved is worth a line, because sometimes the thing that
                # moved is a correction rather than a change.
                notes.append(f"{name} keeps the {key} the manifest recorded for it ({was!r}) while "
                             f"{fixture}'s fixture.env now declares {now_value!r}: this run did not "
                             f"photograph that frame, so the file describes it and not today's "
                             f"fixture. Re-take it if the old declaration was the bug.")
            entry["capture"] = carried
            used.add(fixture)
        elif fixture and fixture in fixtures:
            block = {"fixture": fixture}
            block.update(fixtures[fixture])
            spec = specs.get(artifact)
            if spec is not None and getattr(spec, "state", ()):
                # The driver's own words, not a transcription of them: #211's acceptance is that the
                # state strings cannot be retyped into a manifest, and the same reason `record` reads
                # the page list out of the driver instead of copying it.
                block["state"] = [[row, cell] for row, cell in spec.state]
            # Judged on what the ENV contributed, not on how big the block came out: the driver's
            # own `state` cells go in here too, so a block can look populated while the fixture said
            # nothing about the clock, the census or the scripts.
            if not fixtures[fixture]:
                raise SystemExit(
                    f"{name}: {fixture}/fixture.env was handed over and declares no condition at "
                    f"all, so recording it would add a block that says nothing except which fixture "
                    f"was involved -- the exact state #211 was filed about. Declare the clock and "
                    f"the scripts condition in {fixture}-setup.sh, or record without --fixture-env "
                    f"and leave this manifest at {SCHEMA_PLAIN}.")
            entry["capture"] = block
            used.add(fixture)
        elif carried:
            entry["capture"] = carried
        elif unchanged:
            # A frame this run did not touch, from a fixture this run was not given an env for, with
            # no block in the manifest it inherited: it predates the field. States nothing, refuses
            # nothing -- and the document stays /1, so `check` cannot promise what two of its entries
            # do not say. This is the committed set's situation today, and the reason a re-take of one
            # page must not demand conditions for frames nobody re-took.
            pass
        elif fixtures:
            raise SystemExit(
                f"{name}: this frame is new or re-taken, and nothing states the conditions it was "
                f"taken under. {artifact!r} belongs to fixture {fixture!r}, which is not among the "
                f"envs supplied ({sorted(fixtures)}). Run {fixture}-setup.sh and pass its "
                f"runs/{fixture}/fixture.env, or the frame will be committed as evidence about "
                f"nothing (#207).")
        entries.append(entry)

    # One message, three halves. The set is the finding: a run that left three frames unclaimed has
    # three frames to re-take, and a refusal that reports one of them sends the operator through the
    # loop three times. Raised before the notes are printed and before anything is written -- the
    # manifest on disk stays the one from before this run, which is what keeps `check`'s findings
    # about these frames alive over a refused record. All three fire whatever the caller was given:
    # they are about what a run did, and no `--fixture-env` describes that either.
    if replaced or unclaimed or unattested:
        parts = []
        if replaced:
            parts.append(
                f"{len(replaced)} frame(s) in {directory} are not the files this manifest recorded, "
                f"and this run did not say it photographed them: {', '.join(replaced)}. Those bytes "
                f"came from somewhere no declaration covers, so no commit honestly names what they "
                f"were rendered from, and the only value this command could write is the commit it is "
                f"standing in -- the value `check`'s drift arm `if recorded == current: continue` "
                f"accepts without asking history anything. That is how a swapped frame stopped being "
                f"a finding after one bare `record` (#222's mechanism, #294's measurement): `check` "
                f"refuses these bytes on identity right now, and recording them spends that finding. "
                f"Re-take them, or name every frame this run really photographed with `--shot "
                f"<artifact>` and hand over the `--fixture-env` of the fixture that took it.")
        if unclaimed:
            parts.append(
                f"{len(unclaimed)} frame(s) in {directory} have no entry in {MANIFEST}, this run did "
                f"not name them, and each one's pixels are older than its page: {'; '.join(unclaimed)}"
                f". Nothing is here to carry, so the only value this command could write is again the "
                f"commit it is standing in -- #222's sentence with a different hand on the pen -- and "
                f"recording them also removes the one gate that does see a frame like this, `check`'s "
                f"`is committed with no entry in`, in favour of the drift arm that compares a "
                f"fabricated rev against nothing (#294). This is the standing shape of the frames "
                f"whose drivers write no manifest: `lock.py` and `testlock.py` photograph and leave "
                f"the recording to whoever notices. Re-take them and name them (`--shot lock "
                f"--fixture-env runs/lock/fixture.env`, and the same for `testlock`), or record them "
                f"in the commit that photographs them -- a frame with no history yet is honestly dated "
                f"at this commit, and a frame whose pixels are this old is not.")
        if unattested:
            parts.append(
                f"{len(unattested)} frame(s) in {directory} were named with `--shot`, are about to be "
                f"dated at the newest commit touching their PAGE, and their own pixels were last "
                f"committed before that commit: {'; '.join(unattested)}. The page's date is not the "
                f"photograph's date, and this command has no way to know a run looked at the page at "
                f"that commit -- `--shot` says a frame was taken, never when its bytes were committed "
                f"relative to the page (#294's residual, #302's measurement: `7e65d3b` named all nine "
                f"frames eighteen seconds after a page commit landed, moved no pixel, launched no "
                f"browser, and `check` answered `9 photographs current`, because the rev it would "
                f"compare is the one this command writes). Hand over the receipt of the run that "
                f"published them -- `--capture-receipt runs/<fixture>/{RECEIPT}`, one per fixture, the "
                f"file `cdp.publish` writes as the bytes land -- or photograph the set again "
                f"(`pages-setup.sh` then `pages.py --out docs/screenshots/360 --overwrite`, and the "
                f"same for the fixtures you re-took), which is the only thing that makes the date "
                f"true. What you may also do, and what costs nothing, is leave the row alone: a frame "
                f"this run did not name keeps the rev it was certified at and `check` says so, which "
                f"is a smaller claim than a minted one.")
        parts.append("Nothing was written.")
        raise SystemExit("\n".join(parts))

    if inherited:
        notes.append(
            f"{len(inherited)} frame(s) carry a `sources_rev` newer than the newest commit touching "
            f"their own pixels, with nothing in the manifest saying a run took them: "
            f"{'; '.join(inherited)}. The carry is honest about the bytes -- these pixels are the ones "
            f"the file certified -- and it is inheriting a date that was minted, not measured (#302): "
            f"`carried_from` promises a reader can ask that commit what the frame was rendered from, "
            f"and for these rows it walks to a date the photograph predates. Nothing here can repair "
            f"it by re-dating: the byte-identical re-take measured on #302 shows what a re-take that "
            f"moves no pixel produces, which is no commit touching the PNG at all. Re-take the set and "
            f"record it naming every frame with its `--capture-receipt`, and these notes stop.")

    for note in notes:
        print(f"note: {note}", file=sys.stderr)

    unused = sorted(set(fixtures) - used)
    if unused:
        raise SystemExit(
            f"--fixture-env named {', '.join(unused)} and none of the PNGs in {directory} belongs to "
            f"it. A conditions file that describes nothing recorded here is either a typo, the wrong "
            f"run directory, or a fixture whose pages are photographed into another directory -- and "
            f"recording it anyway is how a manifest grows a field nobody can trace to a frame.")
    # The schema describes what the file contains, not which version of this program wrote it, and
    # the difference is whether the promise is universal: /2 says EVERY frame here states what it was
    # taken under, so `check` may hold every entry to it.
    #
    # `all`, not `any`, because of the way the committed set is actually assembled. The nine artifacts
    # in docs/screenshots/360 are photographed by three drivers -- `pages.py` per fixture, `lock.py`,
    # `testlock.py` -- and only the first of them records. So the honest re-take of one page hands the
    # recorder one fixture's env over a directory holding two frames from fixtures that were not
    # involved, and a schema chosen on `any` would call that directory /2 and then have `check` refuse
    # the two frames the run could not have known anything about. That is the trap #144 was: the
    # workflow that does the right thing, made red. A partial manifest is therefore /1, it carries the
    # blocks it really has, and `check` reports the ratio -- "7 of them state ...", which is a sentence
    # an operator reads -- instead of a refusal that sends them to run a fixture they did not touch.
    complete = bool(entries) and all("capture" in e for e in entries)
    # The same `all`-not-`any` reasoning, one field later: a directory re-taken through one fixture
    # attests the frames that fixture published and knows nothing about the two POST frames, and a /3
    # chosen on `any` would have `check` refuse the rows nobody re-took. The two promises are also
    # ranked, so a set that has conditions for everyone and attestations for some stays /2 -- the
    # weaker of the two promises it still keeps, rather than a downgrade that deletes a claim the file
    # is entitled to make (`check`'s conditions arm keys on /2 and /3 both).
    attested = bool(entries) and all("taken" in e for e in entries)
    schema = (SCHEMA_ATTESTED if complete and attested
              else SCHEMA if complete else SCHEMA_PLAIN)
    doc = {"schema": schema, "viewport": ARTIFACT_WIDTH,
           # Through the same seam as everything else that asks git a question: a record path
           # that reached for the real git could not be driven, and an undrivable path is one
           # the self-test cannot promise anything about.
           "head": head if head is not None else run(["rev-parse", "HEAD"]),
           "captured_at": now or _utc_now(), "pages": entries}
    tmp = manifest_path(directory) + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(doc, fh, indent=2, sort_keys=True)
        fh.write("\n")
    os.replace(tmp, manifest_path(directory))
    return doc


def verify_clause_problems(text):
    """Is this check still wired into `make verify`? (#144's second criterion.)

    Read from the Makefile's text rather than from a run of `make`, because the thing to notice is
    the deletion of a clause, and a recipe that stopped calling this check is indistinguishable
    from a repository that has no stale screenshots -- both are a green `verify`. Same argument
    `check-mutations.py` makes about its own summary line, one file over: the claim has to be
    pinned to the source, or the cheapest way to pass it is to stop making it.
    """
    if not text:
        return ("the Makefile could not be read, so nothing here can promise `make verify` still "
                "runs this check.")
    if "manifest.py check" not in text:
        return ("`make verify` no longer runs `manifest.py check`. A gate with no pin is a "
                "suggestion: the check exists to refuse a screenshot that predates its page, and "
                "deleting the clause is the way that failure comes back without anyone editing "
                "the check.")
    return None


# Read at import, before any self-test points ROOT at a temp box. The Makefile under test is the
# one this file ships in, not whatever directory a rule happens to be standing in.
try:
    with open(os.path.join(ROOT, "Makefile"), encoding="utf-8") as _fh:
        _MAKEFILE = _fh.read()
except OSError:  # reported as a problem by the rule below, never as a crash
    _MAKEFILE = ""


def _utc_now():
    import datetime
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def check(directory, run=git, pages=None):
    """Every way a committed photograph can stop being evidence, as a list of sentences."""
    problems = []
    doc = read_manifest(directory)
    on_disk = pngs_in(directory)
    if doc is None:
        if on_disk:
            return [f"{len(on_disk)} committed screenshot(s) in {directory} and no {MANIFEST}: "
                    f"nothing says which page each one shows or what it was rendered from, so "
                    f"none of them is evidence about the page it claims (#144)."]
        return [f"{directory} holds no screenshots and no manifest."]

    if doc.get("schema") not in SCHEMAS_READABLE:
        problems.append(f"{MANIFEST} declares schema {doc.get('schema')!r}, want one of "
                        f"{' or '.join(repr(s) for s in SCHEMAS_READABLE)}. {SCHEMA_PLAIN} is the "
                        f"form recorded before #211 and stays readable; a name outside both is a "
                        f"filed-away format, not an old manifest.")
    if doc.get("viewport") != ARTIFACT_WIDTH:
        problems.append(f"{MANIFEST} was recorded at viewport {doc.get('viewport')!r}, not "
                        f"{ARTIFACT_WIDTH} -- the acceptance width. A manifest taken at another "
                        f"width is not evidence about this one.")

    # Before any per-page claim: a checkout without history cannot produce a verdict at all, and
    # the difference between "these photographs are old" and "this check did not run" is the whole
    # difference between sending someone to the capture package and sending them to the workflow.
    if history_is_shallow(run=run):
        return [f"{MANIFEST} was not checked: this is a shallow clone, so the history that says "
                f"when a page last moved is not in this checkout. Nothing here is a finding about "
                f"the photographs. Fetch the full history (`git fetch --unshallow`; in CI, "
                f"`fetch-depth: 0` on the job that runs `make verify`) and run it again."]

    entries = doc.get("pages", [])
    specs = {spec.artifact: spec for spec in (pages if pages is not None else driver_pages())}
    seen = set()
    for e in entries:
        name = e.get("png", "")
        if not name:
            # Refused rather than allowed to fall through: `os.path.join(directory, "")` is the
            # artifact directory, and hashing a directory raises IsADirectoryError. The gate still
            # exits non-zero on a traceback, but the one manifest-shaped input that should say "an
            # entry has no PNG" would say that in a Python stack trace.
            problems.append(f"an entry in {MANIFEST} names no PNG (page "
                            f"{e.get('page', '?')!r}): nothing to compare the recorded sources "
                            f"against, so the entry certifies nothing")
            continue
        seen.add(name)
        page = e.get("page", "?")
        path = os.path.join(directory, name)
        if not os.path.exists(path):
            problems.append(f"{MANIFEST} describes {name} for {page} and no such file is "
                            f"committed -- the manifest and the artifacts have come apart")
            continue
        want = e.get("png_sha256")
        got = sha256(path)
        if want != got:
            problems.append(f"{name} is not the file this manifest recorded ({got[:12]}... on "
                            f"disk, {str(want)[:12]}... recorded): it was replaced without "
                            f"re-running the capture, so nothing here says it still fits")
        # What the frame was taken under (#211). Checked before the source claims and before any of
        # them `continue`s, because an entry that says nothing about its conditions is a problem even
        # when its template turns out to be current -- that is the whole finding.
        cap = e.get("capture")
        if doc.get("schema") in (SCHEMA, SCHEMA_ATTESTED) and not cap:
            problems.append(f"{name} is recorded under {doc.get('schema')} with no `capture` block, "
                            f"so the manifest answers \"which page is this\" and not \"under what "
                            f"conditions\": it can be read as current by a reader with no way to know "
                            f"the frame was taken with page scripts running, on a host clock, from a "
                            f"census of the capturing machine. That is #207, and re-record it from "
                            f"the fixture's own env rather than hand-writing a block.")
        elif cap:
            fixture = cap.get("fixture")
            if not fixture:
                problems.append(f"{name}'s capture block names no fixture, so its conditions belong "
                                f"to no setup script and cannot be re-declared by anyone")
            scripts = cap.get("scripts")
            if scripts is not None and scripts not in script_values():
                problems.append(f"{name} records scripts={scripts!r}, which is not one of "
                                f"{' or '.join(repr(v) for v in script_values())}. A condition with a "
                                f"typo in it is a lie with a plausible shape, and the two POST frames "
                                f"are the reason this one is worth refusing: they were taken with "
                                f"scripts on, under a driver that now turns them off (#213)")
            elif scripts == "on":
                # Legal, and not committable. `cdp.scripts_disabled` honours the declaration, so
                # taking a frame with the page's scripts running is one environment variable away --
                # which is how you measure what the switch is worth. What it buys is a measurement,
                # not evidence: this folder's criterion is "usable at 360 px with JavaScript off", and
                # a frame whose own entry says the scripts were running has never tested that
                # sentence, so it must not land in docs/screenshots/360 next to the frames that did.
                problems.append(f"{name} records scripts='on': the page's own scripts were running "
                                f"when this frame was taken, so it has never tested this folder's "
                                f"criterion -- usable at 360 px with JavaScript off "
                                f"(testing/capture/README.md). Keep that run's PNG as a measurement; "
                                f"what is committed here is the frame taken with the declaration at "
                                f"its default")
            sessions = cap.get("sessions")
            if sessions is not None and not (isinstance(sessions, str) and sessions.isdigit()):
                problems.append(f"{name} records sessions={sessions!r}, which is not a count. The "
                                f"census is the number of lockable sessions the fixture asked the "
                                f"machine for and the driver counted on the page, so a value with a "
                                f"typo in it is a condition that reads as a number and matches "
                                f"nothing (#213). Re-record the frame from its fixture's own env.")
            spec = specs.get(name[:-len(".png")])
            if spec is not None:
                want_fixture = getattr(spec, "fixture", None)
                if fixture and want_fixture and fixture != want_fixture:
                    problems.append(f"{name} records conditions from {fixture!r} while the driver "
                                    f"photographs {spec.url} from {want_fixture!r}. The conditions "
                                    f"belong to the fixture that produced the frame; a block copied "
                                    f"from another fixture's env is a confident wrong answer, and "
                                    f"that is the failure mode #211's shape note warned about")
                want_state = [[row, cell] for row, cell in getattr(spec, "state", ())]
                if want_state and cap.get("state") != want_state:
                    problems.append(f"{name} records the state {cap.get('state')!r} and the driver "
                                    f"now declares {want_state!r} for {spec.url}. The state strings "
                                    f"are the driver's, so this manifest describes a reading of the "
                                    f"page that the fixture no longer builds -- re-take the frame "
                                    f"rather than editing this entry to match")

        # What the row claims about WHO TOOK THESE BYTES (#302). In the same place as the #211 arm and
        # for the same reason: before the source claims and before any of them `continue`s, because a
        # row whose attestation is broken is a finding even when its template turns out to be current.
        # Note this runs on the row's own claim, not on the file's schema: an attestation is a claim,
        # and a claim written into a /2 manifest is not a weaker claim than the same one in a /3. What
        # /3 adds is the promise that there IS one on every row, checked after the loop.
        problems.extend(attestation_problems(name, e, e.get("sources_rev"), got, run=run))
        if doc.get("schema") == SCHEMA_ATTESTED and not e.get("taken"):
            problems.append(f"{name} is recorded under {SCHEMA_ATTESTED} with no `taken` block: the "
                            f"manifest promises every frame was published by a run that says so, and "
                            f"this row has nothing behind its `sources_rev`. Either re-take it and "
                            f"record it naming its receipt, or the set is not /3 -- record it at /2 "
                            f"and let the green sentence say which rows carry (#302)")

        sources = e.get("sources") or sources_for(name[:-len(".png")], e.get("page"))
        missing = [s for s in sources if not os.path.exists(os.path.join(ROOT, s))]
        if missing:
            problems.append(f"{page}'s manifest names {missing[0]}, which does not exist. A page "
                            f"whose template was renamed or deleted cannot be photographed, so "
                            f"the photograph is not evidence about anything")
            continue
        live = dirty_sources(sources, run=run)
        if live:
            problems.append(f"{name} is held against {page}'s sources, and {live[0]} has an "
                            f"uncommitted change: the page on disk is not the page in the "
                            f"photograph. Re-run testing/capture before committing.")
            continue
        recorded = e.get("sources_rev")
        current = newest_commit(sources, run=run)
        if not current:
            problems.append(f"{MANIFEST} was not checked against {page}'s sources: no commit this "
                            f"checkout can see touches {sources[0]}. That is a history problem, "
                            f"not a photograph problem -- a shallow or filtered fetch says the "
                            f"same thing about every page in the repository. Nothing here is a "
                            f"finding about {name}.")
            continue
        if recorded == current:
            continue
        # The page has moved since the manifest was recorded. That is only drift if the photograph
        # did not move with it, and the first version of this check could not tell the two apart:
        # it compared the manifest's own commit against the page's, so a commit that changed a
        # template AND re-took its photograph -- the one commit in which both are true -- was
        # refused by the very change that made the photograph current, with a sentence that was
        # false about it.
        #
        # So ask the history what it knows instead of what the manifest remembers. The PNG has a
        # newest commit too, and the photograph is current exactly when the page's newest change is
        # at or before the photograph's newest change. The bytes are pinned by `png_sha256`
        # regardless, so accepting the atomic case cannot smuggle in a swapped file; and the
        # failure #144 is about -- the page moved and nobody re-took -- still refuses, because then
        # the PNG's newest commit is genuinely older than the source's.
        shot = newest_commit([os.path.relpath(path, ROOT)], run=run)
        if not shot:
            problems.append(f"{MANIFEST} was not checked against {name}: no commit this checkout "
                            f"can see touches the photograph, so there is nothing to date it "
                            f"against. That is a fetch problem, not a finding about {name}.")
            continue
        if is_ancestor(current, shot, run=run):
            continue
        problems.append(f"{name} predates the newest change to {page}'s sources: the manifest was "
                        f"taken at {str(recorded)[:12]}..., {sources[0]} (or the shared shell) has "
                        f"moved to {str(current)[:12]}..., and the newest commit touching the "
                        f"photograph is {str(shot)[:12]}... -- before that change. The page grew "
                        f"and the photograph did not (#144). Re-take it and re-run "
                        f"`manifest.py record`, in a commit after the one that changed the page "
                        f"or in that same commit; what it may not be is older than the page.")

    for name in on_disk:
        if name not in seen:
            problems.append(f"{name} is committed with no entry in {MANIFEST}: nothing records "
                            f"what it was rendered from, so nothing can tell when it stops being "
                            f"current (#144)")

    # The other direction: a page added to the driver with no re-capture leaves four current
    # photographs and one page nobody has ever photographed, and every check above passes.
    for spec in (pages if pages is not None else driver_pages()):
        if spec.artifact + ".png" not in seen:
            problems.append(f"the capture driver photographs {spec.url} but {MANIFEST} has no "
                            f"entry for it: that page has never been committed as evidence")
    return problems


def driver_pages():
    """The pages the driver is contracted to photograph, read from the driver itself.

    Imported here rather than at module scope so `check` still answers when the browser driver
    cannot be imported, and so the list is never copied into this file -- a second list of the
    same five pages is a second thing to forget to update.
    """
    sys.path.insert(0, HERE)
    import pages
    return pages.PAGES


def build_parser():
    """The CLI, as a function, so a self-test can hand it tokens without running the verb."""
    ap = argparse.ArgumentParser(prog="manifest.py", description=__doc__.splitlines()[0])
    ap.add_argument("verb", nargs="?", default="check", choices=("check", "record"))
    ap.add_argument("--dir", default=os.path.join(ROOT, "docs", "screenshots", "360"))
    ap.add_argument("--fixture-env", action="append", default=[], metavar="PATH", dest="envs",
                    help="a fixture's runs/<fixture>/fixture.env, repeatable: one per fixture "
                         "photographed into --dir. Each file names its own fixture by its directory, "
                         "so conditions are never applied to a page they were not declared for "
                         "(#211). Omit it and the manifest is recorded at " + SCHEMA_PLAIN + ".")
    ap.add_argument("--shot", action="append", default=[], metavar="ARTIFACT", dest="shot",
                    help="an artifact THIS run photographed, named without .png, repeatable. Its "
                         "conditions are taken from --fixture-env rather than carried over from the "
                         "manifest, because a frame re-taken under moved conditions is a frame "
                         "taken under those conditions even when its bytes did not move. Drivers "
                         "pass it themselves; use it when recording a frame a driver did not record "
                         "(lock.py and testlock.py write no manifest).")
    ap.add_argument("--capture-receipt", action="append", default=[], metavar="PATH",
                    dest="receipts",
                    help="a fixture's runs/<fixture>/" + RECEIPT + ", repeatable: one per fixture "
                         "whose frames this run published. The driver writes it as its bytes land, "
                         "naming every frame it published, the digest of each, and the commit the run "
                         "was standing in -- which is the only evidence that a `sources_rev` newer "
                         "than a frame's own pixels describes a photograph and not just a page "
                         "(#302). Omit it and a frame whose pixels are older than its page cannot be "
                         "re-dated: `record` refuses it and says so.")
    ap.add_argument("--self-test", action="store_true")
    return ap


def summary(doc):
    """The sentence `check` prints when it found nothing -- naming the frames nobody re-took.

    A bare count reads as "this capture photographed and re-dated all nine", which is the claim #222
    is about: after a one-fixture run against the committed directory, the untouched entries are
    carried and the sentence must not imply otherwise. It is a function rather than an f-string in
    `main` so the self-test can pin the clause -- the clause is the only thing a reader of a green
    `make verify` has to tell a whole set apart from a subset, and a check whose summary lies is
    worse than one that refuses.
    """
    entries = doc.get("pages", [])
    stated = sum(1 for e in entries if e.get("capture"))
    carried = [e for e in entries if e.get("carried_from")]
    line = (f"screenshot manifest: {len(entries)} photographs current against their sources "
            f"(each pinned to {doc.get('viewport')} px and to the commit its page was rendered "
            f"from), {stated} of them also stating the fixture and conditions they were taken under")
    if not stated:
        line += (f" -- {SCHEMA_PLAIN} recorded before conditions were kept, so nothing here says "
                 f"what any frame was taken under (#211)")
    attested = [e for e in entries if e.get("taken")]
    if attested:
        line += (f", {len(attested)} of them stating the run that published the bytes and the commit "
                 f"it was standing in")
    if carried:
        from_rev = ", ".join(sorted({str(e["carried_from"])[:9] for e in carried}))
        line += (f"; {len(carried)} of them are carried -- their `sources_rev` is the one certified in "
                 f"{from_rev}, not this run's, because this run did not re-take them -- so this line "
                 f"says nothing about those frames beyond their own history")
    # The clause #302 exists to make the reader see: a row whose `sources_rev` was written by the
    # record that wrote this file, with no run's receipt behind it, is a date of the PAGE and not of
    # the photograph. `carried_from` is what separates a carried rev from a minted one, so this needs
    # no git -- and it is said on the green path, where the operator is actually reading, rather than
    # refused, because refusing here would make the atomic case (a page move and its re-take in one
    # commit, recorded bare, exactly as the notes tell you to) red over a date that happens to be
    # true. What the note costs is the comfort of a bare green sentence.
    minted = [e for e in entries
              if e.get("sources_rev") and not e.get("carried_from") and not e.get("taken")]
    if minted:
        line += (f"; {len(minted)} of them ({', '.join(str(e.get('png')) for e in minted)}) are dated "
                 f"at a commit this file's own record wrote, with no `taken` block behind the date -- "
                 f"no run has said it published those bytes, so that date names when the PAGE last "
                 f"moved and says nothing about when the photograph was taken (#302). Re-take them "
                 f"and record naming `testing/capture/runs/<fixture>/{RECEIPT}`, and this clause goes "
                 f"away by itself")
    return line


def main(argv=None):
    ap = build_parser()
    a = ap.parse_args(argv)
    if a.self_test:
        return self_test()
    if a.verb == "record":
        doc = record(a.dir, envs=a.envs, shot=a.shot, takes=a.receipts)
        with_conditions = sum(1 for e in doc["pages"] if e.get("capture"))
        attested = sum(1 for e in doc["pages"] if e.get("taken"))
        print(f"recorded {len(doc['pages'])} page(s) at {doc['viewport']} px into "
              f"{manifest_path(a.dir)}")
        if attested:
            print(f"  {attested} of them state the run that published the bytes and the commit it "
                  f"was standing in ({SCHEMA_ATTESTED} once every frame does)")
        if not attested and (a.receipts or []):
            print(f"  no frame took an attestation from the {len(a.receipts)} receipt(s) handed "
                  f"over: none of them named a frame in this directory at these bytes")
        elif not attested:
            print(f"  no {RECEIPT} was handed over, so nothing here says a run took any of these "
                  f"frames; a row whose `sources_rev` is newer than its own pixels is a page's date, "
                  f"not a photograph's (#302)")
        if with_conditions == len(doc["pages"]) and doc["pages"]:
            print(f"  all {with_conditions} state the fixture and conditions they were taken under "
                  f"({SCHEMA})")
        elif with_conditions:
            print(f"  {with_conditions} of {len(doc['pages'])} state the fixture and conditions they "
                  f"were taken under, so this stays {SCHEMA_PLAIN}: the others belong to fixtures "
                  f"this run was not given an env for. {SCHEMA} is written only when every frame "
                  f"here says what it was taken under, because that is what `check` promises")
        else:
            print(f"  {SCHEMA_PLAIN}: no --fixture-env was given, so nothing here says under what "
                  f"conditions any frame was taken. That is what #211 is about.")
        return 0
    problems = check(a.dir)
    if problems:
        print(f"screenshot manifest: {len(problems)} problem(s):")
        for p in problems:
            print(f"  {p}")
        return 1
    doc = read_manifest(a.dir)
    print(summary(doc))
    return 0


# --------------------------------------------------------------------------------------
# The contract, with no browser and no repository.
#
# Same shape as pages.py's self-test: a rule is a complaint that must be None, a canary proves a
# hollowed rule still fails, and the tally is pinned because a deleted rule is invisible to every
# rule that survives it. `run=` is the git seam -- the same reason mutset takes `git=` and
# mutate.py takes `tool=`: the behaviour under test is what the tool does when git says the
# template moved, and that cannot be made to happen by waiting for a commit.
# --------------------------------------------------------------------------------------


def _box():
    """A directory that looks like the repo: templates, static, and an empty artifact dir.

    No git and no browser: every rule below answers what the tool does when git says a source
    moved, and that is driven through `run=` rather than by waiting for a commit.
    """
    import tempfile
    box = tempfile.mkdtemp(prefix="plock-manifest-")
    for rel in list(SHARED_SOURCES) + [f"internal/web/templates/{a}.tmpl"
                                       for a in ("dashboard", "users", "profiles", "audit",
                                                 "settings", "lock", "testlock")]:
        full = os.path.join(box, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as fh:
            fh.write("x\n")
    shots = os.path.join(box, "docs", "screenshots", "360")
    os.makedirs(shots, exist_ok=True)
    return box


def _png(box, name, body=b"png"):
    with open(os.path.join(box, "docs", "screenshots", "360", name), "wb") as fh:
        fh.write(body)


# The commit a manifest recorded against is written with the default fake, so it is a name both
# the fake and the rules below have to agree on.
RECORDED = "a" * 40


def _fake_git(rev=RECORDED, dirty=(), png_rev=RECORDED, shallow=False, visible=True):
    """A git that says `rev` is the newest commit touching the sources and `dirty` is uncommitted.

    `png_rev` is the newest commit touching the photographs, and it defaults to the commit the
    manifest was recorded at: that is what a page that moved without a re-capture looks like, so
    the drift rules below stay drift rules. Set it to `rev` to ask the other question -- a page
    change and its re-take in one commit -- and to a commit after `rev` for a re-take with no page
    change at all.

    `shallow` and `visible` are the two ways a checkout can fail to have the history this check
    reads. They are separate because they refuse differently: a shallow repository is refused up
    front, before any page is looked at, while an invisible source is refused per page.
    """
    # Oldest first. A photograph left at the commit the manifest was recorded at is the older of
    # the two -- that is what drift looks like -- while an explicitly named png_rev is a re-take,
    # which sits after the page's last change.
    history = [rev] if png_rev == rev else (
        [png_rev, rev] if png_rev == RECORDED else [rev, png_rev])

    def run(args, cwd=None):
        if args[0] == "status":
            # Raw porcelain, leading space and all -- what `git` hands back for real. A fake that
            # returned the tidied version would hide exactly the parsing bug this file shipped
            # with, where the status column was sliced at an offset and the path lost a letter.
            return "\n".join(f" M {p}" for p in dirty)
        if args[0] == "log":
            paths = args[args.index("--") + 1:] if "--" in args else []
            if not visible:
                return ""
            if paths and paths[0].endswith(".png"):
                return png_rev
            return rev
        if args[0] == "rev-list":
            # `rev-list --count NEWER..OLDER`: how much OLDER has that NEWER does not. Zero is
            # "older is already behind newer", which is the answer the caller wants.
            newer, older = args[2].split("..")
            if older not in history or newer not in history:
                return "?"
            return str(max(0, history.index(older) - history.index(newer)))
        if args[0] == "rev-parse":
            # `rev-parse HEAD` is `record`'s question -- "which commit is this manifest being written
            # at" -- and it used to get the shallow verdict back, because this branch was written for
            # one caller and never looked at the argument. A box whose manifest has `head: "false"`
            # cannot carry a frame honestly: `carried_from` would name a string that is not a commit,
            # which is every provenance field in this file's own self-tests.
            if len(args) > 1 and args[1] == "HEAD":
                return rev
            if len(args) > 1 and args[1] == "--verify":
                # `rev-parse --verify --quiet <rev>^{commit}` asks "is this a commit I can see", and
                # real git answers with an exit code rather than text (#302). Answering every rev
                # with a string would make an attestation naming a commit nobody has look like a
                # checked one -- the exact shape of a claim that goes unexamined.
                want = args[-1].split("^")[0]
                if want in history or want == rev:
                    return want
                raise SystemExit(1)
            return "true" if shallow else "false"
        return "HEAD"
    return run





class _Page:
    """A stand-in for `pages.Page` that carries the three fields the conditions rules read."""

    def __init__(self, url, artifact, fixture=None, state=()):
        self.url, self.artifact = url, artifact
        self.fixture = fixture
        self.state = tuple(state)


DRIVER = [_Page("/", "dashboard"), _Page("/users", "users"), _Page("/profiles", "profiles"),
          _Page("/audit", "audit"), _Page("/settings", "settings")]


def self_test():
    global ROOT
    ran, bad = [], []

    def rule(name, complaint):
        ran.append(name)
        if complaint:
            bad.append(f"{name}: {complaint}")

    def in_box(fn):
        """Run `fn(box)` with ROOT pointed at a fresh box, and hand back its complaint.

        A `SystemExit` that reaches here is a `record`/`check` call failing while the rule was setting
        up or asking its question, which is a finding about the tree -- but a traceback that escapes
        the loop aborts the run before the remaining rules speak, so the count it leaves behind is
        wrong and the message reads as "something is wrong somewhere" rather than "this rule went
        red". Rules that WANT a refusal catch it themselves with `refused`, so this only ever turns a
        crash into a named failure.
        """
        global ROOT
        box = _box()
        saved = ROOT
        ROOT = box
        try:
            return fn(box)
        except SystemExit as exc:
            return ("a record/check call this rule needs in order to ask anything refused instead: "
                    f"{str(exc)[:220]}")
        finally:
            ROOT = saved

    def drive(setup=None, run=None, pages=DRIVER, verb="check"):
        """Run one verb over a fresh box. Returns the complaint list, or a harness error."""

        def go(box):
            if setup:
                setup(box)
            d = os.path.join(box, "docs", "screenshots", "360")
            if verb == "check":
                return check(d, run=run or _fake_git(), pages=pages)
            record(d, run=run or _fake_git(), now="2026-01-01T00:00:00Z")
            return None
        return in_box(go)

    def with_manifest(box):
        for a in ("dashboard", "users", "profiles", "audit", "settings"):
            _png(box, a + ".png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")

    def one_png(box):
        _png(box, "profiles.png")

    def stray_png(box):
        with_manifest(box)
        _png(box, "secrets.png")

    def swapped_png(box):
        with_manifest(box)
        _png(box, "profiles.png", body=b"something else entirely")

    def emptied(box):
        d = os.path.join(box, "docs", "screenshots", "360")
        os.makedirs(d, exist_ok=True)

    def manifest_only(box):
        d = os.path.join(box, "docs", "screenshots", "360")
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump({"schema": SCHEMA, "viewport": ARTIFACT_WIDTH, "pages": []}, fh)

    def wrong_width(box):
        with_manifest(box)
        p = os.path.join(box, "docs", "screenshots", "360", MANIFEST)
        doc = json.load(open(p, encoding="utf-8"))
        doc["viewport"] = 1024
        json.dump(doc, open(p, "w", encoding="utf-8"))

    def says(name, problems):
        return None if any(name in p for p in problems) else f"no problem named {name!r}"

    def a_second_state_of_one_page_shares_its_template():
        """`profiles-refused` is a STATE of `/profiles`, so its evidence is `profiles.tmpl`.

        The stem was the only rule, and it made a second state of a page unrecordable: `record`
        asked for `profiles-refused.tmpl`, found no such file, and refused to write the manifest at
        all -- "a PNG named after a page with no template is not evidence about anything". True, and
        the wrong conclusion: the page has a template and the file name does not. The artifact #138
        exists to produce was the one this tool could not certify.
        """
        if sources_for("profiles-refused", "/profiles") != sources_for("profiles", "/profiles"):
            return ("the second state does not share the page's source set, so a change to "
                    "/profiles would leave its other photograph certified as current")
        if any("profiles-refused" in s for s in sources_for("profiles-refused", "/profiles")):
            return ("the template is still read out of the file name, so `record` refuses a second "
                    "state of a page instead of manifesting it")
        # The control, and the other half of the rule: `lock.png` and `testlock.png` are taken by
        # their own drivers and are not in the page table. Resolving everything through the page
        # would leave them with no sources at all -- a manifest that checks nothing.
        if not any(s.endswith("lock.tmpl") for s in sources_for("lock")):
            return ("an artifact the driver does not declare no longer resolves to its own "
                    "template, so its photograph is pinned to nothing")
        return None

    rule("a second state of a page shares its template",
         a_second_state_of_one_page_shares_its_template())
    rule("a tree whose PNGs have no manifest is refused",
         says("no manifest", drive(one_png)))
    rule("an empty artifact directory is refused rather than passed",
         says("no screenshots", drive(emptied)))
    rule("a manifest with no pages in it is refused",
         says("never been committed as evidence", drive(manifest_only)))
    rule("a consistent tree passes, and says what it checked", drive(with_manifest))
    rule("a PNG that is not the file the manifest recorded is refused",
         says("replaced without", drive(swapped_png)))
    rule("a PNG committed with no entry is refused",
         says("no entry in", drive(stray_png)))
    rule("a source with an uncommitted change retires the photograph",
         says("uncommitted change",
              drive(with_manifest, run=_fake_git(dirty=["internal/web/templates/page.tmpl"]))))
    rule("a newer commit over a source retires the photograph",
         says("predates the newest change",
              drive(with_manifest, run=_fake_git(rev="b" * 40))))
    rule("a page the driver photographs and the manifest omits is refused",
         says("never been committed as evidence",
              drive(with_manifest, pages=DRIVER + [_Page("/secrets", "secrets")])))
    rule("a manifest recorded at another viewport is refused",
         says("not 360", drive(wrong_width)))

    # The status parser, on the two shapes that are not a plain modification. Both are the same
    # class of bug as the one this file shipped with: the sentence names a path, and the path is
    # wrong, and nothing else in the check notices.
    rule("a renamed source is named by where it went, not by the arrow",
         None if dirty_sources(["a.tmpl"], run=lambda a, cwd=None: "R  old/a.tmpl -> a.tmpl")
         == ["a.tmpl"] else "the rename line was not parsed into the file that exists now")
    def git_keeps_the_status_column():
        """The real `git()`, over a child that answers like git does.

        This is the bug this file shipped with: `git()` called a bare `strip()`, which took the
        leading space off ` M path`, and the parser that counted three characters then named the
        source as "nternal/web/static/app.css". The fake above cannot see it -- it hands the
        parser what it is told to -- so this drives the function that talks to the child.
        """
        import subprocess as sp
        saved = sp.run

        class _Out:
            returncode, stdout, stderr = 0, " M internal/a.tmpl\n", ""

        sp.run = lambda *a, **k: _Out()
        try:
            got = git(["status", "--porcelain", "--", "internal/a.tmpl"])
            if got != " M internal/a.tmpl":
                return f"git() returned {got!r}; the status column is what says WHICH file changed"
            found = dirty_sources(["internal/a.tmpl"])
            if found != ["internal/a.tmpl"]:
                return f"dirty_sources read that line as {found!r}"
        finally:
            sp.run = saved
        return None

    rule("git() hands the status line over whole, and the parser names the file",
         git_keeps_the_status_column())

    # The record side, because a manifest nobody can produce is a gate that ships once.
    def recorded(box):
        _png(box, "profiles.png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")
        doc = read_manifest(os.path.join(box, "docs", "screenshots", "360"))
        if doc["viewport"] != ARTIFACT_WIDTH or doc["captured_at"] != "2026-01-01T00:00:00Z":
            return "the manifest does not carry the viewport and timestamp it was handed"
        e = doc["pages"][0]
        if e["page"] != "/profiles" or e["sources"][0] != "internal/web/templates/profiles.tmpl":
            return f"profiles.png was recorded as {e['page']} from {e['sources']}"
        if not any(src.endswith("page.tmpl") for src in e["sources"]):
            return "the shared shell is missing from the source set, so a layout change would " \
                   "leave every other photograph looking current"
        return None

    rule("record writes the entry the check reads back", in_box(recorded))

    def recorded_then_checked(box):
        _png(box, "profiles.png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")
        d = os.path.join(box, "docs", "screenshots", "360")
        return [p for p in check(d, run=_fake_git(), pages=[_Page("/profiles", "profiles")])]

    rule("what record writes, check accepts on the same tree",
         in_box(recorded_then_checked))

    # A PNG named after a page that has no template cannot be recorded. It is a refusal rather
    # than an entry with a missing source, because the alternative is a manifest that certifies a
    # photograph of nothing.
    def orphan(box):
        _png(box, "secrets.png")
        try:
            record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git())
        except SystemExit as exc:
            return None if "does not exist" in str(exc) else f"refused for the wrong reason: {exc}"
        return "record certified a PNG whose template does not exist"

    rule("a PNG named after a page with no template cannot be recorded", in_box(orphan))

    # Controls: each proves the rule above it can still fail. Without them a rule that always
    # returns None is indistinguishable from a rule that always passes.
    def control_hollow():
        """The canary: a rule whose complaint is a constant must be reported as broken."""
        got = says("anything at all", [])
        return None if got else "the harness reported a missing problem as a pass"

    rule("canary: a rule that looks for a sentence and finds none reports it",
         control_hollow())
    rule("control: a consistent tree is not refused by the swap check",
               None if not any("replaced without" in p for p in drive(with_manifest))
               else "the swap check fires on a tree it was handed clean")

    # The gate has to be pinned to the recipe that runs it, or the cheapest way to pass it is to
    # delete the line. This reads the Makefile this file ships in -- see _MAKEFILE above.
    rule("the Makefile still runs this check inside `make verify`",
         verify_clause_problems(_MAKEFILE))
    rule("control: a Makefile with the clause deleted is caught by the pin",
         None if verify_clause_problems('verify:\n\t@set -e; \\\n\techo "==> gofmt"; \\\n')
         else "the pin did not notice the clause being deleted")

    # The clock, round 2. Both of these are the check describing the checkout rather than the
    # photographs: a depth-1 fetch and an invisible source each produce a confident sentence about
    # stale screenshots on a tree that may be perfectly current, and the reader follows the sentence
    # to the wrong file. Measured by the reviewer on `refs/pull/174/merge` at depth 1: seven
    # refusals, all of them about CI's fetch.
    def shallow_checkout(box):
        for a in ("dashboard", "users", "profiles", "audit", "settings"):
            _png(box, a + ".png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")
        d = os.path.join(box, "docs", "screenshots", "360")
        # The control first: the same tree with history visible and the page unmoved is current.
        if check(d, run=_fake_git(), pages=DRIVER):
            return "the control: a full checkout with an unmoved page was refused"
        problems = check(d, run=_fake_git(shallow=True, rev="b" * 40), pages=DRIVER)
        if not any("was not checked" in p for p in problems):
            return f"a shallow clone produced no 'did not run' sentence: {problems}"
        if any("predates" in p for p in problems):
            return (f"a shallow clone was reported as stale photographs: {problems}. The whole "
                    "point of the distinction is that the reader should not go looking for a page "
                    "that moved")
        if len(problems) != 1:
            return f"a shallow clone should produce one sentence, not {len(problems)}: {problems}"
        return None

    rule("a shallow checkout is reported as no verdict, not as stale screenshots",
         in_box(shallow_checkout))

    def invisible_sources(box):
        for a in ("dashboard", "users", "profiles", "audit", "settings"):
            _png(box, a + ".png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")
        d = os.path.join(box, "docs", "screenshots", "360")
        problems = check(d, run=_fake_git(visible=False), pages=DRIVER)
        if not any("history problem" in p for p in problems):
            return f"an empty history produced no 'this did not run' sentence: {problems[:1]}"
        if any("predates" in p for p in problems):
            return f"an empty history was reported as drift: {problems[:1]}"
        # The control: the same manifest against a git that can see the page's last change, and
        # the drift sentence is back -- so the rule above is about visibility and not about the
        # comparison having been deleted.
        moved = check(d, run=_fake_git(rev="b" * 40), pages=DRIVER)
        if not any("predates" in p for p in moved):
            return f"a page that moved without a re-take stopped being refused: {moved[:1]}"
        return None

    rule("a source no commit can be seen to touch is a fetch problem, not drift",
         in_box(invisible_sources))

    # Blocking 2: a page change and its re-taken photograph in one commit used to be refused by the
    # commit that made the photograph current, with a sentence that was false about it.
    def page_and_photograph_together(box):
        for a in ("dashboard", "users", "profiles", "audit", "settings"):
            _png(box, a + ".png")
        record(os.path.join(box, "docs", "screenshots", "360"), run=_fake_git(),
               now="2026-01-01T00:00:00Z")
        d = os.path.join(box, "docs", "screenshots", "360")
        # The page moved to b..., and so did the photograph: one commit carrying both.
        if check(d, run=_fake_git(rev="b" * 40, png_rev="b" * 40), pages=DRIVER):
            return ("a page and its re-take committed together were refused -- the trap that makes "
                    "the honest workflow red")
        # A re-take with no page change is current too (the photograph is newer than the page).
        if check(d, run=_fake_git(rev="b" * 40, png_rev="c" * 40), pages=DRIVER):
            return "a re-take with no page change was refused"
        # And the failure #144 is about still refuses: the page moved, the photograph did not.
        if not any("predates" in p for p in check(d, run=_fake_git(rev="b" * 40), pages=DRIVER)):
            return "the page moved and the photograph did not, and nothing was refused"
        return None

    rule("a page change and its re-take may share a commit", in_box(page_and_photograph_together))

    def entry_with_no_png(box):
        _png(box, "profiles.png")
        d = os.path.join(box, "docs", "screenshots", "360")
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump({"schema": SCHEMA, "viewport": ARTIFACT_WIDTH, "pages": [{}]}, fh)
        problems = check(d, run=_fake_git(), pages=[_Page("/profiles", "profiles")])
        if not any("names no PNG" in p for p in problems):
            return f"an entry with no PNG produced {problems[:1]!r}, want a sentence about the entry"
        return None

    rule("an entry with no PNG is a refusal, not a traceback", in_box(entry_with_no_png))

    # `scroll_width` was the viewport wearing a measurement's name: check() never read it, so the
    # manifest testified to a number nobody took. Now the capture hands it over and a manifest
    # without one says so.
    def no_unmeasured_claims(box):
        _png(box, "profiles.png")
        d = os.path.join(box, "docs", "screenshots", "360")
        record(d, run=_fake_git(), now="2026-01-01T00:00:00Z")
        doc = read_manifest(d)
        if "scroll_width" in doc["pages"][0]:
            return ("the manifest carries scroll_width again. It was the viewport wearing a "
                    "measurement's name, and it cannot be fixed by plumbing: record() is called "
                    "once, by pages.py, which has never measured lock.png or testlock.png -- two "
                    "of the seven entries would still be assertions. A width belongs in the "
                    "capture transcript, where it is measured and refused, not copied into a file "
                    "that can only ever be older than the measurement it claims to record.")
        return None

    rule("the manifest claims nothing it did not measure", in_box(no_unmeasured_claims))

    # ---- #211: the conditions a frame was taken under ------------------------------
    #
    # #207 taught the capture to refuse a page whose clock, census, zone, row count or scripts
    # condition is not the one its fixture declares. This file is the artifact of record, and it
    # carried none of it -- so the manifest could still be read as "this PNG is current" by someone
    # with no way to know the frame was taken with page scripts running, under a host clock, from a
    # census of the capturing machine. Every rule below exists because a field that can be wrong in
    # one specific way has to be refused in that specific way.

    def env_file(box, fixture, **overrides):
        """One fixture's declared conditions, at the path that names the fixture."""
        d = os.path.join(box, "runs", fixture)
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, "fixture.env")
        values = {"PLOCK_CAPTURE_USER": "admin", "PLOCK_CAPTURE_PASS": "hunter2",
                  "PLOCK_CAPTURE_TARGET": "casey", "PLOCK_CAPTURE_PORT": "8099",
                  "PLOCK_CAPTURE_CDP": "9222", "PLOCK_CAPTURE_STAMP": "2026-03-18T21:34:05",
                  "PLOCK_CAPTURE_ZONE": "-04:00", "PLOCK_CAPTURE_TZ": "America/New_York",
                  "PLOCK_CAPTURE_AUDIT_ROWS": "8",
                  "PLOCK_CAPTURE_PATH_PREPEND": "testing/capture/bin",
                  "PLOCK_CAPTURE_SCRIPTS": "off"}
        values.update(overrides)
        with open(path, "w", encoding="utf-8") as fh:
            for key, value in values.items():
                fh.write(f"{key}={value}\n")
        return path

    def receipt_file(box, fixture, pngs, head=RECORDED, at="2026-01-01T00:00:00Z", append=False,
                     digest_of=None):
        """One run's published frames, at the path that names the fixture (#302).

        Each line's digest is of the bytes actually sitting in the artifact directory, because that
        equality IS the check: a helper that wrote a digest of its own choosing would let a rule
        certify pixels it never looked at, which is the thing the receipt exists to make impossible.
        `digest_of={artifact: sha}` overrides one line on purpose, to drive the forged case.

        Call it after the frame is on disk -- the digest is read from the file, so a helper that ran
        first would be attesting a file that does not exist yet, which is the phantom-frame case
        `--shot` already refuses. `append=True` writes a second run's lines under the first's, the
        way a real `runs/` directory accumulates them.
        """
        d = os.path.join(box, "runs", fixture)
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, RECEIPT)
        art_dir = os.path.join(box, "docs", "screenshots", "360")
        with open(path, "a" if append else "w", encoding="utf-8") as fh:
            for a in pngs:
                want = (digest_of or {}).get(a)
                if want is None:
                    want = sha256(os.path.join(art_dir, a + ".png"))
                fh.write(json.dumps({"png": f"docs/screenshots/360/{a}.png", "sha256": want,
                                     "at": at, "head": head, "fixture": fixture,
                                     "browser": "fakedevtoolsid", "pid": 4242},
                                    sort_keys=True) + "\n")
        return path

    def recorded(box, envs=(), pngs=("dashboard", "users", "profiles", "audit", "settings")):
        d = os.path.join(box, "docs", "screenshots", "360")
        for a in pngs:
            _png(box, a + ".png")
        record(d, run=_fake_git(), now="2026-01-01T00:00:00Z", envs=envs)
        return read_manifest(d)

    def refused(fn):
        """Run `fn`, wanting a SystemExit, and hand back the complaint -- message included."""
        try:
            fn()
        except SystemExit as exc:
            return str(exc) or None
        return "REFUSED-NOTHING"

    def conditions_land_on_the_pages_that_fixture_photographs(box):
        """One fixture's env must not stamp another fixture's page, and a fixture with no page in
        this directory must not be recorded at all."""
        good = recorded(box, envs=[env_file(box, "pages")])
        if good["schema"] != SCHEMA:
            return f"recording conditions still wrote {good['schema']!r}"
        for e in good["pages"]:
            cap = e.get("capture")
            if not cap:
                return f"{e['png']} got no capture block from the pages fixture's env"
            if cap.get("fixture") != "pages":
                return f"{e['png']} was stamped from {cap.get('fixture')!r}, not 'pages'"
            if cap.get("stamp") != "2026-03-18T21:34:05" or cap.get("scripts") != "off":
                return f"{e['png']}'s conditions are not what the env declared: {cap}"
            if "password" in json.dumps(cap) or "PLOCK_CAPTURE_PASS" in json.dumps(cap):
                return f"{e['png']}'s capture block carries a credential key"
        if any(k not in cap for k in ("zone", "tz", "rows", "census")):
            return f"{e['png']}'s block dropped a declared condition: {cap}"

        # The other half of the binding question, and the one a per-row flag would get wrong: an env
        # whose pages are not in this directory is a mistake, not a no-op.
        def mismatched():
            d = os.path.join(box, "docs", "screenshots", "360")
            record(d, run=_fake_git(), now="2026-01-01T00:00:00Z",
                   envs=[env_file(box, "pages-noprof")])
        message = refused(mismatched)
        if message == "REFUSED-NOTHING" or not message:
            return ("an env for a fixture with no PNG in the directory recorded happily, so "
                    "conditions can be filed against frames they never touched")
        if "pages-noprof" not in message:
            return f"the refusal does not name the offending fixture: {message[:120]!r}"

        # And the credentials the env also holds stay out of the committed file.
        if "hunter2" in json.dumps(good):
            return "the manifest carries the fixture's password"
        return None

    rule("conditions land on the pages their fixture photographs, and nowhere else",
         in_box(conditions_land_on_the_pages_that_fixture_photographs))

    def a_declared_state_comes_from_the_driver(box):
        """The `state` strings are the driver's, so retyping them into a manifest is impossible."""
        real = {spec.artifact: spec for spec in driver_pages()}
        doc = recorded(box, envs=[env_file(box, "pages")])
        for e in doc["pages"]:
            spec = real.get(e["png"][:-4])
            want = [[row, cell] for row, cell in getattr(spec, "state", ())]
            got = e["capture"].get("state")
            if bool(want) != bool(got):
                return (f"{e['png']}: the driver declares {len(want)} state cells and the manifest "
                        f"records {len(got or [])}")
            if want and got != want:
                return f"{e['png']}: recorded {got!r}, the driver declares {want!r}"
        if not any(e["capture"].get("state") for e in doc["pages"]):
            return ("no page's state was recorded at all, so this rule is reading nothing -- the "
                    "driver would have to have lost every declared state cell")
        return None

    rule("the state strings are the driver's, not a transcription",
         in_box(a_declared_state_comes_from_the_driver))

    def an_env_that_declares_nothing_is_refused(box):
        """#207 was a capture with undeclared conditions; an empty block is the same claim with a
        field name on it."""
        bare = {"PLOCK_CAPTURE_STAMP": "", "PLOCK_CAPTURE_ZONE": "", "PLOCK_CAPTURE_TZ": "",
                "PLOCK_CAPTURE_AUDIT_ROWS": "", "PLOCK_CAPTURE_PATH_PREPEND": "",
                "PLOCK_CAPTURE_SCRIPTS": ""}

        def go():
            d = os.path.join(box, "docs", "screenshots", "360")
            _png(box, "dashboard.png")
            record(d, run=_fake_git(), now="2026-01-01T00:00:00Z",
                   envs=[env_file(box, "pages", **bare)])
        message = refused(go)
        if message == "REFUSED-NOTHING" or not message:
            return ("an env that declares no condition recorded a block anyway, which is the "
                    "undeclared-conditions state wearing /2's clothes")
        if "#211" not in message and "condition" not in message:
            return f"the refusal does not say what is wrong: {message[:120]!r}"
        return None

    rule("an env that declares no condition is refused rather than recorded",
         in_box(an_env_that_declares_nothing_is_refused))

    def conditions_follow_the_frame_not_the_recorder(box):
        """An unchanged PNG keeps the conditions it was taken under; a re-taken one is stamped from
        the env that just described it."""
        first = recorded(box, envs=[env_file(box, "pages", PLOCK_CAPTURE_STAMP="2026-03-18T21:34:05")])
        d = os.path.join(box, "docs", "screenshots", "360")
        # The fixture's declaration moves. The committed frame did not move, so its provenance may
        # not: re-recording must not re-attribute a clock to pixels taken under another one. The note
        # that this provokes is asserted by the rule below; here it is swallowed so that `make verify`
        # prints the self-test's own line and nothing else.
        import contextlib
        import io
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(), now="2026-02-01T00:00:00Z",
                   envs=[env_file(box, "pages", PLOCK_CAPTURE_STAMP="2027-01-01T00:00:00")])
        again = read_manifest(d)
        moved = [e for e in again["pages"] if e["capture"]["stamp"] != "2026-03-18T21:34:05"]
        if moved:
            return (f"{moved[0]['png']} was re-stamped to {moved[0]['capture']['stamp']!r} while its "
                    f"bytes were unchanged, so a frame taken under one clock now claims another")
        # Now the frame really is new, and the fresh declaration is the honest one -- and since #294
        # it has to be DECLARED: a changed frame this run does not name is refused rather than
        # re-dated, which is the same rule this file's recipes follow (`--shot` for every frame the
        # run took). Silence here would be the refusal firing on the honest workflow.
        _png(box, "users.png", body=b"a re-taken frame")
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(), now="2026-03-01T00:00:00Z",
                   envs=[env_file(box, "pages", PLOCK_CAPTURE_STAMP="2027-01-01T00:00:00")],
                   shot=["users"])
        retaken = read_manifest(d)
        fresh = [e for e in retaken["pages"] if e["png"] == "users.png"][0]
        if fresh["capture"]["stamp"] != "2027-01-01T00:00:00":
            return ("a re-taken frame kept the old conditions, so the block describes a capture "
                    "that no longer exists on disk")
        kept = [e for e in retaken["pages"] if e["png"] == "audit.png"][0]
        if kept["capture"]["stamp"] != "2026-03-18T21:34:05":
            return "a frame nobody re-took was re-stamped by the run that re-took another page"
        return None

    rule("conditions belong to the frame, not to whoever ran record last",
         in_box(conditions_follow_the_frame_not_the_recorder))

    def a_second_new_frame_needs_its_own_conditions(box):
        """A frame that is new and has no env is the #207 shape, and recording the OTHER fixtures'
        envs must not let it through on a guess."""
        def go():
            d = os.path.join(box, "docs", "screenshots", "360")
            for a in ("dashboard", "users-no-profiles"):
                _png(box, a + ".png")
            record(d, run=_fake_git(), now="2026-01-01T00:00:00Z",
                   envs=[env_file(box, "pages")])
        message = refused(go)
        if message == "REFUSED-NOTHING" or not message:
            return ("a new frame whose fixture declared nothing recorded anyway -- one env per "
                    "directory is not a licence to stamp an unrelated fixture's clock on it")
        if "users-no-profiles" not in message:
            return f"the refusal does not name the unbound artifact: {message[:120]!r}"
        return None

    rule("a new frame with no conditions for its own fixture is refused",
         in_box(a_second_new_frame_needs_its_own_conditions))

    def schema_decides_whether_silence_is_a_finding(box):
        """/1 predates conditions and stays readable; /2 promises them, so an entry without a block
        is a hole in a promise and has to be named."""
        _png(box, "profiles.png")
        d = os.path.join(box, "docs", "screenshots", "360")
        entry = {"page": "/profiles", "png": "profiles.png",
                 "png_sha256": sha256(os.path.join(d, "profiles.png")),
                 "sources": sources_for("profiles", "/profiles"), "sources_rev": RECORDED}
        for schema, want_problem in ((SCHEMA_PLAIN, False), (SCHEMA, True),
                                     (SCHEMA_ATTESTED, True)):
            doc = {"schema": schema, "viewport": ARTIFACT_WIDTH, "head": RECORDED,
                   "captured_at": "2026-01-01T00:00:00Z", "pages": [dict(entry)]}
            with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
                json.dump(doc, fh)
            problems = check(d, run=_fake_git(), pages=[_Page("/profiles", "profiles")])
            named = any("no `capture` block" in p for p in problems)
            if named != want_problem:
                return (f"{schema}: an entry with no capture block produced "
                        f"{'a finding' if named else 'silence'}, want "
                        f"{'a finding' if want_problem else 'silence'}")
        # And a schema name from neither generation is its own sentence, not a silent pass.
        doc["schema"] = "capture-manifest/0"
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)
        if not any("capture-manifest/0" in p for p in
                   check(d, run=_fake_git(), pages=[_Page("/profiles", "profiles")])):
            return "a manifest from an unknown generation was not named as one"
        return None

    rule("a /1 manifest stays readable and a /2 manifest is held to its promise",
         in_box(schema_decides_whether_silence_is_a_finding))

    def a_condition_that_cannot_be_true_is_refused(box):
        """The two shapes that make a recorded condition worse than an absent one: a value nobody
        declares, and conditions copied from another fixture's env."""
        _png(box, "users-no-profiles.png")
        d = os.path.join(box, "docs", "screenshots", "360")
        spec = _Page("/users", "users-no-profiles", fixture="pages-noprof",
                     state=(("casey", "no profile"),))
        good = {"page": "/users", "png": "users-no-profiles.png",
                "png_sha256": sha256(os.path.join(d, "users-no-profiles.png")),
                "sources": sources_for("users-no-profiles", "/users"), "sources_rev": RECORDED,
                "capture": {"fixture": "pages-noprof", "stamp": "2026-03-18T21:34:05",
                            "scripts": "off", "state": [["casey", "no profile"]]}}

        def check_with(capture):
            entry = dict(good)
            entry["capture"] = capture
            doc = {"schema": SCHEMA, "viewport": ARTIFACT_WIDTH, "head": RECORDED,
                   "captured_at": "2026-01-01T00:00:00Z", "pages": [entry]}
            with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
                json.dump(doc, fh)
            return check(d, run=_fake_git(), pages=[spec])

        if check_with(dict(good["capture"])):
            return f"the honest block was refused: {check_with(dict(good['capture']))[:1]}"
        wrong_fixture = dict(good["capture"], fixture="pages")
        if not any("photographs /users from" in p for p in check_with(wrong_fixture)):
            return ("conditions from one fixture recorded against a page another fixture "
                    "photographs, and nothing was refused -- a confident wrong answer")
        typo = dict(good["capture"], scripts="maybe")
        if not any("scripts=" in p for p in check_with(typo)):
            return "scripts=maybe is not a condition anyone declares, and it passed"
        # #213's key, in the same two shapes: a census that is not a count, and a census that is a
        # count of nothing. `pages` records no `sessions` at all and must stay green — the pages
        # fixture gets its census from the stub loginctl and says so through `census`, so a rule that
        # demanded the new key from every frame would refuse five honest entries.
        if any("sessions=" in p for p in check_with(dict(good["capture"]))):
            return ("an entry with no `sessions` key was refused; the pages fixture declares no "
                    "census of its own and must stay recordable without one (#213)")
        for bad_census in ("two", "1 ", ""):
            if not any("sessions=" in p for p in check_with(dict(good["capture"],
                                                                sessions=bad_census))):
                return (f"sessions={bad_census!r} is not a count, and it passed: a census with a "
                        f"typo in it reads as a condition and matches no page")
        if any("sessions=" in p for p in check_with(dict(good["capture"], sessions="8"))):
            return "a well-formed census was refused, so the rule refuses the shape and not the defect"
        stale = dict(good["capture"], state=[["casey", "assigned"]])
        if not any("no longer builds" in p for p in check_with(stale)):
            return ("an entry describing a state the driver no longer declares passed, so the "
                    "manifest can certify a reading of the page the fixture cannot produce")
        no_fixture = dict(good["capture"])
        del no_fixture["fixture"]
        if not any("names no fixture" in p for p in check_with(no_fixture)):
            return "a block that belongs to no setup script passed"
        return None

    rule("a condition that cannot be true is refused, in each shape it takes",
         in_box(a_condition_that_cannot_be_true_is_refused))

    def a_frame_taken_with_the_scripts_running_is_refused(box):
        """A legal condition can still disqualify the artifact.

        `cdp.scripts_disabled` honours `PLOCK_CAPTURE_SCRIPTS`, so a frame taken with the page's
        scripts running is one environment variable away -- that knob is what makes the condition
        measurable at all. What it buys is a measurement, not evidence for this folder's criterion,
        and the guard here is what keeps the two apart: without it the cheapest way to satisfy
        `scripts` is to commit whichever frame the last run happened to leave in the directory.
        Built as a pair, because a guard that refuses both values is a ban on the field and would
        pass for the wrong reason.
        """
        _png(box, "users-no-profiles.png")
        d = os.path.join(box, "docs", "screenshots", "360")
        spec = _Page("/users", "users-no-profiles", fixture="pages-noprof",
                     state=(("casey", "no profile"),))
        cap = {"fixture": "pages-noprof", "stamp": "2026-03-18T21:34:05", "scripts": "on",
               "state": [["casey", "no profile"]]}
        entry = {"page": "/users", "png": "users-no-profiles.png",
                 "png_sha256": sha256(os.path.join(d, "users-no-profiles.png")),
                 "sources": sources_for("users-no-profiles", "/users"), "sources_rev": RECORDED,
                 "capture": cap}
        doc = {"schema": SCHEMA, "viewport": ARTIFACT_WIDTH, "head": RECORDED,
               "captured_at": "2026-01-01T00:00:00Z", "pages": [entry]}

        def write_and_check(capture):
            entry["capture"] = capture
            with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
                json.dump(doc, fh)
            return check(d, run=_fake_git(), pages=[spec])

        problems = write_and_check(dict(cap))
        if not any("JavaScript off" in p for p in problems):
            return ("a frame whose entry says the page's scripts were running committed green, so "
                    f"the artifact certifies a criterion it never tested: {problems[:1]}")
        off = write_and_check(dict(cap, scripts="off"))
        if off:
            return ("the same block with scripts='off' was refused too, so this is a ban on naming "
                    f"the condition rather than a guard on the criterion: {off[:1]}")
        return None

    rule("a frame taken with the page's scripts running is not evidence for the criterion",
         in_box(a_frame_taken_with_the_scripts_running_is_refused))

    def a_fixture_env_path_that_names_nothing_is_refused(box):
        """The directory name IS the binding, so a path that cannot say it is not a conditions file."""
        def go(path):
            return refused(lambda: read_fixture_env(path))
        for path, want in ((os.path.join(box, "pages", "env"), "fixture.env"),
                           (os.path.join(box, "fixture.env"), "directory")):
            message = go(path)
            if message == "REFUSED-NOTHING" or not message:
                return f"{path} was accepted as a fixture env"
            if want not in message:
                return f"{path}: the refusal does not say why: {message[:120]!r}"
        missing = refused(lambda: read_fixture_env(os.path.join(box, "gone", "fixture.env")))
        if missing == "REFUSED-NOTHING" or not missing:
            return "an unreadable fixture env recorded nothing and said nothing"
        if "gone-setup.sh" not in missing:
            return f"the refusal does not name the setup script to run: {missing[:120]!r}"
        return None

    rule("a fixture env is found by the directory that names its fixture",
         in_box(a_fixture_env_path_that_names_nothing_is_refused))

    def the_operators_door_is_open(box):
        """The CLI is tested by running it, because three textual checks in a row were satisfied
        by prose.

        Version one grepped `main`'s source for `--fixture-env` and survived the flag being renamed,
        because main's closing sentence -- "no --fixture-env was given" -- contains the string.
        Version two grepped the rendered `--help`, and survived the flag being DELETED, because the
        help of the flag next to it says "its conditions are taken from --fixture-env". A CLI's own
        narration is the worst possible place to look for evidence that a flag exists: it is written
        to describe the flag whether or not the flag is there.

        So: hand the parser the tokens, and check they arrive at `record`. `record` is swapped for a
        stub, which also means nothing is written and no git is consulted, and `--help` is never
        passed -- argparse acts on `--help` the moment it sees it and never validates the rest, which
        is how version two's successor stayed green on a flag that no longer parsed.
        """
        import contextlib
        import io

        seen = {}

        def stub(directory, head=None, run=git, now=None, envs=(), shot=(), takes=()):
            seen["dir"], seen["envs"], seen["shot"] = directory, list(envs), list(shot)
            seen["takes"] = list(takes)
            return {"schema": SCHEMA_PLAIN, "viewport": ARTIFACT_WIDTH, "pages": []}

        def cli(argv):
            """`record`'s kwargs, or None when the CLI refused to take the tokens at all."""
            seen.clear()
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    main(argv)
            except SystemExit:
                return None
            return dict(seen)

        saved, env = record, env_file(box, "pages")
        globals()["record"] = stub
        try:
            got = cli(["record", "--dir", box, "--fixture-env", env, "--shot", "profiles"])
            if got is None:
                return ("record --fixture-env/--shot no longer parse, so the conditions this file "
                        "keeps can only be recorded from Python -- while this file's prose goes on "
                        "describing both flags to whoever types them")
            if got.get("envs") != [env]:
                return (f"--fixture-env parsed but reached record as {got.get('envs')!r}: the flag "
                        f"would be accepted and dropped, which is worse than a missing flag because "
                        f"nothing complains")
            if got.get("shot") != ["profiles"]:
                return (f"--shot parsed but reached record as {got.get('shot')!r}, so a frame this "
                        f"run photographed would keep the conditions in the file instead of the ones "
                        f"it was just taken under")
            # Repeatable, both of them: the committed set is recorded with one env per fixture.
            second = env_file(box, "lock")
            got = cli(["record", "--dir", box, "--fixture-env", env, "--fixture-env", second,
                       "--shot", "profiles", "--shot", "lock"])
            if got is None or got.get("envs") != [env, second] or got.get("shot") != ["profiles",
                                                                                       "lock"]:
                return ("neither flag is repeatable any more, so the committed set -- nine artifacts "
                        "from three fixtures -- cannot be recorded in one command")
            # #302's flag, under the same test for the same reason: a flag that parses and is then
            # dropped is worse than a missing flag, because the operator sees a record that completed
            # and a frame that was quietly not certified.
            receipt = os.path.join(box, "testing", "capture", "runs", "pages", RECEIPT)
            got = cli(["record", "--dir", box, "--capture-receipt", receipt])
            if got is None:
                return ("--capture-receipt does not parse, so a run that published frames has no "
                        "way from a shell to say so -- while this file's own help text describes "
                        "the flag to whoever types it")
            if got.get("takes") != [receipt]:
                return (f"--capture-receipt parsed but reached record as {got.get('takes')!r}: the "
                        f"receipt would be accepted and dropped, and every frame it was offered to "
                        f"certify refused instead")
            second_receipt = os.path.join(box, "testing", "capture", "runs", "lock", RECEIPT)
            got = cli(["record", "--dir", box, "--capture-receipt", receipt,
                       "--capture-receipt", second_receipt])
            if got is None or got.get("takes") != [receipt, second_receipt]:
                return ("--capture-receipt is not repeatable, so the committed set cannot be "
                        "certified from the three fixtures' receipts in one command")
        finally:
            globals()["record"] = saved
        return None

    rule("record --fixture-env is still the operator's door", in_box(the_operators_door_is_open))

    def a_retake_of_one_page_demands_nothing_of_the_frames_it_never_touched(box):
        """The committed set's real shape: nine artifacts, three drivers, one recorder.

        `docs/screenshots/360` holds five frames from the pages fixture, one from pages-noprof, and
        `lock.png` / `testlock.png` from the two POST drivers -- which record nothing, because only
        `pages.py` calls `record`. Re-take one page and the recorder is handed one fixture's env over a
        directory containing two frames from fixtures that were not involved. If those two were treated
        as unaccounted-for, the honest workflow would go red -- the #144 trap wearing #211's clothes --
        and if the document were called /2 anyway, `check` would then refuse the very frames it cannot
        know anything about. So: an untouched frame with no block keeps stating nothing, the manifest
        stays /1, and the schema only becomes /2 when every frame in the directory says what it was
        taken under.
        """
        d = os.path.join(box, "docs", "screenshots", "360")
        os.makedirs(d, exist_ok=True)
        for a in ("profiles", "profiles-refused", "lock"):
            _png(box, a + ".png")
        # The manifest as committed today: every entry, no conditions anywhere, schema /1.
        entry = lambda a, page: {"page": page, "png": a + ".png",
                                 "png_sha256": sha256(os.path.join(d, a + ".png")),
                                 "sources": sources_for(a, page), "sources_rev": RECORDED}
        doc = {"schema": SCHEMA_PLAIN, "viewport": ARTIFACT_WIDTH, "head": RECORDED,
               "captured_at": "2026-01-01T00:00:00Z",
               "pages": [entry("profiles", "/profiles"),
                         entry("profiles-refused", "/profiles"),
                         entry("lock", "/lock-now")]}
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)

        # One page is re-taken; only its fixture's env is in hand, as pages.py hands it -- with its
        # `--shot` list too, because that is what `pages.py:1097` actually passes
        # (`shot=[spec.artifact for spec in selected]`), and since #294 a changed frame that stays
        # unnamed is a refusal rather than a re-dating.
        _png(box, "profiles.png", body=b"a re-taken frame")
        # `refused` and not a bare call: a rule that lets the SystemExit escape crashes the whole
        # self-test with a traceback instead of naming the rule, and a gate that crashes is read as
        # "something is wrong somewhere" rather than "this workflow went red".
        complaint = refused(lambda: record(d, run=_fake_git(), now="2026-02-01T00:00:00Z",
                                           envs=[env_file(box, "pages")], shot=["profiles"]))
        # `refused` reports silence as the sentinel string, because "nothing was refused" is the
        # answer a refusal-wanting rule needs to distinguish from a real message.
        if complaint and complaint != "REFUSED-NOTHING":
            return f"the honest re-take was refused: {str(complaint)[:160]}"
        after = read_manifest(d)
        by_png = {e["png"]: e for e in after["pages"]}
        if after["schema"] != SCHEMA_PLAIN:
            return (f"the manifest became {after['schema']!r} while lock.png still states nothing, "
                    f"so check would hold an entry to a promise nobody made for it")
        if "capture" not in by_png["profiles.png"]:
            return "the re-taken frame got no conditions, so the run that took it stated nothing"
        if by_png["profiles.png"]["capture"].get("fixture") != "pages":
            return f"the re-taken frame was stamped {by_png['profiles.png']['capture']!r}"
        if "capture" in by_png["lock.png"]:
            return ("lock.png acquired conditions from the pages fixture's env -- a block nobody "
                    "declared for it, which is the confident wrong answer #211 refuses")
        shot = [_Page("/profiles", "profiles"), _Page("/profiles", "profiles-refused")]
        if check(d, run=_fake_git(), pages=shot):
            return (f"the honest re-take was refused: {check(d, run=_fake_git(), pages=shot)[:1]}")

        # And when every fixture involved hands over its env, the directory really is /2.
        record(d, run=_fake_git(), now="2026-03-01T00:00:00Z",
               envs=[env_file(box, "pages"), env_file(box, "lock")])
        full = read_manifest(d)
        if full["schema"] != SCHEMA:
            return f"every frame stated its conditions and the document stayed {full['schema']!r}"
        if not all("capture" in e for e in full["pages"]):
            return "a /2 manifest with an entry that states nothing"
        if check(d, run=_fake_git(), pages=shot):
            return f"a complete /2 manifest was refused: {check(d, run=_fake_git(), pages=shot)[:1]}"
        return None

    rule("a re-take of one page demands nothing of the frames it never touched",
         in_box(a_retake_of_one_page_demands_nothing_of_the_frames_it_never_touched))

    def a_path_in_the_manifest_is_the_repositorys(box):
        """`census` is the one condition whose env value is a filesystem path."""
        inside = os.path.join(ROOT, "testing", "capture", "bin")
        if repo_relative(inside) != os.path.join("testing", "capture", "bin"):
            return (f"an in-repo absolute path recorded as {repo_relative(inside)!r}; the manifest is "
                    f"a committed file and that string is one checkout on one machine")
        outside = os.path.join(os.path.dirname(os.path.realpath(ROOT)), "elsewhere", "bin")
        if repo_relative(outside) != outside:
            return (f"a path outside the repository was rewritten to {repo_relative(outside)!r}; a "
                    f"daemon whose PATH starts elsewhere has that as a condition, and a `..` "
                    f"spelling invents a location the fixture never had")
        relative = "testing/capture/bin"
        if repo_relative(relative) != relative:
            return f"an already-relative value was rewritten to {repo_relative(relative)!r}"
        # And through the env, which is where the absolute value actually arrives.
        path = env_file(box, "pages", PLOCK_CAPTURE_PATH_PREPEND=inside)
        name, conditions = read_fixture_env(path)
        if conditions.get("census") != os.path.join("testing", "capture", "bin"):
            return f"the env's absolute census recorded as {conditions.get('census')!r}"
        blob = json.dumps(recorded(box, envs=[path]))
        if os.path.realpath(ROOT) in blob:
            return "the manifest carries the repository root in it"
        return None

    rule("a path in the manifest is the repository's, not the capturing machine's",
         in_box(a_path_in_the_manifest_is_the_repositorys))

    def a_frame_this_run_took_is_stamped_from_this_run(box):
        """Bytes are not provenance.

        Move the fixture's declared clock and `settings.png` comes back byte-identical -- nothing on
        that page prints a time. A recorder that decides by digest alone would then keep the old clock
        on a frame that was just taken under the new one, and the failure runs the other way as well:
        a fixture change would refuse its own capture, because the honest re-run looks like a
        contradiction. So the driver says what it photographed and the env it was run under wins.
        """
        env_a = env_file(box, "pages", PLOCK_CAPTURE_STAMP="2026-03-18T21:34:05")
        recorded(box, envs=[env_a])
        d = os.path.join(box, "docs", "screenshots", "360")
        env_b = env_file(box, "pages", PLOCK_CAPTURE_STAMP="2027-01-01T00:00:00")

        # The same bytes, re-photographed: no _png() call, so no digest changed. The notes this
        # provokes for the frames left alone are asserted by the rule below; swallowed here so the
        # self-test prints its own line and nothing else.
        import contextlib
        import io
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(), now="2026-02-01T00:00:00Z", envs=[env_b], shot=["settings"])
        after = {e["png"]: e for e in read_manifest(d)["pages"]}
        if after["settings.png"]["capture"]["stamp"] != "2027-01-01T00:00:00":
            return ("a frame re-photographed under a moved clock kept the old one, so the manifest "
                    "describes a capture that no longer exists")
        if after["audit.png"]["capture"]["stamp"] != "2026-03-18T21:34:05":
            return ("a frame this run did not photograph was re-stamped anyway -- the driver's word "
                    "is the only thing separating 'taken under today' from 'certified before'")

        # A frame this run took, with no env for its fixture, is the #207 shape and refuses.
        message = refused(lambda: record(d, run=_fake_git(), now="2026-03-01T00:00:00Z",
                                        envs=[env_file(box, "lock")], shot=["settings"]))
        if message == "REFUSED-NOTHING" or not message:
            return ("a photographed frame with no conditions for its own fixture recorded anyway, "
                    "so `shot` turned a refusal into a guess")
        if "photographed it" not in message:
            return f"the refusal does not say what happened to the frame: {message[:120]!r}"
        return None

    rule("a frame this run photographed is stamped from this run, not from the file",
         in_box(a_frame_this_run_took_is_stamped_from_this_run))

    # ---- #222: the same rule applied to the field the GATE reads ---------------------
    #
    # Everything above is about `capture`, and the closure of #222 read as though it settled the
    # issue. It did not: `sources_rev` is written from the commit and the clock for every PNG in the
    # directory, and `check`'s drift arm opens `if recorded == current: continue`, so a record that
    # photographs one frame mints the certificate for the frames it left alone. Two rules, because
    # the finding has two halves -- what the field must say, and what the gate must then do.

    def an_untouched_frame_keeps_the_rev_it_was_rendered_from(box):
        import contextlib
        import io
        env = env_file(box, "pages")
        first = recorded(box, envs=[env])
        if first["head"] == "false":
            return ("`record` still answers `rev-parse HEAD` with the shallow verdict, so `head` is a "
                    "placeholder and `carried_from` would name a string that is not a commit")
        d = os.path.join(box, "docs", "screenshots", "360")
        _png(box, "profiles.png", body=b"re-taken under the moved page")
        # `profiles.png` is the frame this run claims, and its pixels are older than the moved page,
        # so since #302 it needs the receipt of the run that re-took it -- otherwise this rule would
        # be measuring the new refusal instead of the carry it is about. `head` is the moved commit:
        # the re-take happened after the page moved, which is the only ordering under which dating it
        # there is true.
        receipt = receipt_file(box, "pages", ["profiles"], head="b" * 40,
                               at="2026-01-02T00:00:00Z")
        moved = _fake_git(rev="b" * 40)
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=moved, now="2026-01-02T00:00:00Z", envs=[env], shot=["profiles"],
                   takes=[receipt])
        after = {e["png"]: e for e in read_manifest(d)["pages"]}
        lied = sorted(n for n, e in after.items()
                      if n != "profiles.png" and e.get("sources_rev") != RECORDED)
        if lied:
            return (f"{lied[0]} was re-stamped to the current commit by a run that did not photograph "
                    f"it, and `recorded == current` is the arm `check` short-circuits on -- the "
                    f"re-stamp is not a wrong sentence about the frame, it is the refusal switched "
                    f"off (#222)")
        if after["profiles.png"].get("sources_rev") != "b" * 40:
            return ("the frame this run DID photograph kept the old rev, so `shot` decides nothing "
                    "and the honest re-take is indistinguishable from the stale frame")
        if after["audit.png"].get("carried_from") != first["head"]:
            return ("a carried frame does not name the manifest its rev came from, so the field that "
                    "says 'this one is older' cannot be audited")
        problems = check(d, run=moved, pages=DRIVER)
        if not problems:
            return ("a partial record left four frames checking clean over a page that had moved: "
                    "0 problems where there are four, which is what #222 measured on this file")
        missing = [a for a in ("audit", "dashboard", "settings", "users")
                   if not any(p.startswith(a + ".png") and "predates" in p for p in problems)]
        if missing:
            return f"carried frames that did not travel with the page were not refused: {missing}"
        return None

    rule("a frame this run did not take keeps the rev its bytes were rendered from",
         in_box(an_untouched_frame_keeps_the_rev_it_was_rendered_from))

    def the_green_sentence_names_the_frames_it_did_not_take(box):
        import contextlib
        import io
        env = env_file(box, "pages")
        recorded(box, envs=[env])
        d = os.path.join(box, "docs", "screenshots", "360")
        _png(box, "profiles.png", body=b"re-taken")
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(), now="2026-01-02T00:00:00Z", envs=[env], shot=["profiles"])
        doc = read_manifest(d)
        quiet = check(d, run=_fake_git(), pages=DRIVER)
        if quiet:
            return f"the carried set did not check clean before the sentence was read: {quiet[0]}"
        line = summary(doc)
        if "carried" not in line or "did not re-take them" not in line:
            return (f"the green sentence counts {len(doc['pages'])} photographs without saying which "
                    f"of them this run did not take: {line}")
        # The other direction, because it is the same claim from the reader's side: a run that really
        # does take the set clears the carry instead of adding to it.
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(), now="2026-01-03T00:00:00Z", envs=[env],
                   shot=["dashboard", "users", "profiles", "audit", "settings"])
        after = read_manifest(d)
        if any(e.get("carried_from") for e in after["pages"]):
            return "a record that took the whole set still carries frames, so the clause never clears"
        if "carried" in summary(after):
            return "the whole-set sentence still claims frames were carried"
        return None

    rule("the green sentence names the frames the record did not take, and a full set clears it",
         in_box(the_green_sentence_names_the_frames_it_did_not_take))

    # ---- #294: the frame nobody claimed ------------------------------------------------
    #
    # #222 stopped `record` moving a rev for a frame it did not take by CARRYING the prior entry's
    # value, and the carry needs three things at once: a prior entry, identical bytes, and a rev to
    # carry. Two inputs still reached the mint (issue #294, both measured at d7a5149 through real
    # git over a throwaway repository, not read off this file): bytes swapped in from another page,
    # and a frame the manifest has never seen. Both are refused at record time now, because `check`
    # cannot be the last line -- by the time it runs, the value its drift arm compares is the one
    # `record` invented, and the swap's own commit is the newest commit touching the PNG.

    def a_changed_frame_nobody_named_is_refused(box):
        """Arm A: bytes the manifest does not recognise, and no `--shot` claiming them."""
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        before = recorded(box, envs=[env])
        _png(box, "audit.png", body=b"another page's frame, swapped in")
        message = refused(lambda: record(d, run=_fake_git(), now="2026-02-01T00:00:00Z",
                                         envs=[env], shot=["profiles"]))
        if message == "REFUSED-NOTHING":
            return ("a frame whose bytes are not the ones the manifest recorded was re-dated by a run "
                    "that did not claim it, and `recorded == current` is the arm `check` "
                    "short-circuits on -- the re-dating is the identity finding deleted (#294)")
        if "audit.png" not in message:
            return f"the refusal does not name the frame it is refusing: {message[:120]!r}"
        if "--shot" not in message:
            return f"the refusal does not name the flag that resolves it: {message[:120]!r}"
        # A refusal that wrote anything is the bug with extra steps: the manifest on disk has to stay
        # the one that still describes the swap as a finding.
        if read_manifest(d)["pages"] != before["pages"]:
            return "the refused record rewrote the manifest, which is the thing #294 refuses to do"
        problems = check(d, run=_fake_git(), pages=DRIVER)
        if not any(p.startswith("audit.png") and "not the file" in p for p in problems):
            return (f"after the refusal `check` no longer names the swap, so the finding is gone "
                    f"either way: {problems[:1]}")
        # The way out, because a refusal with no route through it is a dead directory: the frame is
        # honest as soon as the run says it took it, and its conditions are then this run's.
        again = refused(lambda: record(d, run=_fake_git(), now="2026-02-02T00:00:00Z",
                                       envs=[env], shot=["profiles", "audit"]))
        if again != "REFUSED-NOTHING":
            return (f"naming the frame in `--shot` did not clear the refusal, so an honest re-take "
                    f"has no route through it: {str(again)[:120]!r}")
        after = {e["png"]: e for e in read_manifest(d)["pages"]}
        if (after["audit.png"].get("capture") or {}).get("stamp") != "2026-03-18T21:34:05":
            return ("the named frame did not take this run's conditions, so the declaration was "
                    "believed for the rev and ignored for the block")
        return None

    rule("a frame whose bytes moved and nobody claimed is refused, and a named re-take clears it",
         in_box(a_changed_frame_nobody_named_is_refused))

    def a_frame_new_to_the_manifest_with_older_pixels_is_refused(box):
        """Arm B: nothing to carry, and the only rev available is the one the run stands in.

        `lock.py` and `testlock.py` write no manifest, so their frames reach the committed set with no
        entry and pixels from whatever commit last touched them (#294 names `lock.png` and
        `testlock.png` at `26f19f181`/`99099f982`, both behind the commit that moved the shared page).
        The refusal is a comparison, not the absence: an uncommitted capture makes EVERY frame new to
        the manifest, and that ordering is what the notes and `fixture.sh` tell people to do.
        """
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        before = recorded(box, envs=[env])
        _png(box, "lock.png", body=b"a frame lock.py photographed and nobody recorded")
        moved = _fake_git(rev="b" * 40)          # the page has moved since those pixels were taken
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z",
                                         shot=["profiles"]))
        if message == "REFUSED-NOTHING":
            return ("a frame with no prior entry was dated at the current commit by a run that did "
                    "not claim it, while its own pixels were last committed a commit earlier -- the "
                    "mint writes #222's sentence and the drift arm then compares a fabricated rev "
                    "against nothing (#294)")
        if "lock.png" not in message:
            return f"the refusal does not name the frame it is refusing: {message[:120]!r}"
        if "have no entry in" not in message:
            return (f"the refusal is not the unrecorded-frame arm, so something else fired first: "
                    f"{message[:160]!r}")
        if "--shot" not in message or "--fixture-env" not in message:
            return f"the refusal names neither flag that resolves it: {message[:120]!r}"
        if read_manifest(d)["pages"] != before["pages"]:
            return "the refused record rewrote the manifest"
        problems = check(d, run=moved, pages=DRIVER)
        if not any(p.startswith("lock.png") and "no entry" in p for p in problems):
            return (f"after the refusal `check` no longer calls the frame unrecorded, so the "
                    f"finding is gone either way: {problems[:1]}")
        # The honest ordering this file already tells people to use: record the frame in the commit
        # that photographs it, bare. Then its pixels have nothing to disagree with and there is
        # nothing to refuse -- which is why an absence of history is not the trigger above, and why a
        # refusal keyed on "no entry" instead of on the comparison is #144's trap: `record` over a
        # directory of frames nobody has committed yet is the normal thing to do, and `pages.py`
        # records before anything of its run is committed. Both spellings of "this run's own frames"
        # have to survive: untracked (`pages.py`'s ordering) and committed in the very commit the
        # manifest is written at (the notes' ordering).
        for label, honest in (("untracked", _fake_git(rev="b" * 40, png_rev=None)),
                              ("committed in this very commit", _fake_git(rev="b" * 40,
                                                                         png_rev="b" * 40))):
            again = refused(lambda: record(d, run=honest, now="2026-02-02T00:00:00Z"))
            if again != "REFUSED-NOTHING":
                return (f"a frame with nothing to disagree with ({label}) was refused, so the "
                        f"documented ordering -- record the run's own frames, bare -- is red: "
                        f"{str(again)[:120]!r}")
        entry = [e for e in read_manifest(d)["pages"] if e["png"] == "lock.png"]
        if not entry or entry[0]["sources_rev"] != "b" * 40:
            return f"the frame with no history was not recorded at the current commit: {entry[:1]}"
        return None

    rule("a frame new to the manifest with pixels older than its page is refused, and a frame with "
         "no history at all is not",
         in_box(a_frame_new_to_the_manifest_with_older_pixels_is_refused))

    def a_moved_declaration_is_said_not_reconciled(box):
        """An untouched frame whose env now disagrees keeps its block, and the file says so."""
        import contextlib
        import io
        d = os.path.join(box, "docs", "screenshots", "360")
        recorded(box, envs=[env_file(box, "pages", PLOCK_CAPTURE_SCRIPTS="on")])
        stream = io.StringIO()
        with contextlib.redirect_stderr(stream):
            record(d, run=_fake_git(), now="2026-02-01T00:00:00Z",
                   envs=[env_file(box, "pages", PLOCK_CAPTURE_SCRIPTS="off")])
        said = stream.getvalue()
        if "scripts" not in said or "'on'" not in said or "'off'" not in said:
            return (f"a declaration that moved was said silently: {said[:160]!r} -- measured on "
                    f"the two POST fixtures, where the value that moved was a correction")
        after = {e["png"]: e for e in read_manifest(d)["pages"]}
        if after["settings.png"]["capture"]["scripts"] != "on":
            return ("an untouched frame was rewritten to today's declaration, which is the silent "
                    "re-attribution #211 refuses: this run did not take that frame")
        return None

    rule("a declaration that moved is said out loud, not reconciled",
         in_box(a_moved_declaration_is_said_not_reconciled))

    def a_shot_with_no_png_is_refused(box):
        """The driver's word is evidence, so it has to be checkable against the directory."""
        def go():
            d = os.path.join(box, "docs", "screenshots", "360")
            _png(box, "profiles.png")
            record(d, run=_fake_git(), now="2026-01-01T00:00:00Z", envs=[env_file(box, "pages")],
                   shot=["profiles", "profiles-nosuch"])
        message = refused(go)
        if message == "REFUSED-NOTHING" or not message:
            return ("a run claimed to have photographed a frame that is not in the directory and "
                    "nothing was refused, so `shot` is a licence to attach conditions to nothing")
        if "profiles-nosuch" not in message:
            return f"the refusal does not name the phantom artifact: {message[:120]!r}"
        return None

    rule("a run cannot report photographing a frame that is not there",
         in_box(a_shot_with_no_png_is_refused))

    # ---- #302: the frame somebody NAMED ------------------------------------------------
    #
    # #294 stopped the frame nobody claimed. This is the other half of its own title: a claimed
    # frame was still dated by the page it depicts and not by its pixels, and `check`'s
    # `recorded == current` arm cannot see the mint because `record` wrote the value it compares.
    # Measured 12 Nov with real git over a throwaway repository (`P302_MODE=pre` over a tree built
    # like this one, nine frames, one shared-shell commit with no photograph in it): a bare
    # `record --shot <all nine>` re-dates nine of nine rows at the page's newest commit, `git status`
    # shows no PNG dirty, no browser ran, and `check` then answers *9 photographs current*, rc 0.
    # The same script's third measurement is why no reading of history can close this: the honest
    # re-take of those nine frames came back byte-identical, so it produced no commit touching a PNG,
    # so `newest_commit(png)` can never catch a page commit that moved no pixels (the re-take #302 measured
    # came back byte-identical). The only
    # input that says a run looked at the page is the run's own receipt.

    def a_claimed_frame_with_older_pixels_needs_the_run_that_took_it(box):
        """M1 and M3 in one shape: the mint is refused, the attestation buys it, and the honest
        orderings that look like it stay legal."""
        import contextlib
        import io
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        before = recorded(box, envs=[env])
        moved = _fake_git(rev="b" * 40)          # the page moved; the frames did not
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles", "users"]))
        if message == "REFUSED-NOTHING":
            return ("a run named two frames with `--shot` and re-dated them at the page's newest "
                    "commit while their own pixels were committed earlier -- that is M1: nine rows "
                    "of `7e65d3b` minted on a word, and `if recorded == current: continue` means "
                    "`check` can never ask history about it (#302)")
        if "profiles.png" not in message:
            return f"the refusal does not name the frame it is refusing: {message[:120]!r}"
        if "--capture-receipt" not in message:
            return (f"the refusal does not name the input that resolves it, so the operator has "
                    f"nothing to do: {message[:160]!r}")
        if "a" * 9 not in message or "b" * 9 not in message:
            return ("the refusal does not quote both revs -- the pair is the finding, and a "
                    f"sentence without it reads as a missing flag: {message[:160]!r}")
        if read_manifest(d)["pages"] != before["pages"]:
            return "the refused record rewrote the manifest, spending `check`'s findings (#294's rule)"
        quiet = check(d, run=moved, pages=DRIVER)
        if not any(p.startswith("profiles.png") and "predates" in p for p in quiet):
            return ("after the refusal `check` no longer names the stale frame, so the finding is "
                    f"gone either way: {quiet[:1]}")
        # The way out, and the only one that makes the date true: the run that took the frames hands
        # over its receipt. Byte-identical pixels, so nothing but the attestation moved.
        receipt = receipt_file(box, "pages", ["profiles", "users"], head="b" * 40,
                               at="2026-02-01T00:00:00Z")
        again = refused(lambda: record(d, run=moved, now="2026-02-02T00:00:00Z", envs=[env],
                                       shot=["profiles", "users"], takes=[receipt]))
        if again != "REFUSED-NOTHING":
            return (f"an attested re-take was refused, so the guard is unsatisfiable and the only "
                    f"way through it is the hand edit #301 forbids: {str(again)[:160]!r}")
        doc = read_manifest(d)
        rows = {e["png"]: e for e in doc["pages"]}
        if not rows["profiles.png"].get("taken"):
            return "the attested frame kept no `taken` block, so nothing in the file says a run took it"
        if rows["profiles.png"]["taken"].get("head") != "b" * 40:
            return "the `taken` block does not name the commit the run was standing at"
        # What the attestation is worth, stated as a difference: the two frames the run took are no
        # longer findings, and the three it left alone still are. A guard that made both green is
        # M2's silence with a field added; one that made both red is unsatisfiable.
        named = [p for p in check(d, run=moved, pages=DRIVER)]
        for png in ("profiles.png", "users.png"):
            if any(p.startswith(png) and "predates" in p for p in named):
                return (f"the attested frame {png} is still reported as drift, so the receipt buys "
                        f"nothing: {[p for p in named if p.startswith(png)][:1]}")
        for png in ("audit.png", "settings.png", "dashboard.png"):
            if not any(p.startswith(png) and "predates" in p for p in named):
                return (f"{png} was never re-taken and `check` stopped reporting it, which is the "
                        f"mint's outcome reached a different way")
        # And the shape that must never be asked to attest: a frame with no history at all. A run
        # that has photographed and not yet committed is `make capture`, `fixture.sh` says Commit
        # last, and D-0056 measured 23 rules going red when an arm keyed on the absence instead of
        # the comparison. Demand nothing here, and record it bare.
        _png(box, "lock.png", body=b"lock.py photographed it five minutes ago, nothing committed")
        lock_env = env_file(box, "lock")           # its own fixture, not the pages one
        honest = refused(lambda: record(d, run=_fake_git(rev="b" * 40, png_rev=None),
                                        now="2026-02-03T00:00:00Z", envs=[lock_env],
                                        shot=["lock"]))
        if honest != "REFUSED-NOTHING":
            return (f"a claimed frame with no history was asked for a receipt it cannot have, which "
                    f"is #144's trap wearing this fix's clothes: {str(honest)[:160]!r}")
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=_fake_git(rev="b" * 40, png_rev=None), now="2026-02-03T00:00:00Z",
                   envs=[lock_env], shot=["lock"])
        fresh = [e for e in read_manifest(d)["pages"] if e["png"] == "lock.png"]
        if not fresh or fresh[0]["sources_rev"] != "b" * 40:
            return f"the frame with no history was not recorded at the current commit: {fresh[:1]}"
        return None

    rule("a claimed frame whose pixels predate its page needs the run that took it, and a frame with "
         "no history needs nothing",
         in_box(a_claimed_frame_with_older_pixels_needs_the_run_that_took_it))

    def a_receipt_for_other_bytes_is_not_an_attestation(box):
        """The receipt is a claim about THESE pixels. A digest that does not match is #294's
        substituted frame seen from the other side, and it must not buy the mint."""
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        recorded(box, envs=[env])
        moved = _fake_git(rev="b" * 40)
        bogus = receipt_file(box, "pages", ["profiles"], head="b" * 40,
                             digest_of={"profiles": "0" * 64})
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles"], takes=[bogus]))
        if message == "REFUSED-NOTHING":
            return ("a receipt carrying a different digest than the file on disk bought the mint, so "
                    "the attestation certifies a photograph that is not the one being committed -- "
                    "byte identity is the whole content of the field (#302)")
        if "not the digest" not in message:
            return (f"the refusal does not say the digest is what disagreed: {message[:160]!r}")
        # A line the recorder cannot read is a refusal, not a skipped line: a receipt with a hole in
        # it is the empty answer that reads as "nothing was published here", which is the mistake
        # this file names about `newest_commit` and about a shallow clone.
        with open(bogus, "a", encoding="utf-8") as fh:
            fh.write("{not json\n")
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles"], takes=[bogus]))
        if message == "REFUSED-NOTHING" or "cannot be read" not in message:
            done = "accepted" if message == "REFUSED-NOTHING" else "answered with something else"
            return (f"a receipt with an unreadable line in it was {done}: a transcript that "
                    f"half-parses is not evidence, and skipping the line is how a guard goes green "
                    f"on a syntax error: {message[:140]!r}")
        # Valid JSON is not the same as a receipt row. `123` parses, has no `png`, and a reader that
        # skips it reports the same empty set as a run that published nothing -- so the shape has to
        # be refused by its shape, the way a digest with a typo in it is (#213).
        scalar = receipt_file(box, "pages", ["profiles"], head="b" * 40)
        with open(scalar, "a", encoding="utf-8") as fh:
            fh.write("[\"the row is a list\"]\n")
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles"], takes=[scalar]))
        if message == "REFUSED-NOTHING" or "not a receipt row" not in message:
            done = "accepted" if message == "REFUSED-NOTHING" else "answered with something else"
            return (f"a receipt line that is a JSON value rather than a row was {done}: it names no "
                    f"frame, which is an empty answer dressed as a parsed one: {message[:140]!r}")
        return None

    rule("a receipt that does not describe the bytes on disk buys nothing, and a receipt that cannot "
         "be parsed refuses rather than being skipped",
         in_box(a_receipt_for_other_bytes_is_not_an_attestation))

    def a_run_that_predates_the_page_cannot_certify_it(box):
        """D-0055's residual, in the words of its own last paragraph: `--shot lock` typed three
        commits after `lock.py` ran minted the current rev for pixels whose history says otherwise.
        The flag still cannot answer WHEN; the receipt's head can, and it has to be at or after the
        page's newest commit or the run photographed a page that is not this one."""
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        recorded(box, envs=[env])
        moved = _fake_git(rev="b" * 40)
        stale = receipt_file(box, "pages", ["profiles"], head=RECORDED)   # the old commit
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles"], takes=[stale]))
        if message == "REFUSED-NOTHING":
            return ("a receipt from a run standing at the OLD commit bought a date at the new one, "
                    "which is the stale working tree #294's residual names: the run photographed the "
                    "page before it moved, so it cannot certify the page after (#302)")
        if "older page" not in message:
            return (f"the refusal does not say a stale run is what disagreed: {message[:160]!r}")
        # A receipt that names no commit at all certifies no ordering. `cdp.head_commit` answers ""
        # when git cannot; a line with "" in it is honest about the run and useless as a date.
        nohead = receipt_file(box, "pages", ["profiles"], head="")
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["profiles"], takes=[nohead]))
        if message == "REFUSED-NOTHING" or "names no commit" not in message:
            done = "accepted" if message == "REFUSED-NOTHING" else "answered with something else"
            return (f"a receipt naming no commit was {done}: an empty answer means the question was "
                    f"not answered, which is #294's note about an empty `git log`: "
                    f"{message[:140]!r}")
        return None

    rule("a receipt from a run that stood before the page moved cannot certify it, and a receipt "
         "naming no commit cannot either",
         in_box(a_run_that_predates_the_page_cannot_certify_it))

    def a_receipt_from_another_fixture_is_not_the_ones(box):
        """#211's failure mode wearing #302's field: an attestation copied from the wrong fixture's
        run. The driver binding is the same cross-check `check` already runs on `capture.fixture`."""
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "lock")
        _png(box, "lock.png")
        # The frame has to have a history for the arm to fire at all -- a claimed frame with no
        # history is the honest `make capture` shape and is refused nothing, which the rule above
        # already insists on. `_fake_git(rev=...)` answers the page at `b` and the pixels at the
        # commit the manifest was recorded at, which is what "the page moved, the frame did not"
        # looks like to this file.
        wrong = receipt_file(box, "pages", ["lock"], head="b" * 40)
        moved = _fake_git(rev="b" * 40)
        message = refused(lambda: record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env],
                                         shot=["lock"], takes=[wrong]))
        if message == "REFUSED-NOTHING":
            return ("an attestation written by a run of another fixture bought the mint, so the "
                    "frame is certified by conditions and a clock that never produced it (#211's "
                    "cross-check does not cover `taken`)")
        if "another fixture" not in message:
            return f"the refusal does not name the fixture mismatch: {message[:160]!r}"
        return None

    rule("a frame cannot be certified by another fixture's run",
         in_box(a_receipt_from_another_fixture_is_not_the_ones))

    def check_holds_a_committed_attestation_to_it(box):
        """M4's other half. `record` only ever writes a `taken` it verified, so everything the field
        can disagree with afterwards arrives by hand: an edited row, a cherry-pick, a merge. A row
        that CLAIMS an attestation is held to it under every schema -- the schema decides whether the
        absence is a problem, never whether a claim has to be true."""
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        recorded(box, envs=[env])
        rows = {e["png"]: e for e in read_manifest(d)["pages"]}
        good = rows["profiles.png"]
        at = {"at": "2026-02-01T00:00:00Z", "head": RECORDED, "sha256": good["png_sha256"],
              "fixture": "pages"}

        def rewrite(taken):
            doc = read_manifest(d)
            for e in doc["pages"]:
                if e["png"] == "profiles.png":
                    if taken is None:
                        e.pop("taken", None)
                    else:
                        e["taken"] = taken
            with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
                json.dump(doc, fh)
            return check(d, run=_fake_git(), pages=DRIVER)

        clean = rewrite(at)
        if any(p.startswith("profiles.png") for p in clean):
            return f"a true attestation was reported as a problem: {[p for p in clean][:1]}"
        for label, broken, want in (
                ("another frame's digest", {**at, "sha256": "0" * 64}, "did not write these"),
                ("a commit this checkout cannot see", {**at, "head": "f" * 40},
                 "which this checkout cannot see"),
                ("no time at all", {**at, "at": ""}, "says no time"),
                ("a string instead of a block", "published by the driver", "not an object")):
            problems = rewrite(broken)
            if not any(p.startswith("profiles.png") and want in p for p in problems):
                return (f"an attestation with {label} was accepted: {[p for p in problems][:1]} -- "
                        f"a field nothing contradicts is a claim, not a check (#302)")
        # The one ordering the field exists to refuse after the fact: a row dated at a commit the
        # attesting run stood BEFORE. `record` cannot write this pair -- it compares before it writes
        # -- so it arrives by hand, by cherry-pick, or by a merge that took one branch's row and
        # another's block. Here the row is at `b` and the run that vouches for it at `a`.
        doc = read_manifest(d)
        for e in doc["pages"]:
            if e["png"] == "profiles.png":
                e["sources_rev"] = "b" * 40
                e["taken"] = dict(at)
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)
        problems = check(d, run=_fake_git(rev="b" * 40), pages=DRIVER)
        if not any(p.startswith("profiles.png") and "older" in p for p in problems):
            return ("a row dated at the new commit kept an attestation from a run standing at the "
                    f"old one and `check` said nothing: {[p for p in problems][:1]} -- that is "
                    f"D-0055's stale working tree, arriving through the field built to stop it")
        # A /3 promises one on every row; a /2 does not, and saying so is the difference between the
        # two numbers.
        rewrite(None)
        doc = read_manifest(d)
        doc["schema"] = SCHEMA_ATTESTED
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)
        problems = check(d, run=_fake_git(), pages=DRIVER)
        if not any(p.startswith("profiles.png") and "no `taken` block" in p for p in problems):
            return ("a row with no attestation passed under /3, which is the promise the number "
                    f"exists to make: {[p for p in problems][:1]}")
        doc["schema"] = SCHEMA
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)
        if any("no `taken` block" in p for p in check(d, run=_fake_git(), pages=DRIVER)):
            return ("a /2 manifest was refused for carrying no attestation, so re-taking one frame "
                    "of a set would have to upgrade the whole directory's promise (#144's trap)")
        return None

    rule("a committed attestation is held to the bytes and the commit it names, and only /3 promises "
         "one on every row",
         in_box(check_holds_a_committed_attestation_to_it))

    def the_record_tells_the_reader_which_dates_are_attested(box):
        """`all`, not `any`, and the green sentence has to carry the difference: a set re-taken
        through one fixture attests that fixture's frames and knows nothing about the others. This is
        the same `all`-not-`any` reasoning the schema block already states for `capture`, one field
        later, and it fails the same way if it is dropped."""
        import contextlib
        import io
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        recorded(box, envs=[env])                       # /2, nothing attested
        doc = read_manifest(d)
        if doc["schema"] != SCHEMA:
            return (f"a recorded set with no receipt handed over was written as {doc['schema']}, "
                    f"wanting {SCHEMA}: an attestation nobody was offered cannot be promised")
        if "no run has said it published" not in summary(doc):
            return (f"the green sentence hides that no run attests any of these frames: "
                    f"{summary(doc)[:150]!r}")
        # One frame of five attested, the page moved: the row gains its block, the file stays /2. A
        # number the manifest cannot keep is worse than a smaller number it can, and dropping to /1
        # would delete the conditions promise the other four rows are entitled to.
        moved = _fake_git(rev="b" * 40)
        one = receipt_file(box, "pages", ["profiles"], head="b" * 40, at="2026-02-01T00:00:00Z")
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=moved, now="2026-02-01T00:00:00Z", envs=[env], shot=["profiles"],
                   takes=[one])
        doc = read_manifest(d)
        if doc["schema"] != SCHEMA:
            return (f"a set with attestation on one frame of five was written as {doc['schema']}: "
                    "either it promises what it cannot show or it loses the promise it can keep")
        rows = {e["png"]: e for e in doc["pages"]}
        if not rows["profiles.png"].get("taken"):
            return "the attested row lost its block"
        # Every frame attested: the number goes up, and the green sentence says so instead of hiding.
        all_of_them = receipt_file(box, "pages", ["dashboard", "users", "profiles", "audit",
                                                  "settings"], head="b" * 40,
                                   at="2026-02-02T00:00:00Z")
        with contextlib.redirect_stderr(io.StringIO()):
            record(d, run=moved, now="2026-02-02T00:00:00Z", envs=[env],
                   shot=["dashboard", "users", "profiles", "audit", "settings"],
                   takes=[all_of_them])
        doc = read_manifest(d)
        if doc["schema"] != SCHEMA_ATTESTED:
            return (f"a set where every frame is attested was written as {doc['schema']}, wanting "
                    f"{SCHEMA_ATTESTED}")
        line = summary(doc)
        if "no run has said it published" in line:
            return f"the clause never cleared once every frame was attested: {line[:150]!r}"
        if "stating the run that published" not in line:
            return f"the green sentence does not say the frames are attested: {line[:150]!r}"
        # The attestation travels with the rev it certifies. A frame carried forward after this record
        # keeps the block or loses the date -- a row that promises proof it does not have is the same
        # lie as a row with no proof and no promise, one step further from whoever reads it.
        carried = refused(lambda: record(d, run=moved, now="2026-02-03T00:00:00Z", envs=[env]))
        if carried != "REFUSED-NOTHING":
            return f"a bare carry of an attested set was refused: {str(carried)[:140]!r}"
        rows = {e["png"]: e for e in read_manifest(d)["pages"]}
        lost = sorted(p for p, e in rows.items() if bool(e.get("sources_rev")) != bool(e.get("taken")))
        if lost:
            return (f"carrying a row split its date from its proof: {lost} have one without the "
                    f"other (#302)")
        if read_manifest(d)["schema"] != SCHEMA_ATTESTED:
            return "the carried set lost the /3 promise it had earned, which is a downgrade nobody asked for"
        return None

    rule("the manifest says which dates a run attests, promises them only when every row has one, "
         "and carries an attestation with the rev it certifies",
         in_box(the_record_tells_the_reader_which_dates_are_attested))

    def an_inherited_mint_is_said_not_swallowed(box):
        """The carry is honest about the bytes and inherits a date nobody measured. `7e65d3b` proved
        the case is the normal one, not the edge: seven of nine rows were carried FROM a mint, and
        the re-take #302 measured could not repair it. So it is said, every time, until the set is
        re-taken."""
        import contextlib
        import io
        d = os.path.join(box, "docs", "screenshots", "360")
        env = env_file(box, "pages")
        recorded(box, envs=[env])
        # The state `7e65d3b` left the committed file in: every row dated at the page's newest commit,
        # the photographs at an older one, nothing behind the dates. `record` cannot write that any
        # more -- the rule above is about it refusing to -- so the specimen is built the way the real
        # one was built, by the hand of whoever ran the command before this fix existed.
        doc = read_manifest(d)
        for e in doc["pages"]:
            e["sources_rev"] = "b" * 40
        with open(os.path.join(d, MANIFEST), "w", encoding="utf-8") as fh:
            json.dump(doc, fh)
        _png(box, "profiles.png", body=b"re-taken under the moved page")
        receipt = receipt_file(box, "pages", ["profiles"], head="b" * 40,
                               at="2026-01-02T00:00:00Z")
        stream = io.StringIO()
        with contextlib.redirect_stderr(stream):
            record(d, run=_fake_git(rev="b" * 40), now="2026-01-02T00:00:00Z", envs=[env],
                   shot=["profiles"], takes=[receipt])
        said = stream.getvalue()
        if "minted, not measured" not in said:
            return (f"four frames carried a `sources_rev` newer than their own pixels and the record "
                    f"said nothing: {said[:160]!r} -- the field's own promise is that a reader can "
                    f"ask that commit what the frame was rendered from (#302)")
        if "audit.png" not in said:
            return f"the note does not name the frames it is about: {said[:160]!r}"
        after = {e["png"]: e for e in read_manifest(d)["pages"]}
        if not after["audit.png"].get("carried_from"):
            return "the note was paid for by dropping the carry, which is the provenance #222 added"
        return None

    rule("a carried rev newer than the frame's own pixels is said out loud, not inherited silently",
         in_box(an_inherited_mint_is_said_not_swallowed))

    EXPECTED = 51
    if len(ran) != EXPECTED:
        bad.append(f"expected {EXPECTED} rules, ran {len(ran)} -- one was deleted, or never "
                   f"reached (a `return` in self_test() skips everything below it)")
    if bad:
        print("capture manifest self-test FAILED:")
        for p in bad:
            print(f"  {p}")
        return 1
    print(f"capture manifest self-test: {len(ran)} rules hold (no browser, no git, no writes "
          f"outside a temp box)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
