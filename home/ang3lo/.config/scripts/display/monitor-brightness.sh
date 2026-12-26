#!/usr/bin/env bash
# Brightness of one output: the given one, or the one the swaync control center is open on.
# With the "all" mode on, set and step without an OUTPUT apply to every connected output.
# "step" is for the brightness keys: without an OUTPUT and with the "all" mode off, it acts on the focused output.
# "auto" is wluma, which lowers the brightness set here depending on the screen content and time of day.
# "off" powers the screens off and puts their brightness back when they wake: some forget it (see restore_output).
# "cap" brings back down a screen that is above what it can take with the screens now connected.
# "undim" takes wluma's lowering off every screen, run as wluma stops (wluma.nix).
# Usage: monitor-brightness.sh get [OUTPUT] | set <0-100> [OUTPUT] | step <up|down> [OUTPUT] | mode [toggle] | auto [toggle]
#        monitor-brightness.sh save | restore [OUTPUT] | off | cap | undim

RUNTIME="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
ALL_MODE="$RUNTIME/monitor-brightness-all"
# Checked by the wluma unit (wluma.nix) so it also stays off across logins
AUTO_OFF="${XDG_STATE_HOME:-$HOME/.local/state}/wluma-disabled"
# Written by night-ramp.sh, empty unless it has screens dimmed
RAMP_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/night-ramp-brightness"
# Persisted across reboots for screens that forget their brightness
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/monitor-brightness"

cc_output() {
	local out
	# swaync maps a click-catcher surface on every other output too: only the real panel takes keyboard focus.
	# The getter fires while the panel is still opening, before its layer surface is mapped
	for _ in 1 2 3 4 5 6 7 8 9 10; do
		out=$(niri msg --json layers | jq -r 'first(.[] | select(.namespace == "swaync-control-center" and .keyboard_interactivity != "None") | .output) // empty')
		[ -n "$out" ] && break
		sleep 0.05
	done
	[ -n "$out" ] || out=$(niri msg --json focused-output | jq -r '.name')
	echo "$out"
}

ddc_bus() {
	local dev
	# On DisplayPort only the AUX bus (i2c-N child) answers DDC, the "ddc" link points at a dead bus
	for dev in /sys/class/drm/card*-"$1"/i2c-* /sys/class/drm/card*-"$1"/ddc; do
		[ -e "$dev" ] || continue
		dev=$(readlink -f "$dev")
		echo "${dev##*/i2c-}"
		return
	done
	return 1
}

# The MP165 draws its power from the USB cable and browns out when it is the third screen:
# it drops the link within seconds at 60. As the only external screen it holds at 100
max_brightness() {
	local outputs
	outputs=$(niri msg --json outputs)
	case "$(jq -r --arg output "$1" '.[$output].model // empty' <<<"$outputs")" in
	"MSI MP165 E6") [ "$(jq length <<<"$outputs")" -ge 3 ] && echo 50 || echo 100 ;;
	*) echo 100 ;;
	esac
}

set_output() {
	local bus state target applied="" value=$2 max outputs model
	case "$1" in
	eDP*) brightnessctl -c backlight -q set "$2%" ;;
	*)
		bus=$(ddc_bus "$1") || return 1
		max=$(max_brightness "$1")
		[ "$value" -gt "$max" ] && value=$max
		state="$RUNTIME/monitor-brightness-$1"
		echo "$value" >"$state"
		mkdir -p "$STATE_DIR" && echo "$value" >"$STATE_DIR/$1"
		outputs=$(niri msg --json outputs 2>/dev/null)
		model=$(jq -r --arg output "$1" '.[$output].model // empty' <<<"$outputs" 2>/dev/null)
		[ -n "$model" ] && echo "$value" >"$STATE_DIR/model-$model"
		# DDC writes are far slower than slider drag events: a single worker
		# keeps applying the latest requested value, the other calls just record it
		exec 9>"$state.lock"
		flock -n 9 || return 0
		while target=$(cat "$state") && [ "$target" != "$applied" ]; do
			ddcutil --bus "$bus" --noverify setvcp 10 "$target"
			applied="$target"
		done
		;;
	esac
}

