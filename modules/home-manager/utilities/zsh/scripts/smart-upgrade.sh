#!/usr/bin/env bash
repo="$HOME/nix-config"
flake="git+file://$repo?submodules=1"
gc_tmp="$(mktemp -d)"
cleanup() {
	rm -rf "$gc_tmp"
}
trap cleanup EXIT

sudo -v

git -C "$repo" pull
nix-config-update
(cd "$repo" && pre-commit run --all-files) || true
git -C "$repo" add -N . 2>/dev/null || true

read -r target_sys sys_drv < <(
	nix eval --json --accept-flake-config "$flake#nixosConfigurations.pc-angelo.config.system.build.toplevel" \
		--apply 'p: [p.outPath p.drvPath]' | jq -r '@tsv'
)
read -r target_hm hm_drv < <(
	nix eval --json --accept-flake-config "$flake#homeConfigurations.ang3lo.activationPackage" \
		--apply 'p: [p.outPath p.drvPath]' | jq -r '@tsv'
)

current_sys="$(readlink -f /run/current-system 2>/dev/null || true)"
hm_profiles="${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles"
current_hm="$(readlink -f "$hm_profiles/home-manager" 2>/dev/null || true)"

if [ "$target_sys" != "$current_sys" ]; then
	nix build --accept-flake-config --keep-going --out-link "$gc_tmp/sys" --log-format internal-json -v "${sys_drv}^out" 2>&1 | nom --json
	sudo nixos-rebuild switch --store-path "$target_sys"
	if [ -n "$current_sys" ] && [ -e "$current_sys" ]; then
		nvd diff "$current_sys" "$target_sys"
	fi
else
	echo "nixos: up to date"
fi

if [ "$target_hm" != "$current_hm" ]; then
	if [ "$(readlink "$HOME/.nix-profile" 2>/dev/null || true)" = "/etc/profiles/per-user/ang3lo" ]; then
		ln -sfn "$HOME/.local/state/nix/profile" "$HOME/.nix-profile"
	fi
	mkdir -p "$hm_profiles"
	nix build --accept-flake-config --out-link "$gc_tmp/hm" --log-format internal-json -v "${hm_drv}^out" 2>&1 | nom --json
	if [ -e "$target_hm/gen-version" ]; then
		nix-env --profile "$hm_profiles/home-manager" --set "$target_hm"
		HOME_MANAGER_BACKUP_EXT="hm-backup" "$target_hm/activate" --driver-version 1
	else
		HOME_MANAGER_BACKUP_EXT="hm-backup" "$target_hm/activate"
	fi
	if [ -n "$current_hm" ] && [ -e "$current_hm" ]; then
		nvd diff "$current_hm" "$target_hm"
	fi
else
	echo "home-manager: up to date"
fi
