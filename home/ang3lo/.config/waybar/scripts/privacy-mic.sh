#!/usr/bin/env bash
# Waybar module: mic icon while any app records, with the apps in the tooltip
PATH="/run/current-system/sw/bin:$HOME/.nix-profile/bin:$PATH"

apps=$(pw-dump 2>/dev/null | jq -r '
  [ .[]
    | select((.info.props["media.class"] // "") == "Stream/Input/Audio")
    | select(.info.state == "running")
    | (.info.props["application.name"] // "Unknown")
  ] | unique | join(", ")')

[ -z "$apps" ] && exit 0

muted=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | grep -c "MUTED" || echo 0)

if [ "$muted" -gt 0 ]; then
	printf '{"text":"󰍭","class":"muted","tooltip":"Mic muted - %s"}\n' "$apps"
else
	printf '{"text":"󰍬","class":"active","tooltip":"Mic in use - %s"}\n' "$apps"
fi