# Read back once the keys are released: a read after every press would slow down a held key
record_later() {
	local state="$RUNTIME/monitor-brightness-$1" stamp current outputs model
	stamp=$(date +%s%N)
	echo "$stamp" >"$state.pending"
	(
		sleep 1
		[ "$(cat "$state.pending")" = "$stamp" ] || exit 0
		current=$(ddcutil --bus "$2" getvcp 10 --brief | awk '{print $4}')
		if [[ $current =~ ^[0-9]+$ ]]; then
			echo "$current" >"$state"
			mkdir -p "$STATE_DIR" && echo "$current" >"$STATE_DIR/$1"
			outputs=$(niri msg --json outputs 2>/dev/null)
			model=$(jq -r --arg output "$1" '.[$output].model // empty' <<<"$outputs" 2>/dev/null)
			[ -n "$model" ] && echo "$current" >"$STATE_DIR/model-$model"
		fi
	) >/dev/null 2>&1 9>&- &
}

ddc_outputs() {
	niri msg --json outputs | jq -r 'keys[] | select(startswith("eDP") | not)'
}

# Records what each screen is at now, for restore_output.
# wluma and the screen's own buttons change the brightness behind this script's back
save_outputs() {
	local output bus current outputs model
	outputs=$(niri msg --json outputs 2>/dev/null)
	for output in $(ddc_outputs); do
		# A screen in standby may answer with anything
		grep -qsx On /sys/class/drm/card*-"$output"/dpms || continue
		bus=$(ddc_bus "$output") || continue
		current=$(ddcutil --bus "$bus" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
		if [[ $current =~ ^[0-9]+$ ]]; then
			echo "$current" >"$RUNTIME/monitor-brightness-$output"
			mkdir -p "$STATE_DIR" && echo "$current" >"$STATE_DIR/$output"
			model=$(jq -r --arg output "$output" '.[$output].model // empty' <<<"$outputs" 2>/dev/null)
			[ -n "$model" ] && echo "$current" >"$STATE_DIR/model-$model"
		fi
	done
}

# The G27C4 does not keep a brightness set over DDC: after a power-off or a replug
# it comes back at the one from its own menu. Puts back the last one recorded here.
restore_output() {
	local bus saved current outputs model max restored=0 ok=0
	# Separate fd from set_output's lock (fd 9) so startup and output-watch cannot race on DDC
	exec 8>"$RUNTIME/monitor-brightness-$1.restore.lock"
	flock -n 8 || return 0
	saved=$(cat "$RUNTIME/monitor-brightness-$1" 2>/dev/null)
	[ -n "$saved" ] || saved=$(cat "$STATE_DIR/$1" 2>/dev/null)
	if [ -z "$saved" ]; then
		outputs=$(niri msg --json outputs 2>/dev/null)
		model=$(jq -r --arg output "$1" '.[$output].model // empty' <<<"$outputs" 2>/dev/null)
		[ -n "$model" ] && saved=$(cat "$STATE_DIR/model-$model" 2>/dev/null)
	fi
	[[ $saved =~ ^[0-9]+$ ]] || return 0
	max=$(max_brightness "$1")
	[ "$saved" -gt "$max" ] && saved=$max
	echo "$saved" >"$RUNTIME/monitor-brightness-$1"
	# Wait until this output itself is out of DPMS off (another screen may wake first)
	for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
		compgen -G "/sys/class/drm/card*-$1/dpms" >/dev/null || break
		grep -qsx On /sys/class/drm/card*-"$1"/dpms && break
		sleep 1
	done
	# It still reports the old value for a couple of seconds after waking, then jumps
	# (or drops an early write while waking): keep checking and verify it sticks
	for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
		[ "$(cat "$RUNTIME/monitor-brightness-$1" 2>/dev/null)" = "$saved" ] || return 0
		bus=$(ddc_bus "$1") && current=$(ddcutil --bus "$bus" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
		if [[ $current =~ ^[0-9]+$ ]]; then
			if [ "$current" != "$saved" ]; then
				set_output "$1" "$saved"
				restored=1
				ok=0
			elif [ "$restored" -eq 1 ]; then
				ok=$((ok + 1))
				[ "$ok" -ge 2 ] && return 0
			fi
		fi
		sleep 2
	done
}

# The MP165 drops DDC writes now and then. A missed one here leaves the screen at what
# wluma had lowered it to, and night-ramp.sh, which stops wluma, then notes that as the
# brightness to come back to every morning
undim_ddc() {
	local current
	for _ in 1 2 3 4 5; do
		ddcutil --model "$1" --noverify setvcp 10 "$2" 2>/dev/null
		current=$(ddcutil --model "$1" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
		[ "$current" = "$2" ] && return 0
		sleep 1
	done
	echo "$1: brightness not put back to $2 (reads ${current:-nothing})" >&2
	return 1
}

step_output() {
	local bus sign=+ max current target
	[ "$2" = down ] && sign=-
	case "$1" in
	eDP*) brightnessctl -c backlight -q set "2%$sign" ;;
	*)
		bus=$(ddc_bus "$1") || return 1
		# A held key repeats faster than DDC can write: presses that arrive during a write are dropped,
		# queueing them would keep changing the brightness long after the key is released.
		# Not the lock of set_output, which would drop a slider value while a key press is being applied
		exec 9>"$RUNTIME/monitor-brightness-$1.step.lock"
		flock -n 9 || return 0
		max=$(max_brightness "$1")
		if [ "$sign" = + ] && [ "$max" -lt 100 ]; then
			# A relative step cannot be capped, and reading first is too slow to do for every screen
			current=$(ddcutil --bus "$bus" getvcp 10 --brief | awk '{print $4}')
			[ -n "$current" ] || return 1
			target=$((current + 5))
			[ "$target" -gt "$max" ] && target=$max
			ddcutil --bus "$bus" --noverify setvcp 10 "$target"
		else
			ddcutil --bus "$bus" --noverify setvcp 10 "$sign" 5
		fi
		record_later "$1" "$bus"
		;;
	esac
}

case "$1" in
get)
	OUTPUT="${2:-$(cc_output)}"
	case "$OUTPUT" in
	eDP*) brightnessctl -c backlight -m | cut -d, -f4 | tr -d '%' ;;
	*) ddcutil --bus "$(ddc_bus "$OUTPUT")" getvcp 10 --brief | awk '{print $4}' ;;
	esac
	;;
