#!/usr/bin/env bash
set -euo pipefail

DEVICE='samsung-galaxybook::kbd_backlight'
CURRENT=$(brightnessctl --device="$DEVICE" g | tr -d '[:space:]')
MAX=$(brightnessctl --device="$DEVICE" m | tr -d '[:space:]')

# wraps to 0 after MAX
NEXT=$(((CURRENT + 1) % (MAX + 1)))

brightnessctl --device="$DEVICE" set "$NEXT"
