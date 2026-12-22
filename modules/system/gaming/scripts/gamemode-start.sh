#!/usr/bin/env bash

# systemd 262 denies multi-unit stop/start calls under per-unit polkit rules
for unit in "${SYS_UNITS[@]}"; do
	systemctl --no-ask-password stop "$unit" || true
done
systemctl --user stop "${USER_UNITS[@]}" || true
swaync-client -dn || true
