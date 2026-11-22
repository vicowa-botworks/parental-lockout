# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034,SC2154
# 506-refname-taken-set.sh -- the ref face of a filed log claims by NAME, and reads no blob (#506).
#
# #505 shipped the sibling-blindness repair as a per-entry `git show` on every ref's filed copies,
# and its own review measured what that costs: 6.7 s -> 10.6 s on a 1372-ref clone from the
# ls-tree alone, one more process spawn per entry per ref per answer -- unbounded once phase 3
# files hundreds of entries onto the trunk every ref descends from. The repair #506 makes is to
# read the NAME on refs and no content: EMITS names the file to create, the gate refuses filename
# != heading (`layout_problems`), so the basename is the claim -- and it survives the exact case
# the content read had nothing to find in, an entry filed as a name with no heading inside.
#
# The polarities, with the house falsifier:
#   (a) a filed NAME HIGHER than every heading anywhere, on a ref, moves the ceiling to name+1 --
#       while the file's own heading decoys the OLD content read downward. The answer can only be
#       name+1 if the name was read;
#   (b) an EMPTY filed file on a ref still claims: the content read found nothing there and the
#       name read must not;
#   (c) the shape rule behind the speed rule: the dir arm of face_ref contains no blob read at all
#       -- no `git show`, no `cat-file` -- because the cost #506 prices IS the blob read;
#   (control) the same fixtures against the per-entry content read (planted back) answer the OLD
#       lower numbers, so (a)/(b) measure the name read and not the fixture.
rn_work=$work/rn506
rn_err=$rn_work/last-stderr

rn_say() { printf '            %s\n' "$1" >&2; }

# rn_run <repo> <unit> -- the allocator's stdout for the harness log, this leg's own attribution
# (#425's strip), stderr captured.
# shellcheck disable=SC2317  # reached from the legs below
rn_run() {
	( cd -- "$1" && env -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH \
		FACTORY_LOG="$rn_work/log" FACTORY_TICK_UNIT="$2" \
		bash "$dpn_alloc" factory/DECISIONS.md ) 2>"$rn_err"
}

# Fixture: dpn_bare's shape (both monoliths on `main`, no remote), plus a sibling branch that
# survives as a ref here -- the shape #442 priced -- carrying ONE filed file whose NAME says
# H-0042 and whose CONTENT says H-0001. Names and headings are made to disagree on purpose:
# whichever number the answer carries names which face was read. The name read also refuses the
# two shapes that are not claims: `notes.md` (no id) and `H-042.md` (wrong digit count) -- and
# the fixture carries both decoys, so an answer of H-0043 says they were refused too.
rn_repo=$rn_work/repo
rn_build() { # <repo> -- dpn_bare's shape plus the filed sibling branch (see above)
	local repo=$1
	mkdir -p -- "$rn_work" || return 1
	dpn_bare "$repo" || return 1
	(
		cd -- "$repo" || exit 1
		git checkout -qb filed-sib || exit 1
		mkdir -p factory/DECISIONS || exit 1
		printf '## H-0001 · decoy heading under a higher name\n' >factory/DECISIONS/H-0042.md || exit 1
		printf 'prose, no heading at all\n' >factory/DECISIONS/notes.md || exit 1
		printf '## H-0099 · wrong-digit name\n' >factory/DECISIONS/H-042.md || exit 1
		git add -A && git commit -qm 'filed sibling: name says H-0042, heading says H-0001' || exit 1
		git checkout -q main
	) || return 1
}
rn_answer=''
rn_shipped() {
	rn_build "$rn_repo" || return 1
	rn_answer=$(rn_run "$rn_repo" unclaimed:rn1) || {
		rn_say 'the allocator refused the read; its stderr:'
		sed 's/^/              /' "$rn_err" >&2
		return 1
	}
	[ "$rn_answer" = H-0043 ] || {
		rn_say "the answer was $rn_answer, not H-0043: the filed NAME H-0042 on ref filed-sib"
		rn_say 'is a claim on that id whether or not any file carries its heading'
		return 1
	}
}
dpn_leg 'a filed name above every heading claims' \
	'the ceiling steps to the name, not the decoy heading inside it' rn_shipped

# (control) The same fixture against the per-entry content read #506 replaces: the decoy heading
# is the only thing that arm can find on the sibling (the names are unread, the prose files carry
# no heading), so the answer must fall back to H-0002. If the mutant answered H-0043 too, leg (a)
# would be measuring the fixture rather than the read.
rn_ctl_content() {
	local m=$rn_work/mutant-content.sh got
	dpn_mut "$dpn_alloc" 'printf '"'"'R ## %s\n'"'"' "${base%.md}"' \
		'[DH]-[0-9][0-9][0-9][0-9]) git -C "$root" show "${ref}^{commit}:$p" 2>/dev/null | grep -m1 -E "^## [DH]-[0-9][0-9][0-9][0-9]" || true ;;' \
		"$m" || return 1
	rn_build "$rn_work/repo2" || return 1
	got=$( ( cd -- "$rn_work/repo2" && env -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH \
		FACTORY_LOG="$rn_work/log2" FACTORY_TICK_UNIT=unclaimed:rn2 \
		bash "$m" factory/DECISIONS.md ) 2>"$rn_err" ) || {
		rn_say 'the content-read mutant refused the read; its stderr:'
		sed 's/^/              /' "$rn_err" >&2
		return 1
	}
	[ "$got" = H-0002 ] || {
		rn_say "the content-read mutant answered $got, not H-0002: with the names unread, the"
		rn_say 'decoy heading H-0001 is the whole taken-set, so anything else means the'
		rn_say 'mutant landed nowhere and leg (a) proves nothing about which face is read'
		return 1
	}
}
dpn_leg 'control: the content read answers the old number' \
	'the decoy heading ceilings it at H-0002 where the name says H-0043' rn_ctl_content

