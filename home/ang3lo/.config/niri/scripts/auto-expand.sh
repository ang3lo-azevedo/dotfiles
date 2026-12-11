#!/usr/bin/env bash
# Auto expand new windows in Niri

# WindowOpenedOrChanged also fires on property changes: expand each window only once
declare -A seen_windows

niri msg --json event-stream | while read -r line; do
	if echo "$line" | jq -e '.WindowOpenedOrChanged' >/dev/null 2>&1; then
		window_id=$(echo "$line" | jq -r '.WindowOpenedOrChanged.window.id // empty')

		if [[ -n $window_id && -z ${seen_windows[$window_id]} ]]; then
			seen_windows[$window_id]=1
			# Give the window time to map
			sleep 0.1
			niri msg action expand-column-to-available-width
		fi
	elif echo "$line" | jq -e '.WindowClosed' >/dev/null 2>&1; then
		window_id=$(echo "$line" | jq -r '.WindowClosed.id // empty')
		if [[ -n $window_id ]]; then
			unset "seen_windows[$window_id]"
		fi
	fi
done