set)
	if [ -n "$3" ]; then
		set_output "$3" "$2"
	elif [ -e "$ALL_MODE" ]; then
		# Each output in its own subshell: they must not share the lock descriptor
		for output in $(niri msg --json outputs | jq -r 'keys[]'); do
			(set_output "$output" "$2") &
		done
		wait
	else
		set_output "$(cc_output)" "$2"
	fi
	;;
step)
	if [ -n "$3" ]; then
		step_output "$3" "$2"
	elif [ -e "$ALL_MODE" ]; then
		for output in $(niri msg --json outputs | jq -r 'keys[]'); do
			(step_output "$output" "$2") &
		done
		wait
	else
		step_output "$(niri msg --json focused-output | jq -r '.name')" "$2"
	fi
	;;
mode)
	if [ "$2" = toggle ]; then
		# swaync passes the new state of its toggle button, anything else just flips
		case "${SWAYNC_TOGGLE_STATE:-$([ -e "$ALL_MODE" ] && echo false || echo true)}" in
		true) touch "$ALL_MODE" ;;
		*) rm -f "$ALL_MODE" ;;
		esac
	else
		[ -e "$ALL_MODE" ] && echo true || echo false
	fi
	;;
auto)
	if [ "$2" = toggle ]; then
		# swaync passes the new state of its toggle button, anything else just flips
		case "${SWAYNC_TOGGLE_STATE:-$(systemctl --user is-active --quiet wluma && echo false || echo true)}" in
		true)
			rm -f "$AUTO_OFF"
			if [ -s "$RAMP_STATE" ]; then
				# The night ramp keeps wluma stopped while it dims: switch the ramp off instead.
				# It starts wluma itself once the screens are back up
				touch "$RUNTIME/night-ramp-stopped-wluma"
				SWAYNC_TOGGLE_STATE=false "$(dirname "$(readlink -f "$0")")/night-ramp.sh" mode toggle
			else
				# Quick clicks would otherwise trip systemd's start limit
				systemctl --user reset-failed wluma
				systemctl --user start wluma
			fi
			;;
		*)
			mkdir -p "$(dirname "$AUTO_OFF")" && touch "$AUTO_OFF"
			systemctl --user stop wluma
			save_outputs
			;;
		esac
	else
		systemctl --user is-active --quiet wluma && echo true || echo false
	fi
	;;
