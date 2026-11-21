# shellcheck shell=bash
# shellcheck disable=SC2016,SC2034,SC2154,SC2317
# every predicate below is reached only through the dpn_leg calls at the bottom
# (SC2317 is disabled at the top of this file: shellcheck cannot see a sourced caller)
#
# ------------------------------------------------------------------ #464/#381: the collision the layout turns LOUD
#
# #381 renamed entries into files to convert the decision-log collision from a silent duplicate
# heading into a git add/add conflict. That claim was made about `git mv`; #464 extends the pair
# -- allocator and provenance -- and this file holds the claim itself under test, both
# polarities, because a prevention nobody can reproduce in either direction is a story:
#
#   filed:   two branches claim H-0009 under the SAME FILENAME -> the merge REFUSES, naming the
#            file. Loud, at merge time, with the id inside the path.
#   monolith: two branches append the SAME heading to ONE FILE -> the merge CLEANs and the log
#            ships two `## H-0009` entries. Silent -- the disease the layout exists to cure.
#
# The allocator's pair union (464-allocator-filed.sh) is what keeps the loud case hypothetical;
# this file pins what the two shapes cost WHEN it is not there -- two units, two repos, one
# origin, both hands off the allocator, exactly how #381 was measured.
la_dir=$work/la
la_mk_unit() { # <name> -> a clone of $la_dir/origin on its own branch
	git clone -q "$la_dir/origin.git" "$la_dir/$1" >/dev/null 2>&1 || return 1
	git -C "$la_dir/$1" config user.email fixture@invalid || return 1
	git -C "$la_dir/$1" config user.name fixture || return 1
}
if ! (
	set -eu
	mkdir -p "$la_dir"
	git init -q --bare --initial-branch=main "$la_dir/origin.git"
	git --git-dir="$la_dir/origin.git" config user.email fixture@invalid
	git --git-dir="$la_dir/origin.git" config user.name fixture
	git clone -q "$la_dir/origin.git" "$la_dir/seed" >/dev/null 2>&1
	git -C "$la_dir/seed" config user.email fixture@invalid
	git -C "$la_dir/seed" config user.name fixture
	mkdir -p "$la_dir/seed/factory"
	printf '# Decisions\n## D-0001 · trunk\nbody\n' >"$la_dir/seed/DECISIONS.md"
	printf '# Harness decisions\n## H-0001 · trunk\nbody\n' >"$la_dir/seed/factory/DECISIONS.md"
	git -C "$la_dir/seed" add -A
	git -C "$la_dir/seed" commit -qm 'fixture trunk: both decision logs'
	git -C "$la_dir/seed" push -q origin main
) then
	pos_say 'the add/add fixture origin could not be built; the contrast legs below merge nothing'
fi

