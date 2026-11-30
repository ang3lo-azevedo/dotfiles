#!/usr/bin/env bash
# right-screen.sh - Build the fixed laptop screen layout in Niri
# Workspaces and widths come from the window rules in config.kdl; this only
# launches the apps in the order their columns should appear.

win_id() {
	niri msg -j windows | jq -r --arg a "$1" --arg t "${2:-}" \
		'first(.[] | select((.app_id == $a or ($a == "com.discord.libdiscord" and (.app_id == "sunbird" or .app_id == "discord-phoenix" or .app_id == "equibop"))) and (.title // "" | startswith($t))) | .id) // empty'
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
launch com.discord.libdiscord "${DISCORD:-sunbird}"
launch zapfast zapfast

# Opened before the editor is placed so it ends up on its left
launch app.nix-config-term ghostty --class=app.nix-config-term

# nirinit reopens the editor and moves its windows around by index, so the
# nix-config window is only placed after that restore is over. Its title only
# becomes "nix-config ..." once the folder loads, too late for open-on-workspace.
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

ide=$(ide_id)
if [[ -z $ide ]]; then
	# Split into words: EDITOR may carry arguments
	read -ra ide_cmd <<<"$EDITOR"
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

# nirinit moves whichever editor window it finds first, so other projects
# can land here; they belong on the external monitor
~/.config/niri/scripts/external-monitor.sh now
