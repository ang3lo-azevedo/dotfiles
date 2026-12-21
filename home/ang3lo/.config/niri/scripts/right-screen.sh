#!/usr/bin/env bash
# Build the fixed laptop screen layout in Niri
# Workspaces and widths come from the window rules in config.kdl. This only
# launches the apps in the order their columns should appear.

# startup-focus.nix writes this non-empty before niri starts so restored windows
# neither grab focus nor animate while the layout builds. Empty it and reload to
# restore normal focus and animations.
# The trap also handles an early exit.
no_focus_rule="/run/user/$(id -u)/niri-no-focus.kdl"
restore_focus() {
	# Land on the browser, falling back to the editor if it is not up yet. Done
	# before the reload so the view snaps there while animations are still off.
	local browser
	browser=$(niri msg -j windows | jq -r 'first(.[] | select(.app_id | test("(?i)^zen")) | .id) // empty')
	if [[ -n $browser ]]; then
		niri msg action focus-window --id "$browser"
	else
		niri msg action focus-workspace nix-config
	fi
	: >"$no_focus_rule"
	niri msg action load-config-file
}
trap restore_focus EXIT

win_id() {
	niri msg -j windows | jq -r --arg a "$1" --arg t "${2:-}" \
		'first(.[] | select((.app_id == $a or ($a == "com.discord.libdiscord" and (.app_id == "discord-phoenix" or .app_id == "equibop"))) and (.title // "" | startswith($t))) | .id) // empty'
}

wait_for() {
	local id
	for _ in {1..240}; do
		id=$(win_id "$@")
		[[ -n $id ]] && echo "$id" && return
		sleep 0.25
	done
}

# Waits for each window so the next one in the same workspace opens to its right
launch() {
	local app_id=$1
	shift
	[[ -n $(win_id "$app_id") ]] && return
	niri msg action spawn -- "$@"
	wait_for "$app_id" >/dev/null
}

# A config reload inserts new named workspaces on top in reverse order
idx=1
for ws in monitor nix-config social; do
	niri msg action move-workspace-to-index --reference "$ws" "$idx"
	((idx++))
done

launch app.btop ghostty --class=app.btop -e btop
launch com.discord.libdiscord "${DISCORD:-discord-phoenix}"
launch zapfast zapfast

# Opened before the editor is placed so it ends up on its left
launch app.nix-config-term ghostty --class=app.nix-config-term

# Wait for nirinit to finish restoring its apps before placing the editor
inv=$(systemctl --user show -p InvocationID --value nirinit.service)
if [[ -n $inv ]]; then
	for _ in {1..120}; do
		journalctl --user -o cat _SYSTEMD_INVOCATION_ID="$inv" | grep -q 'restored session' && break
		sleep 1
	done
fi

# Matched by title alone so the editor can change with $EDITOR
ide_id() {
	niri msg -j windows | jq -r \
		'first(.[] | select(.app_id != "app.nix-config-term" and (.title // "" | test("^nix-config( |$)"))) | .id) // empty'
}

# Split into words: EDITOR may carry arguments
read -ra ide_cmd <<<"$EDITOR"

# nirinit skips dev.zed.Zed because spawning zeditor per saved window creates
# extra blank windows, so launch it once without paths so Zed restores its session.
if [[ ${ide_cmd[0]##*/} == zeditor || ${ide_cmd[0]##*/} == zed ]] && [[ -z $(win_id dev.zed.Zed) ]]; then
	# Zed validates its sign-in against cloud.zed.dev as it starts. Restored here
	# at login before the VPN and DNS are up, that connect fails with ENETUNREACH
	# and Zed shows as signed out, so wait for a default route first (30s cap).
	for _ in {1..60}; do
		[[ -n $(ip route show default 2>/dev/null) ]] && break
		sleep 0.5
	done
	niri msg action spawn -- "${ide_cmd[@]}"
	wait_for dev.zed.Zed >/dev/null
	for _ in {1..12}; do
		[[ -n $(ide_id) ]] && break
		sleep 0.25
	done
fi

ide=$(ide_id)
if [[ -z $ide ]]; then
	niri msg action spawn -- "${ide_cmd[@]}" "$HOME/nix-config"
	for _ in {1..240}; do
		ide=$(ide_id)
		[[ -n $ide ]] && break
		sleep 0.25
	done
fi
if [[ -n $ide ]]; then
	niri msg action move-window-to-workspace --window-id "$ide" --focus false nix-config
	niri msg action set-window-width --id "$ide" 100%
fi

# Place any remaining restored project windows onto the external monitor
~/.config/niri/scripts/external-monitor.sh now
