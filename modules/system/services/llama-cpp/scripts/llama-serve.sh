#!/usr/bin/env bash
# Vulkan numbers devices in enumeration order, so the eGPU's index changes as it
# comes and goes. Without --device llama.cpp would also split across the iGPU.
dev=$(llama-server --list-devices 2>/dev/null |
	awk -v name="$EGPU_NAME" 'index($0, name) { sub(/:.*/, ""); gsub(/ /, ""); print; exit }')
if [ -n "$dev" ]; then
	exec llama-server --device "$dev" "$@"
fi
exec llama-server "$@"
