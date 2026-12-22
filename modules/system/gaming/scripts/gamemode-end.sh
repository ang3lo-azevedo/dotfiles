#!/usr/bin/env bash

swaync-client -df || true
systemctl --user reset-failed "${USER_UNITS[@]}" || true
systemctl --user start "${USER_UNITS[@]}" || true
# systemd 262 denies multi-unit stop/start calls under per-unit polkit rules
for unit in "${SYS_UNITS[@]}"; do
	systemctl --no-ask-password start "$unit" || true
done
