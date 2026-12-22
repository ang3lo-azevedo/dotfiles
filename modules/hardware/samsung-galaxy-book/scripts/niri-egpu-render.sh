#!/usr/bin/env bash

out=$1
: >"$out"

gpu=""
for dev in /sys/bus/pci/devices/*; do
	if [ "$(cat "$dev/vendor")" = 0x1002 ]; then
		case "$(cat "$dev/class")" in 0x03*) gpu=$dev ;; esac
	fi
done
[ -n "$gpu" ] || exit 0
# stale device after the link dropped
[ "$(od -An -tx2 -N2 "$gpu/config" 2>/dev/null | tr -d ' ')" != ffff ] || exit 0

# egpu-rebar may still be resizing/binding it
for _ in $(seq 60); do
	for node in "$gpu"/drm/renderD*; do
		if [ -e "$node" ]; then
			printf 'debug {\n    render-drm-device "/dev/dri/%s"\n}\n' "$(basename "$node")" >"$out"
			exit 0
		fi
	done
	sleep 0.5
done
exit 0
