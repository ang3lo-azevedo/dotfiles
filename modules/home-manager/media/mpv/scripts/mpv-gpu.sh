#!/usr/bin/env bash

# Match Vulkan and VAAPI onto the same GPU at launch. Prefer the RX 9060 XT
# eGPU when attached with at least 2 GiB VRAM free (so local AI doesn't force
# VRAM spills), and fall back to the Lunar Lake iGPU otherwise. Scanning by
# PCI ID survives renderD* renumbering across hotplugs.
min_free_bytes=$((2 * 1024 * 1024 * 1024))
amd_node=""
amd_sysfs=""
intel_node=""
for node in /sys/class/drm/renderD*; do
	[ -r "$node/device/vendor" ] || continue
	vendor=$(<"$node/device/vendor")
	device=$(<"$node/device/device")
	case "$vendor:$device" in
	0x1002:0x7590)
		amd_node="/dev/dri/${node##*/}"
		amd_sysfs="$node/device"
		;;
	0x8086:0x64a0)
		intel_node="/dev/dri/${node##*/}"
		;;
	esac
done

use_amd=false
if [ -n "$amd_node" ]; then
	if [ -r "$amd_sysfs/mem_info_vram_total" ] && [ -r "$amd_sysfs/mem_info_vram_used" ]; then
		vram_total=$(<"$amd_sysfs/mem_info_vram_total")
		vram_used=$(<"$amd_sysfs/mem_info_vram_used")
		if [ $((vram_total - vram_used)) -ge "$min_free_bytes" ]; then
			use_amd=true
		fi
	else
		use_amd=true
	fi
fi

vaapi_args=()
if [ "$use_amd" = true ]; then
	export MESA_VK_DEVICE_SELECT="${MESA_VK_DEVICE_SELECT:-1002:7590!}"
	export LIBVA_DRIVER_NAME="${LIBVA_DRIVER_NAME:-radeonsi}"
	export SVP_GPU_VENDOR="${SVP_GPU_VENDOR:-amd}"
	vaapi_args=("--vaapi-device=$amd_node")
elif [ -n "$intel_node" ]; then
	export MESA_VK_DEVICE_SELECT="${MESA_VK_DEVICE_SELECT:-8086:64a0!}"
	export LIBVA_DRIVER_NAME="${LIBVA_DRIVER_NAME:-iHD}"
	export SVP_GPU_VENDOR="${SVP_GPU_VENDOR:-intel}"
	vaapi_args=("--vaapi-device=$intel_node")
fi

exec "$MPV_BIN" "${vaapi_args[@]}" "$@"
