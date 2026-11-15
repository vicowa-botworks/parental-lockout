#!/bin/bash
# Fixture repos for the two mirror shapes the review names. One conflicted path,
# no staged non-conflicted path, no untracked file, no unrelated edit.
set -e
P=$1
mk_repo() { # mk_repo <dir>
	local r=$1
	mkdir -p "$r"
	git init -q "$r"
	git -C "$r" config user.email selftest@example.invalid
	git -C "$r" config user.name selftest
	git -C "$r" config commit.gpgsign false
	printf 'base\n' >"$r/k.txt"
	git -C "$r" add -A
	git -C "$r" commit -qm base
	git -C "$r" branch -m main 2>/dev/null || git -C "$r" branch -m
	git -C "$r" checkout -qb side
	printf 'SIDE\n' >"$r/k.txt"
	git -C "$r" commit -qam side
	git -C "$r" checkout -q main
	printf 'MAIN\n' >"$r/k.txt"
	git -C "$r" commit -qam main
}
rm -rf "$P/repoP" "$P/repoZ"
mk_repo "$P/repoP"
mk_repo "$P/repoZ"
