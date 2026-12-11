#!/usr/bin/env bash

# Flag files: the right-click binding runs as a separate process
DISMISS_FILE="/tmp/waybar-mpris-dismiss"
SHOW_FILE="/tmp/waybar-mpris-show"

# A new track clears the overrides
playerctl metadata --follow --format '{{title}} - {{artist}}' 2>/dev/null | while read -r line; do
	rm -f "$DISMISS_FILE" "$SHOW_FILE"
done &
PLAYERCTL_PID=$!

trap 'kill $PLAYERCTL_PID 2>/dev/null' EXIT

ScrollMPRIS --config ~/.config/waybar/scripts/scrollmpris.toml --format '{player_icon} {status_icon} [scroll:20]{title} - {artist}[/scroll]' | while read -r line; do
	if [ -f "$DISMISS_FILE" ]; then
		echo '{"text": "", "tooltip": "Dismissed."}'
	elif [ -f "$SHOW_FILE" ]; then
		echo "$line"
	elif [[ $line == *'"class":"paused"'* ]]; then
		# Hidden while paused unless shown by hand
		echo '{"text": "", "tooltip": "Paused"}'
	else
		echo "$line"
	fi
done
