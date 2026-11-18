#!/usr/bin/env bash
# shellcheck shell=bash disable=SC2016
# retention-census-mutants.sh -- the falsification harness behind the claim that
# factory/retention-census.sh --self-test bites, rather than merely passing.
#
# Every guard in a self-test is a claim of the form "if this expression were wrong, this leg would go
# red". That claim is not testable by running the self-test: a green run is exactly what a suite of
# assertions that cannot fail produces. So each mutant below edits ONE expression out of the shipped
# source and re-runs the self-test against the copy. The control must be green and every mutant must be
# red, or the mutant names a guard that does not exist. `H-0249` ships this harness in the repository
# rather than describing it in a pull request for the reason #334 was filed: a claim about a test nobody
# can re-run is prose.
#
# The no-op guard is load-bearing, and it is here because of two measured slips of mine rather than in
# theory: two mutants in the first battery changed nothing at all -- an anchor that replaced itself, and
# an insertion that left the value it claimed to overwrite in place -- and both reported "caught" while
# the file under test was the unmutated original. A mutant byte-identical to the source is therefore a
# FAILURE of this harness, never a pass; and the applier refuses any pattern that does not match the
# source exactly once, so a drifted pattern is reported as this harness's own defect, not as a caught
# mutant.
#
# Where the mutants live is a safety decision, not cosmetics. The census resolves its own directory to
# find `common.sh` and `../Makefile`, so a mutant has to sit in `factory/` beside the real files or it
# fails for want of a tree instead of for want of a guard -- and a copied tree goes worse than that:
# sourcing `common.sh` outside a git repository kills the census at its line 68 with git's exit 128, and
# a control that *dies* rather than disagrees makes every "caught" beneath it an artefact. So mutants are
# written here as a dot-file with its own name, which means the shipped `retention-census.sh` is never
# overwritten and an interrupted run leaves litter, not a broken tool.
#
# Cost: one `--self-test` per mutant at ~0.5 s each; the measured total is printed in the verdict line.
set -uo pipefail

_here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
_src=$_here/retention-census.sh
_tmp=
_mut=
fails=0
survived=''
noops=''

cleanup() {
	[ -n "$_tmp" ] && rm -rf -- "$_tmp"
	# The mutant is its own file, so nothing here has to restore a tool it clobbered; it only has to not
	# leave litter in a tree the next tick reads with `git status`. If even that fails, say so out loud:
	# a stray `factory/.retention-census-mutant.*` should be announced, not discovered.
	if [ -n "${_mut:-}" ] && [ -e "$_mut" ] && ! rm -f -- "$_mut"; then
		printf 'retention-census-mutants: LEFT BEHIND %s, remove it by hand\n' "$_mut" >&2
	fi
}
trap cleanup EXIT HUP INT TERM

rc_usage() {
	printf '%s\n' \
		'usage: factory/retention-census-mutants.sh' \
		'' \
		'Runs factory/retention-census.sh --self-test once on the shipped file and once on each mutant' \
		'of it. Exits 0 only when the control is green, every mutant is caught, and no mutant turned out' \
		'to change nothing.'
}

# The battery, one NUL-terminated triple per mutant: name, the exact text to replace, the replacement.
# NUL-delimited rather than line-delimited on purpose -- the `stray-warning-on-stderr` mutant inserts a
# newline, and the first version of this file carried its records on one line each with tabs between
# fields. That encoding split that mutant into two phantom records, the orphaned fragment then matched
# the source 41285 times, and the run reported 19 defects for 18 real mutants. A format that cannot hold
# its own data is the bug class, so the format changed rather than the mutant being dropped.
rc_mutants() {
	printf '%s\0%s\0%s\0' \
		'row-E-truncation' 'if (int(a) > n)' 'if (int(a) >= n)' \
		'row-C-day-whole' '(cmp == "le" && k <= c)' '(cmp == "le" && k < c)' \
		'row-D-day-refused' '(cmp == "lt" && k < c)' '(cmp == "lt" && k <= c)' \
		'glob-admits-everything' "RC_GLOB='2*T*Z.*.log'" "RC_GLOB='*'" \
		'evict-mtime-sorts-by-name' "(mtime) key='3,3n' ;;" "(mtime) key='1,1' ;;" \
		'quiet-line-renamed' "printf '\\nquiet:   every reading is zero." "printf '\\nquietX:  every reading is zero." \
		'pinned-line-renamed' "printf 'pinned:  E is GNU" "printf 'pinnedX: E is GNU" \
		'zone-line-renamed' "printf 'zone:    one stamp," "printf 'zoneX:   one stamp," \
		'differ-line-renamed' "printf '\\ndiffer:  %s transcripts" "printf '\\ndifferX: %s transcripts" \
		'empty-dir-exits-zero' 'rc_refuse 3 "PRECONDITION-FAILED' 'rc_refuse 0 "PRECONDITION-FAILED' \
		'no-number-invents-a-bound' "('') rc_refuse 2 \"no number to price:" "('') : \"no number to price:" \
		'stray-warning-on-stderr' '	local spread' $'	local spread\n\tprintf %s >&2 "warning: not from the census"' \
		'xtrace-guard-never-fires' '		*[xX]*)' '		*no-shell-writes-this-flag*)' \
		'xtrace-refusal-silenced' "printf '%s\\n' \"retention-census.sh: --self-test refuses to run under xtrace" ": \"retention-census.sh: --self-test refuses to run under xtrace" \
		'pin-comparison-neutered' 'if [ "$n" != "$expect" ]; then' 'if [ "$n" -lt 0 ]; then' \
		'total-line-wrong-field' '/transcripts,/ { print $1, $3; exit }' '/transcripts,/ { print $1, $2; exit }' \
		'planted-total-drifts' 'rc_touch "$d/20260108T150000Z.issue:c6.log" 600' 'rc_touch "$d/20260108T150000Z.issue:c6.log" 610' \
		'spread-counts-positions' 'if (!seen[$i]++) n++' 'n++' \
		'row-F-zone-dropped' 'TZ="$tz" find "$dir" -maxdepth 1' 'find "$dir" -maxdepth 1'
}

