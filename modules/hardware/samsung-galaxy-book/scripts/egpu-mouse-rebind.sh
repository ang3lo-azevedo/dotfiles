#!/usr/bin/env bash
# connecting the eGPU knocks the Logitech receiver off the USB bus until
# it's replugged, toggling authorized re-enumerates it
for d in /sys/bus/usb/devices/*; do
	[ "$(cat "$d/idVendor" 2>/dev/null)" = "046d" ] || continue
	[ "$(cat "$d/idProduct" 2>/dev/null)" = "c53f" ] || continue
	echo 0 >"$d/authorized"
	sleep 1
	echo 1 >"$d/authorized"
done
