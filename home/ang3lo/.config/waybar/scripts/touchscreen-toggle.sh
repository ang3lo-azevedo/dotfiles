#!/usr/bin/env sh

CONFIG_FILE="$HOME/.config/niri/config.kdl"

# Only an `off` inside the touch block counts: other blocks have one too
if awk '/touch *\{/ {in_block=1} in_block && /^[[:space:]]*off/ {found=1} in_block && /\}/ {if(found) exit 0; else exit 1}' "$CONFIG_FILE"; then
	STATE="disabled"
else
	STATE="enabled"
fi

if [ "$1" = "toggle" ]; then
	if [ "$STATE" = "enabled" ]; then
		sed -i '/touch *{/a\        off' "$CONFIG_FILE"
		STATE="disabled"
	else
		sed -i '/touch *{/,/}/ s/^[[:space:]]*off//' "$CONFIG_FILE"
		STATE="enabled"
	fi
fi

if [ "$STATE" = "enabled" ]; then
	echo '{"text": "󰴽", "class": "enabled", "tooltip": "Touchscreen: Enabled"}'
else
	echo '{"text": "󰤟", "class": "disabled", "tooltip": "Touchscreen: Disabled"}'
fi
