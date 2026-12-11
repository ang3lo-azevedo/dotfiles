#!/usr/bin/env sh
mkdir -p ~/.cache

if WINDOWS=$(lswt -j 2>/dev/null); then
	echo "$WINDOWS" | jq -r '.[] | .app_id' | grep -vE "^(null|waybar|swaync|swaybg|wlsunset)$" | sort -u >~/.cache/mango-session
else
	# Compositor already gone: keep the last saved session
	echo "Could not connect to Wayland compositor. Session not saved." >&2
	exit 1
fi
