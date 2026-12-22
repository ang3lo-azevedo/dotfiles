#!/usr/bin/env bash
event=$(grep -E 'Name=".*(Touchscreen|GXTP7936).*"' -A 4 /proc/bus/input/devices |
	grep -o 'event[0-9]*' | head -1)
if [ -z "$event" ]; then
	echo "touch-to-pointer: touchscreen not found" >&2
	exit 1
fi
export TOUCH_DEV="/dev/input/$event"
exec python3 "$BRIDGE"