# Apply one mutation, or explain why it could not be applied. The pattern and the replacement travel by
# environment so a tab, a quote or a newline inside either survives the trip without quoting games.
rc_mutate() { # <out path> <old> <new> -> 0 applied, 3 the pattern is not a unique match
	RC_MUT_OLD=$2 RC_MUT_NEW=$3 python3 - "$_src" "$1" <<'PY'
import os, sys
src, dst = sys.argv[1], sys.argv[2]
old, new = os.environ['RC_MUT_OLD'], os.environ['RC_MUT_NEW']
text = open(src).read()
n = text.count(old)
if n != 1:
    sys.stderr.write('the source matches this pattern %d time(s), expected exactly 1\n' % n)
    raise SystemExit(3)
open(dst, 'w').write(text.replace(old, new))
PY
}

rc_run_self_test() { # <script> <tmp dir> -> 0 green, non-zero red; output kept in <tmp>/out
	bash "$1" --self-test >"$2/out" 2>&1
}

if [ $# -gt 0 ]; then
	case "$1" in
	(-h | --help) rc_usage; exit 0 ;;
	(*) printf 'retention-census-mutants.sh: unrecognised argument %s. --help is the whole surface.\n' "$1" >&2; exit 2 ;;
	esac
fi

[ -f "$_src" ] || { printf 'retention-census-mutants.sh: no %s, so there is nothing to mutate.\n' "$_src" >&2; exit 1; }

_tmp=$(mktemp -d "${TMPDIR:-/tmp}/retention-census-mutants.XXXXXX") || exit 1
_mut=$(mktemp -- "$_here/.retention-census-mutant.XXXXXX.sh") || exit 1

# The control: the shipped file in its own tree, green. Everything below is read against this line -- if
# the control is red the tree is broken, so the run stops rather than reporting a score it cannot ground.
start=$(date +%s)
if ! rc_run_self_test "$_src" "$_tmp"; then
	printf 'retention-census-mutants: the CONTROL is red, so nothing below this line means anything:\n' >&2
	sed 's/^/    /' "$_tmp/out" >&2
	exit 1
fi
printf 'control: %s --self-test is green\n' "$_src"

total=0
while IFS= read -r -d '' name && IFS= read -r -d '' old && IFS= read -r -d '' new; do
	[ -n "$name" ] || continue
	total=$((total + 1))
	if ! rc_mutate "$_mut" "$old" "$new"; then
		printf 'DEFECT    %-27s this mutant does not apply cleanly, so it tests nothing\n' "$name" >&2
		fails=$((fails + 1))
		continue
	fi
	if cmp -s "$_src" "$_mut"; then
		printf 'NO-OP     %-27s the mutant is byte-identical to the source\n' "$name" >&2
		noops="$noops $name"
		fails=$((fails + 1))
		continue
	fi
	if rc_run_self_test "$_mut" "$_tmp"; then
		printf 'SURVIVED  %-27s the self-test stayed green with this guard broken\n' "$name" >&2
		survived="$survived $name"
		fails=$((fails + 1))
		continue
	fi
	# The 2>/dev/null is not cosmetic: a truncated mutant makes cmp write "EOF ... after byte N" to
	# stderr, all nineteen did it, and that complaint -- not the verdict -- was this step's entire output
	# inside `make verify`. The count itself comes from the lines cmp prints on stdout.
	printf 'caught    %-27s (%s byte(s) differ from the source)\n' "$name" \
		"$(cmp -l "$_src" "$_mut" 2>/dev/null | wc -l | tr -d '[:space:]')"
done < <(rc_mutants)

elapsed=$(( $(date +%s) - start ))
if [ "$fails" -gt 0 ]; then
	printf '\nretention-census-mutants: FAILED -- %s of %s mutant(s) not caught' "$fails" "$total"
	[ -n "$survived" ] && printf ', surviving in:%s' "$survived"
	[ -n "$noops" ] && printf ', no-ops:%s' "$noops"
	printf ' (%ss)\n' "$elapsed"
	exit 1
fi
[ "$total" -gt 0 ] || { printf 'retention-census-mutants: the battery is empty, which is not a pass.\n' >&2; exit 1; }
printf '\nretention-census-mutants: %s mutants, %s caught, control green, no no-ops (%ss)\n' \
	"$total" "$total" "$elapsed"
