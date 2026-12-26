# shellcheck shell=bash

# Runs swaylock in the foreground, prints a line once the screen is locked and
# unlocks it when a finger matches
supervise() {
	local pid ready verify

	# fd 3 carries the ready line, so --help and --version still reach the terminal
	coproc LOCK { exec -a swaylock "$SWAYLOCK" --ready-fd 3 "$@" 3>&1 1>&2; }
	pid=$LOCK_PID
	exec {ready}<&"${LOCK[0]}"

	# before this line swaylock has no SIGUSR1 handler and the signal would kill it
	if ! read -r -u "$ready"; then
		wait "$pid"
		return
	fi
	echo locked

	while kill -0 "$pid" 2>/dev/null; do
		fprintd-verify >/dev/null 2>&1 &
		verify=$!
		wait -n "$pid" "$verify" || true

		if ! kill -0 "$pid" 2>/dev/null; then
			kill "$verify" 2>/dev/null || true
			break
		fi
		if wait "$verify"; then
			kill -USR1 "$pid"
			break
		fi
		# the reader times out, or is busy with another prompt
		sleep 1
	done

	wait "$pid"
}

daemonize=false
args=()
for arg in "$@"; do
	case $arg in
	-f | --daemonize) daemonize=true ;;
	*) args+=("$arg") ;;
	esac
done

if $daemonize; then
	# swayidle suspends as soon as this returns, so wait for the lock first
	exec {locked}< <(
		trap '' HUP
		supervise "${args[@]}"
	)
	read -r -u "$locked"
else
	supervise "${args[@]}" >/dev/null
fi
