#!/usr/bin/env bash

diff=$(git diff --cached)
[[ -n $diff ]] || diff=$(git diff HEAD)
if [[ -z $diff ]]; then
	echo "no changes to describe" >&2
	exit 1
fi

{
	echo "Recent subjects:"
	git log -10 --format=%s
	echo
	echo "Status:"
	git status --short
	echo
	echo "Diff:"
	head -c 100000 <<<"$diff"
} | claude -p --model haiku --tools "" --no-session-persistence \
	--system-prompt "You write git commit messages. Reply with the commit message only: no preamble, no code fences, no trailers. Match the style of the recent subjects. Keep the subject under 72 characters and add a body only when the change needs explaining." |
	tee /dev/stderr | wl-copy --trim-newline
