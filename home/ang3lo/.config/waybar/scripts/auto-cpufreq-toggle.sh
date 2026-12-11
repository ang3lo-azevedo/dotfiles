#!/usr/bin/env sh

GOVERNOR=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)

if [ "$GOVERNOR" = "performance" ]; then
	pkexec auto-cpufreq --force powersave
elif [ "$GOVERNOR" = "powersave" ]; then
	pkexec auto-cpufreq --force reset
else
	# auto or balanced
	pkexec auto-cpufreq --force performance
fi
