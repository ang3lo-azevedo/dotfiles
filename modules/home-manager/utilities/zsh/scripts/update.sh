#!/usr/bin/env bash
cd "$HOME/nix-config" || exit

git submodule update --remote --merge \
	home/ang3lo/.config/mpv \
	pkgs/ang3lo-nur \
	pkgs/th3m1ghtyduck-nur \
	pkgs/samsung-galaxy-book-linux-fixes

updaters=(
	eglantine
	lichii
	cheezyemu
	pokedinner
	nemyu
	smiley-eglantine
	discord-phoenix
	sunbird
)

for name in "${updaters[@]}"; do
	if ! (
		cd pkgs/ang3lo-nur &&
			bash "pkgs/$name/update.sh" &&
			{ git diff --quiet -- "pkgs/$name/default.nix" || git commit -q -m "$name: bump to latest upstream release" "pkgs/$name/default.nix"; }
	); then
		echo "$name update skipped"
	fi
done

nix flake update ang3lo-nur th3m1ghtyduck-nur samsung-galaxy-book-linux-fixes --accept-flake-config
nix flake update --accept-flake-config
