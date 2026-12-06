#!/usr/bin/env bash
# Moves main to upstream/main and rebases the fork branch onto it, then runs the tests.
cd "$(dirname "$0")/.."
source ./script/setup.sh

branch=alberto
push=0
test=1
while test $# -gt 0; do
	case $1 in
		--push) push=1; shift ;;
		--no-test) test=0; shift ;;
		*) echo "Unknown option $1" > /dev/stderr; exit 1 ;;
	esac
done

if test -n "$(git status --porcelain)"; then
	echo "The working tree has uncommitted changes. Commit or stash them first." > /dev/stderr
	exit 1
fi
if test "$(git branch --show-current)" != "$branch"; then
	echo "Switch to the '$branch' branch first." > /dev/stderr
	exit 1
fi

git fetch --tags upstream
git fetch origin

old_base=$(git merge-base HEAD upstream/main)
git branch -f main upstream/main

if test "$old_base" = "$(git rev-parse upstream/main)"; then
	echo "Already on top of upstream/main ($(git rev-parse --short upstream/main))."
else
	echo "New upstream commits:"
	git log --oneline "$old_base..upstream/main"
	if ! git rebase upstream/main; then
		echo > /dev/stderr
		echo "The rebase stopped on a conflict. Resolve it, run 'git rebase --continue'," > /dev/stderr
		echo "then run this script again to test. Recorded resolutions are reused through rerere." > /dev/stderr
		exit 1
	fi
fi

if test $test = 1; then
	./test.sh
fi

if test $push = 1; then
	git push origin main
	git push --force-with-lease origin "$branch"
fi