# The filed polarity: one id, two branches, same filename -- and git is the referee.
la_filed_conflicts() {
	la_mk_unit la-a || return 1
	la_mk_unit la-b || return 1
	(
		set -eu
		git -C "$la_dir/la-a" checkout -qb la-alpha
		mkdir -p "$la_dir/la-a/factory/DECISIONS"
		printf '## H-0009 · alpha claims the id\nalpha body\n' >"$la_dir/la-a/factory/DECISIONS/H-0009.md"
		git -C "$la_dir/la-a" add -A
		git -C "$la_dir/la-a" commit -qm 'alpha: filed entry H-0009'
		git -C "$la_dir/la-a" push -q origin la-alpha
		git -C "$la_dir/la-b" checkout -qb la-beta
		mkdir -p "$la_dir/la-b/factory/DECISIONS"
		printf '## H-0009 · beta claims the same id\nbeta body\n' >"$la_dir/la-b/factory/DECISIONS/H-0009.md"
		git -C "$la_dir/la-b" add -A
		git -C "$la_dir/la-b" commit -qm 'beta: filed entry H-0009'
		git -C "$la_dir/la-b" push -q origin la-beta
	) || {
		printf '            the two filed claims could not reach origin.\n' >&2
		return 1
	}
	local out rc=0
	# merge-tree asks the repo it runs in to resolve both sides; la-beta lives in la-a only as
	# a remote-tracking ref, and only once la-a has fetched the push.
	git -C "$la_dir/la-a" fetch -q origin || return 1
	out=$(git -C "$la_dir/la-a" merge-tree --write-tree la-alpha origin/la-beta 2>&1) || rc=$?
	[ "$rc" -ne 0 ] || {
		printf '            two branches claimed one FILED id and merge-tree EXITED 0:\n' >&2
		printf '            %s\n' "${out:0:200}" >&2
		printf '            the add/add alarm #381 was written for is the layout whole\n' >&2
		printf '            defence; if the same filename merges clean, per-entry files buy\n' >&2
		printf '            nothing and #464 is extending a layout that does not do its job.\n' >&2
		return 1
	}
	printf '%s' "$out" | grep -qF -- 'factory/DECISIONS/H-0009.md' || {
		printf '            the merge refused, but not naming the filed entry; it said:\n' >&2
		printf '              %s\n' "${out:0:400}" >&2
		printf '            an alarm that does not name the id saves nobody a bisect.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'one filed id on two branches: the merge refuses' 'non-zero merge-tree naming factory/DECISIONS/H-0009.md' \
	la_filed_conflicts

# The monolith polarity, on the same origin: the same collision, the SAME two claims, and git
# says nothing -- which is precisely why the layout exists and why #464 must not leave any part
# of the machinery reading only this file. The leg asserts the SILENCE; if git ever grows a
# content referee, this leg reddens and asks the question on purpose.
la_mono_silent() {
	la_mk_unit la-c || return 1
	la_mk_unit la-d || return 1
	(
		set -eu
		git -C "$la_dir/la-c" checkout -qb la-gamma
		printf '## H-0009 · gamma claims the id\ngamma body\n' >>"$la_dir/la-c/factory/DECISIONS.md"
		git -C "$la_dir/la-c" add -A
		git -C "$la_dir/la-c" commit -qm 'gamma: appended H-0009'
		git -C "$la_dir/la-c" push -q origin la-gamma
		git -C "$la_dir/la-d" checkout -qb la-delta
		printf '## H-0009 · delta claims the same id\ndelta body\n' >>"$la_dir/la-d/factory/DECISIONS.md"
		git -C "$la_dir/la-d" add -A
		git -C "$la_dir/la-d" commit -qm 'delta: appended H-0009'
		git -C "$la_dir/la-d" push -q origin la-delta
	) || {
		printf '            the two monolith claims could not reach origin.\n' >&2
		return 1
	}
	local out tree rc=0
	git -C "$la_dir/la-c" fetch -q origin || return 1
	out=$(git -C "$la_dir/la-c" merge-tree --write-tree la-gamma origin/la-delta 2>&1) || rc=$?
	[ "$rc" -eq 0 ] || {
		printf '            two appends of one heading to one file now CONFLICT:\n' >&2
		printf '              %s\n' "${out:0:300}" >&2
		printf '            the control that proves the filed alarm means something just grew\n' >&2
		printf '            a referee of its own -- re-read the claim above and re-aim this leg.\n' >&2
		return 1
	}
	tree=$out
	git -C "$la_dir/la-c" show "$tree:factory/DECISIONS.md" |
		grep -c '^## H-0009' | grep -qx 2 || {
		printf '            the merged monolith does not hold TWO `## H-0009` headings -- the\n' >&2
		printf '            silent duplicate this control pins is what the layout trades away;\n' >&2
		printf '            if the merge now folds them, the contrast is gone and this file\n' >&2
		printf '            overstates it.\n' >&2
		return 1
	}
	return 0
}
dpn_leg 'one heading on two branches: the monolith merges silent' 'clean merge-tree whose log holds the id twice' \
	la_mono_silent
