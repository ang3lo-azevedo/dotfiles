#!/bin/bash

if ! pgrep -x "wayvr" >/dev/null; then
	exit 1
fi

wayvrctl panel-modify watch listenforsong set-visible 0

MAX_LENGTH=20
PADDING="    "
CHECK_INTERVAL=10 # scroll steps between song change checks

scroll_count=0
current_song=""

while :; do
	# wayvr may have closed since the last pass
	if ! pgrep -x "wayvr" >/dev/null; then
		exit 0
	fi

	full_title="$(playerctl metadata title 2>/dev/null)"

	# No player yet
	if [ -z "$full_title" ]; then
		sleep 1
		continue
	fi

	current_song="$full_title"
	full_title="${full_title}${PADDING}"
	len=${#full_title}

	if [ "$len" -le "$MAX_LENGTH" ]; then
		echo "panel-modify watch songname set-text \"$full_title\"" | wayvrctl batch
		sleep 4
	else
		for ((i = 0; i < len; i++)); do
			display_text="${full_title:i:MAX_LENGTH}"

			# Wrap around past the end
			if [ ${#display_text} -lt $MAX_LENGTH ]; then
				suffix_len=$((MAX_LENGTH - ${#display_text}))
				display_text="${display_text}${full_title:0:suffix_len}"
			fi

			echo "panel-modify watch songname set-text \"$display_text\"" | wayvrctl batch

			scroll_count=$((scroll_count + 1))
			if [ $((scroll_count % CHECK_INTERVAL)) -eq 0 ]; then
				current_check="$(playerctl metadata title 2>/dev/null)"
				if [ -n "$current_check" ] && [ "$current_song" != "$current_check" ]; then
					break
				fi
			fi

			sleep 1
		done
	fi
done