save)
	save_outputs
	;;
cap)
	# What a screen can take depends on the others, so this runs as they come and go
	# (external-monitor.sh). wluma reads the file before every change it makes (wluma.nix)
	outputs=$(niri msg --json outputs)
	for output in $(ddc_outputs); do
		max=$(max_brightness "$output")
		echo "$max" >"$RUNTIME/wluma-max-$(jq -r --arg output "$output" '.[$output].model' <<<"$outputs")"
		[ "$max" -lt 100 ] || continue
		# A screen that was just plugged in takes a moment to answer
		for _ in 1 2 3 4 5; do
			bus=$(ddc_bus "$output") && current=$(ddcutil --bus "$bus" getvcp 10 --brief 2>/dev/null | awk '{print $4}')
			[[ $current =~ ^[0-9]+$ ]] && break
			sleep 1
		done
		[[ $current =~ ^[0-9]+$ ]] && [ "$current" -gt "$max" ] && set_output "$output" "$max"
	done
	;;
undim)
	# wluma notes the brightness it is lowering each screen from, under the name it knows the screen by.
	# Not through niri: this also runs at logout, when it is already gone
	for file in "$RUNTIME"/wluma-base-*; do
		[ -e "$file" ] || continue
		name=${file##*/wluma-base-}
		value=$(cat "$file")
		# A later stop must not undo a brightness set by hand while wluma was off
		rm -f "$file"
		[[ $value =~ ^[0-9]+$ ]] || continue
		case "$name" in
		# wluma counts in the units of the backlight device, not in percent
		eDP*) brightnessctl -c backlight -q set "$value" ;;
		*)
			# What wluma lowers from can be above what the screen takes (see cap)
			max=$(cat "$RUNTIME/wluma-max-$name" 2>/dev/null)
			[[ $max =~ ^[0-9]+$ ]] || max=100
			[ "$value" -gt "$max" ] && value=$max
			undim_ddc "$name" "$value" &
			;;
		esac
	done
	wait
	;;
restore)
	# Each output in its own subshell: they must not share the lock descriptor
	for output in ${2:-$(ddc_outputs)}; do
		(restore_output "$output") &
	done
	wait
	;;
off)
	save_outputs
	niri msg action power-off-monitors
	# In the background: swayidle waits for its commands, and the screens may stay off for hours
	(
		exec 9>"$RUNTIME/monitor-brightness-off.lock"
		flock -n 9 || exit 0
		sleep 3
		# Only the connected ones: a writeback connector always reads On
		until for output in $(niri msg --json outputs | jq -r 'keys[]'); do
			grep -qsx On /sys/class/drm/card*-"$output"/dpms && break
		done; do sleep 1; done
		exec 9>&-
		"$0" restore
	) >/dev/null 2>&1 &
	;;
*)
	echo "Usage: $0 get [OUTPUT] | set <0-100> [OUTPUT] | step <up|down> [OUTPUT] | mode [toggle] | auto [toggle] | save | restore [OUTPUT] | off | cap | undim" >&2
	exit 1
	;;
esac