# (b) The shape the content read was blind to by construction: an entry filed as an EMPTY file --
# a unit that ran EMITS, created the file, and died before writing the entry. A heading read has
# nothing to find; the name is the whole claim. Same fixture shape, different file.
rn_empty() {
	local e_repo=$rn_work/empty-repo got
	dpn_bare "$e_repo" || return 1
	(
		cd -- "$e_repo" || exit 1
		git checkout -qb filed-empty || exit 1
		mkdir -p factory/DECISIONS || exit 1
		: >factory/DECISIONS/H-0050.md || exit 1
		git add -A && git commit -qm 'filed empty entry: a name with no heading at all' || exit 1
		git checkout -q main
	) || return 1
	got=$(cd -- "$e_repo" && env -u FACTORY_TICK_UNIT -u FACTORY_TICK_BRANCH \
		FACTORY_LOG="$rn_work/log3" FACTORY_TICK_UNIT=unclaimed:rn3 \
		bash "$dpn_alloc" factory/DECISIONS.md 2>"$rn_err") || {
		rn_say 'the allocator refused the read; its stderr:'
		sed 's/^/              /' "$rn_err" >&2
		return 1
	}
	[ "$got" = H-0051 ] || {
		rn_say "an empty filed H-0050.md on a ref yielded $got, not H-0051: a unit that ran"
		rn_say 'EMITS and died holding the pen still claims the id EMITS named'
		return 1
	}
}
dpn_leg 'an empty filed file on a ref still claims' \
	'the name is the claim; a heading read had nothing to find' rn_empty

# (c) The shape rule behind the speed rule: #506 prices the blob read itself -- one spawn per
# entry per ref per answer -- so the dir arm must not contain one. This reads the SHIPPED bytes,
# not a run: a leg that timed the box would go red on a busy supervisor, and the cost is a
# property of the code. The arm is the text from the `dir` test to the `else` that leaves it.
rn_dir_arm() {
	sed -n '/^face_ref()/,/^}/p' "$dpn_alloc" |
		awk '/= dir \]; then/,/^\telse$/'
}
rn_shape() {
	local arm
	arm=$(rn_dir_arm)
	[ -n "$arm" ] || { rn_say 'the dir arm of face_ref could not be located, so nothing below is a fact'; return 1; }
	if printf '%s\n' "$arm" | grep -Eq 'git [^|;]*(show|cat-file)'; then
		rn_say 'the dir arm reads blob CONTENT again -- the spawn-per-entry-per-ref-per-answer'
		rn_say 'cost #506 priced, planted back into the shipped file:'
		printf '%s\n' "$arm" | grep -En 'git [^|;]*(show|cat-file)' | sed 's/^/              /' >&2
		return 1
	fi
	printf '%s\n' "$arm" | grep -qF 'ls-tree' || {
		rn_say 'the dir arm no longer lists the ref tree, so where do the names come from?'
		return 1
	}
}
dpn_leg 'the dir arm lists names and reads no blob' \
	'no git show or cat-file between the dir test and the else' rn_shape

# (control) Plant the content read back into the arm and the SHAPE leg must go red on it -- the
# proof that rn_shape inspects the mechanism rather than passing on whatever the file happens to
# contain. The plant keeps the script parseable (dpn_mut checks), so the refusal is the shape.
rn_ctl_shape() {
	local m=$rn_work/mutant-shape.sh arm
	dpn_mut "$dpn_alloc" 'printf '"'"'R ## %s\n'"'"' "${base%.md}"' \
		'[DH]-[0-9][0-9][0-9][0-9]) git -C "$root" show "${ref}^{commit}:$p" 2>/dev/null | grep -m1 -E "^## [DH]-[0-9][0-9][0-9][0-9]" || true ;;' \
		"$m" || return 1
	arm=$(sed -n '/^face_ref()/,/^}/p' "$m" | awk '/= dir \]; then/,/^\telse$/')
	printf '%s\n' "$arm" | grep -Eq 'git [^|;]*(show|cat-file)' || {
		rn_say 'the planted content read is INVISIBLE to the shape grep -- the leg would pass'
		rn_say 'the blob read back in, which is the exact regression it exists to refuse'
		return 1
	}
}
dpn_leg 'control: the shape grep catches the blob read' \
	'the planted arm goes red, so leg (c) is a gate not a comment' rn_ctl_shape
