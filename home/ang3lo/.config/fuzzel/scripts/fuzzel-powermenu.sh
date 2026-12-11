#!/usr/bin/env bash
get_idle_status() {
	if pgrep -f "systemd-inhibit.*idle" >/dev/null 2>&1; then
		echo " Disable Idle Inhibitor"
	else
		echo " Enable Idle Inhibitor"
	fi
}

check_ventoy_usb() {
	if lsblk -f | grep -i "ventoy" >/dev/null 2>&1; then
		return 0
	fi

	for device in /dev/sd[a-z]; do
		if [ -b "$device" ]; then
			if udevadm info --query=property --name="$device" 2>/dev/null | grep -q "ID_BUS=usb"; then
				for part in "${device}"[0-9]*; do
					if [ -b "$part" ]; then
						mount_point=$(mktemp -d 2>/dev/null) || continue
						if mount "$part" "$mount_point" 2>/dev/null; then
							if [ -d "$mount_point/ventoy" ] || [ -f "$mount_point/ventoy/ventoy.json" ]; then
								umount "$mount_point" 2>/dev/null
								rmdir "$mount_point" 2>/dev/null
								return 0
							fi
							umount "$mount_point" 2>/dev/null
						fi
						rmdir "$mount_point" 2>/dev/null
					fi
				done
			fi
		fi
	done

	return 1
}

CURRENT_IDLE_STATUS=$(get_idle_status)

get_idle_status() {
	if pgrep -f "systemd-inhibit.*idle" >/dev/null 2>&1; then
		echo " Disable Idle Inhibitor"
	else
		echo " Enable Idle Inhibitor"
	fi
}

CURRENT_IDLE_STATUS=$(get_idle_status)

if [ -n "$1" ]; then
	SELECTION="$1"
else
	MENU_OPTIONS="\uf085 Tools Menu\n\uf023 Lock Screen\n\uf236 Suspend System\n\uf104 Log Out\n\uf2f1 Restart System\n\uf085 Restart to UEFI"

	if check_ventoy_usb; then
		MENU_OPTIONS="$MENU_OPTIONS\n\uf287 Restart to Ventoy"
	fi

	MENU_OPTIONS="$MENU_OPTIONS\n\uf071 Force Restart\n\uf011 Shutdown System"

	MENU_COUNT=$(echo -e "$MENU_OPTIONS" | wc -l)

	SELECTION="$(printf '%b' "$MENU_OPTIONS" | fuzzel --dmenu -l "$MENU_COUNT" -p "> ")"
fi

case $SELECTION in
*"Lock Screen")
	swaylock
	;;
*"Suspend System")
	systemctl suspend
	;;
*"Log Out")
	if command -v mmsg >/dev/null 2>&1; then
		mmsg -d quit
	elif command -v niri >/dev/null 2>&1; then
		niri msg action quit
	elif [ -n "$XDG_SESSION_ID" ]; then
		loginctl terminate-session "$XDG_SESSION_ID"
	else
		loginctl terminate-user "$USER"
	fi
	;;
*"Restart System")
	systemctl reboot
	;;
*"Restart to UEFI")
	systemctl reboot --firmware-setup
	;;
