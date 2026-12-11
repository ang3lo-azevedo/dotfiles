#!/usr/bin/env sh
# Through systemd: a plain pkill would race the per-output units respawning waybar
systemctl --user list-units 'waybar-output@*.service' --state=active --no-legend --plain |
	awk '{print $1}' |
	xargs -r systemctl --user restart
