#!/usr/bin/env bash
# card*/device/device is the PCI id file on real cards. The matching glob entries
# under drm connectors (card1-DP-3/...) are directories, so -f skips them.
egpu=0
for d in /sys/class/drm/card*/device/device; do
	[ -f "$d" ] || continue
	if [ "$(cat "$d")" = "$EGPU_DEVICE" ]; then
		egpu=1
		break
	fi
done

webui_changed=0
if [ "$egpu" -eq 1 ]; then line="DEFAULT_MODELS=$BIG_MODEL"; else line="DEFAULT_MODELS=$SMALL_MODEL"; fi
if [ "$(cat "$DEFAULT_ENV_FILE" 2>/dev/null || true)" != "$line" ]; then
	printf '%s\n' "$line" >"$DEFAULT_ENV_FILE"
	webui_changed=1
fi

mkdir -p "$ACTIVE_DIR" "$FALLBACK_DIR"

want=fallback
if [ -e "/dev/disk/by-uuid/$EXT_UUID" ]; then
	mountpoint -q "$EXT_ROOT" || mount "$EXT_ROOT" 2>/dev/null || true
	if mountpoint -q "$EXT_ROOT" && [ -d "$EXT_STORE" ]; then
		want=external
	fi
fi
if [ "$want" = external ]; then src=$EXT_STORE; else src=$FALLBACK_DIR; fi

# Re-point the bind only on a real change, so llama-swap is not bounced needlessly
prev="$(cat "$STORE_MARKER" 2>/dev/null || true)"
if [ "$prev" != "$want" ] || ! mountpoint -q "$ACTIVE_DIR"; then
	if mountpoint -q "$ACTIVE_DIR"; then
		umount "$ACTIVE_DIR" 2>/dev/null || umount -l "$ACTIVE_DIR" 2>/dev/null || true
	fi
	mount --bind "$src" "$ACTIVE_DIR"
	printf '%s\n' "$want" >"$STORE_MARKER"
	# No-op at boot. On dock changes the restart gives llama-swap's private mount
	# namespace the swapped store.
	systemctl try-restart --no-block llama-swap.service || true
fi

# Release stale mounts after the disk disappears, without unmounting it while
# attached (games live on it too)
if [ ! -e "/dev/disk/by-uuid/$EXT_UUID" ] && mountpoint -q "$EXT_ROOT"; then
	umount "$EXT_ROOT" 2>/dev/null || umount -l "$EXT_ROOT" 2>/dev/null || true
fi

if [ "$webui_changed" -eq 1 ] && systemctl is-active --quiet open-webui.service; then
	# Wait for /health so a hotplug during startup cannot kill an Alembic migration
	ready=0
	for _ in $(seq 1 60); do
		systemctl is-active --quiet open-webui.service || break
		if curl -sf --max-time 1 "$WEBUI_HEALTH_URL" >/dev/null; then
			ready=1
			break
		fi
		sleep 1
	done
	if [ "$ready" -eq 1 ]; then
		systemctl try-restart --no-block open-webui.service || true
	fi
fi