*"Restart to Ventoy")
	ventoy_device=""

	ventoy_device=$(lsblk -o NAME,LABEL | grep -i ventoy | head -1 | awk '{print "/dev/" $1}' | sed 's/[0-9]*$//')

	if [ -z "$ventoy_device" ]; then
		for device in /dev/sd[a-z]; do
			if [ -b "$device" ]; then
				if udevadm info --query=property --name="$device" 2>/dev/null | grep -q "ID_BUS=usb"; then
					for part in "${device}"[0-9]*; do
						if [ -b "$part" ]; then
							mount_point=$(mktemp -d 2>/dev/null) || continue
							if mount "$part" "$mount_point" 2>/dev/null; then
								if [ -d "$mount_point/ventoy" ] || [ -f "$mount_point/ventoy/ventoy.json" ]; then
									ventoy_device="$device"
									umount "$mount_point" 2>/dev/null
									rmdir "$mount_point" 2>/dev/null
									break 2
								fi
								umount "$mount_point" 2>/dev/null
							fi
							rmdir "$mount_point" 2>/dev/null
						fi
					done
				fi
			fi
		done
	fi

	if [ -n "$ventoy_device" ]; then
		if command -v efibootmgr >/dev/null 2>&1; then
			ventoy_entry=$(efibootmgr | grep -i ventoy | head -1 | cut -c5-8)
			if [ -n "$ventoy_entry" ]; then
				pkexec efibootmgr -n "$ventoy_entry"
				notify-send "Ventoy Boot" "Set to boot from Ventoy on next restart"
			else
				notify-send "Ventoy Boot" "Ventoy boot entry not found in UEFI, creating temporary boot..."
				pkexec efibootmgr -c -d "$ventoy_device" -p 1 -L "Ventoy (Temp)" -l '\EFI\BOOT\BOOTX64.EFI'
			fi
		else
			notify-send "Ventoy Boot" "efibootmgr not available, rebooting normally..."
		fi
		systemctl reboot
	else
		notify-send "Ventoy Error" "Could not find Ventoy USB device" --urgency=critical
	fi
	;;
*"Force Restart")
	pkexec "echo b > /proc/sysrq-trigger"
	;;
*"Shutdown System")
	systemctl poweroff
	;;
*"Tools Menu"*)
	TOOLS_SELECTION="$(printf "\uf1de Change Nix Config\n\uf021 Restart Components\n%s" "$CURRENT_IDLE_STATUS" | fuzzel --dmenu -l 3 -p "> ")"
	case $TOOLS_SELECTION in
	*"Change Nix Config"*)
		${EDITOR} ~/nix-config
		;;
	*"Restart Components"*)
		COMPONENT_SELECTION="$(printf "\uf0fe Restart Waybar\n\uf0f3 Restart Swaync\n\uf186 Restart wlsunset\n\uf1b2 Restart All Components" | fuzzel --dmenu -l 6 -p "> ")"
		case $COMPONENT_SELECTION in
		*"Restart Waybar")
			pkill waybar
			sleep 0.5
			~/.config/waybar/scripts/start-waybar.sh
			notify-send "Component Restart" "Waybar restarted"
			;;
		*"Restart Swaync")
			pkill swaync
			sleep 0.5
			~/.config/swaync/scripts/start-swaync.sh &
			notify-send "Component Restart" "Swaync restarted"
			;;
		*"Restart wlsunset")
			pkill wlsunset
			sleep 0.5
			wlsunset &
			notify-send "Component Restart" "wlsunset restarted"
			;;
		*"Restart All Components")
			pkill waybar swaync wlsunset
			sleep 1
			waybar &
			~/.config/swaync/scripts/start-swaync.sh &
			wlsunset &
			notify-send "Component Restart" "All components restarted"
			;;
		"")
			# ESC goes back to the main menu
			exec "$0"
			;;
		esac
		;;
	*"Enable Idle Inhibitor")
		if command -v systemd-inhibit >/dev/null 2>&1; then
			systemd-inhibit --what=idle:sleep --who="fuzzel-powermenu" --why="User requested idle inhibitor" sleep infinity &
			notify-send "Idle Inhibitor" "Enabled - System will not idle or suspend"
		else
			notify-send "Idle Inhibitor" "systemd-inhibit not available"
		fi
		;;
	*"Disable Idle Inhibitor")
		pkill -f "systemd-inhibit.*idle"
		notify-send "Idle Inhibitor" "Disabled - Normal power management restored"
		;;
	"")
		# ESC goes back to the main menu
		exec "$0"
		;;
	esac
	;;
"")
	exit 0
	;;
esac
