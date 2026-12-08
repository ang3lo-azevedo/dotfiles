#!/usr/bin/env bash
# Interactive NixOS fresh-install script for this flake.
# Usage:
#   sudo ./scripts/install.sh [--dry-run] [--host <name>]
#   curl -fsSL https://raw.githubusercontent.com/ang3lo-azevedo/dotfiles/main/scripts/install.sh | sudo bash
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/ang3lo-azevedo/dotfiles.git}"
NIX_FLAGS=(--extra-experimental-features "nix-command flakes")
DRY_RUN=false
SELECTED_HOST=""

if [[ -t 1 ]]; then
	BOLD=$'\033[1m'
	RED=$'\033[0;31m'
	GREEN=$'\033[0;32m'
	YELLOW=$'\033[0;33m'
	BLUE=$'\033[0;34m'
	RESET=$'\033[0m'
else
	BOLD="" RED="" GREEN="" YELLOW="" BLUE="" RESET=""
fi

info() { printf '%s==>%s %s\n' "$BLUE$BOLD" "$RESET" "$*"; }
ok() { printf '%s[ok]%s %s\n' "$GREEN$BOLD" "$RESET" "$*"; }
warn() { printf '%s[warn]%s %s\n' "$YELLOW$BOLD" "$RESET" "$*"; }
err() { printf '%s[err]%s %s\n' "$RED$BOLD" "$RESET" "$*" >&2; }
die() {
	err "$*"
	exit 1
}

prompt() {
	local message="$1"
	local default="${2:-}"
	local reply=""
	if [[ -n $default ]]; then
		printf '%s [%s]: ' "$message" "$default" >/dev/tty
	else
		printf '%s: ' "$message" >/dev/tty
	fi
	IFS= read -r reply </dev/tty || true
	printf '%s' "${reply:-$default}"
}

confirm() {
	local message="$1"
	local default="${2:-n}"
	local hint="y/N"
	local reply=""
	[[ $default == "y" ]] && hint="Y/n"
	printf '%s [%s]: ' "$message" "$hint" >/dev/tty
	IFS= read -r reply </dev/tty || true
	reply="${reply:-$default}"
	[[ $reply =~ ^[Yy]([Ee][Ss])?$ ]]
}

usage() {
	cat <<'EOF'
Interactive NixOS installer for ang3lo-azevedo/dotfiles.

Options:
  --host <name>   Pre-select a NixOS host from hosts/ (e.g. pc-angelo)
  --dry-run       Show all planned actions without modifying disks or /mnt
  -h, --help      Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	--dry-run)
		DRY_RUN=true
		shift
		;;
	--host)
		[[ $# -ge 2 ]] || die "--host requires a hostname argument"
		SELECTED_HOST="$2"
		shift 2
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		die "Unknown argument: $1"
		;;
	esac
done

run_cmd() {
	if $DRY_RUN; then
		printf '  %s[dry-run]%s' "$YELLOW" "$RESET"
		printf ' %q' "$@"
		printf '\n'
	else
		"$@"
	fi
}

run_git() {
	if command -v git >/dev/null 2>&1; then
		git "$@"
	else
		nix "${NIX_FLAGS[@]}" shell nixpkgs#git -c git "$@"
	fi
}

if [[ $EUID -ne 0 ]] && ! $DRY_RUN; then
	if [[ -f ${BASH_SOURCE[0]:-} ]]; then
		REEXEC_ARGS=()
		[[ -n $SELECTED_HOST ]] && REEXEC_ARGS+=(--host "$SELECTED_HOST")
		exec sudo -E REPO_URL="$REPO_URL" bash "${BASH_SOURCE[0]}" "${REEXEC_ARGS[@]}"
	fi
	die "Please run as root (e.g. curl -fsSL ... | sudo bash)"
fi

# Locate local checkout if run from inside the repo, otherwise clone to /tmp
SCRIPT_PATH="${BASH_SOURCE[0]:-}"
REPO_DIR=""
TMP_CLONE=""
if [[ -n $SCRIPT_PATH && -f $SCRIPT_PATH ]]; then
	CANDIDATE="$(cd "$(dirname "$SCRIPT_PATH")/.." && pwd)"
	if [[ -f "$CANDIDATE/flake.nix" && -d "$CANDIDATE/hosts" ]]; then
		REPO_DIR="$CANDIDATE"
	fi
fi

cleanup() {
	if [[ -n $TMP_CLONE && -d $TMP_CLONE ]]; then
		rm -rf "$TMP_CLONE"
	fi
}
trap cleanup EXIT

if [[ -z $REPO_DIR ]]; then
	TMP_CLONE="$(mktemp -d /tmp/nix-config-install.XXXXXX)"
	info "Cloning $REPO_URL (with submodules) into $TMP_CLONE..."
	run_git clone --recurse-submodules "$REPO_URL" "$TMP_CLONE"
	REPO_DIR="$TMP_CLONE"
fi

info "Using flake repository at: $REPO_DIR"

# Discover NixOS hosts (directories in hosts/ containing configuration.nix)
mapfile -t HOSTS < <(
	for d in "$REPO_DIR"/hosts/*/; do
		[[ -f "${d}configuration.nix" ]] && basename "$d"
	done | sort
)
[[ ${#HOSTS[@]} -gt 0 ]] || die "No NixOS hosts found in $REPO_DIR/hosts"

if [[ -z $SELECTED_HOST ]]; then
	printf '\n%sAvailable NixOS hosts:%s\n' "$BOLD" "$RESET"
	for i in "${!HOSTS[@]}"; do
		tag=""
		[[ -f "$REPO_DIR/hosts/${HOSTS[$i]}/disko.nix" ]] && tag=" (disko)"
		printf '  %d) %s%s\n' "$((i + 1))" "${HOSTS[$i]}" "$tag"
	done
	while true; do
		choice="$(prompt "Select host number or name" "pc-angelo")"
		if [[ $choice =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#HOSTS[@]})); then
			SELECTED_HOST="${HOSTS[$((choice - 1))]}"
			break
		elif [[ -f "$REPO_DIR/hosts/$choice/configuration.nix" ]]; then
			SELECTED_HOST="$choice"
			break
		fi
		warn "Invalid host selection: $choice"
	done
fi

[[ -f "$REPO_DIR/hosts/$SELECTED_HOST/configuration.nix" ]] ||
	die "Host '$SELECTED_HOST' does not have hosts/$SELECTED_HOST/configuration.nix"
ok "Selected host: $SELECTED_HOST"

# Disk partitioning / Disko step
DISKO_FILE="$REPO_DIR/hosts/$SELECTED_HOST/disko.nix"
PARTITION_MODE="skip"
DISKO_OVERRIDE_DEVICE=""
DISKO_OVERRIDE_LUKS_GB=""
DISKO_OVERRIDE_RAM_GB=""

if [[ -f $DISKO_FILE ]]; then
	printf '\n%sDisk setup for %s:%s\n' "$BOLD" "$SELECTED_HOST" "$RESET"
	lsblk -d -p -o NAME,SIZE,MODEL,TRAN,FSTYPE 2>/dev/null || lsblk -d -p -o NAME,SIZE,MODEL
	printf '\n  1) Run Disko with existing hosts/%s/disko.nix (WIPES target disk)\n' "$SELECTED_HOST"
	printf '  2) Run Disko on a different disk / LUKS size (updates disko.nix, WIPES disk)\n'
	printf '  3) Skip Disko (partitions already formatted and mounted at /mnt)\n'

	while true; do
		disk_choice="$(prompt "Choose disk mode [1-3]" "1")"
		case "$disk_choice" in
		1)
			PARTITION_MODE="disko-default"
			break
			;;
		2)
			PARTITION_MODE="disko-custom"
			mapfile -t DISKS < <(lsblk -d -p -n -o NAME,SIZE,MODEL | awk '{print $0}')
			[[ ${#DISKS[@]} -gt 0 ]] || die "No block devices detected"
			printf '\n%sAvailable disks:%s\n' "$BOLD" "$RESET"
			for i in "${!DISKS[@]}"; do
				printf '  %d) %s\n' "$((i + 1))" "${DISKS[$i]}"
			done
			while true; do
				dchoice="$(prompt "Select disk number or /dev/... path" "1")"
				if [[ $dchoice =~ ^[0-9]+$ ]] && ((dchoice >= 1 && dchoice <= ${#DISKS[@]})); then
					DISKO_OVERRIDE_DEVICE="$(awk '{print $1}' <<<"${DISKS[$((dchoice - 1))]}")"
					break
				elif [[ -b $dchoice ]]; then
					DISKO_OVERRIDE_DEVICE="$dchoice"
					break
				fi
				warn "Invalid disk: $dchoice"
			done
			# Prefer stable /dev/disk/by-id symlink when available
			for byid in /dev/disk/by-id/*; do
				[[ -e $byid && ! $byid =~ -part[0-9]+$ ]] || continue
				if [[ "$(readlink -f "$byid")" == "$(readlink -f "$DISKO_OVERRIDE_DEVICE")" ]]; then
					DISKO_OVERRIDE_DEVICE="$byid"
					break
				fi
			done
			mem_gb="$(awk '/MemTotal:/ {printf "%d", ($2 + 1048575) / 1048576}' /proc/meminfo 2>/dev/null || echo 32)"
			while true; do
				DISKO_OVERRIDE_RAM_GB="$(prompt "Swap size in GB (usually RAM size)" "$mem_gb")"
				[[ $DISKO_OVERRIDE_RAM_GB =~ ^[0-9]+$ ]] && ((DISKO_OVERRIDE_RAM_GB > 0)) && break
				warn "Enter a positive integer for swap size in GB."
			done
			while true; do
				DISKO_OVERRIDE_LUKS_GB="$(prompt "LUKS size in GB (empty = 100% of disk)" "")"
				[[ -z $DISKO_OVERRIDE_LUKS_GB ]] && break
				[[ $DISKO_OVERRIDE_LUKS_GB =~ ^[0-9]+$ ]] && ((DISKO_OVERRIDE_LUKS_GB > 0)) && break
				warn "Enter a positive integer for LUKS size in GB, or leave empty."
			done
			break
			;;
		3)
			PARTITION_MODE="skip"
			break
			;;
		*)
			warn "Choose 1, 2, or 3"
			;;
		esac
	done
else
	info "No disko.nix for '$SELECTED_HOST'; assuming /mnt is already partitioned and mounted."
fi

# Optional host SSH key & Secure Boot key injection (for agenix + lanzaboote)
SSH_KEY_SRC=""
SBCTL_SRC=""
if [[ $SELECTED_HOST == "pc-angelo" ]]; then
	printf '\n%sSecrets & Keys:%s\n' "$BOLD" "$RESET"
	warn "pc-angelo decrypts user/root passwords & Wi-Fi via agenix using /persist/etc/ssh/ssh_host_ed25519_key."
	while true; do
		SSH_KEY_SRC="$(prompt "Path to backed-up ssh_host_ed25519_key (leave empty to skip)" "")"
		if [[ -z $SSH_KEY_SRC || -f $SSH_KEY_SRC ]]; then
			break
		fi
		warn "File not found: $SSH_KEY_SRC"
	done

	while true; do
		SBCTL_SRC="$(prompt "Path to backed-up sbctl PKI dir (leave empty to auto-generate on boot)" "")"
		if [[ -z $SBCTL_SRC || -d $SBCTL_SRC ]]; then
			break
		fi
		warn "Directory not found: $SBCTL_SRC"
	done
fi

# Target repo path inside installed system (required by mkOutOfStoreSymlink & rebuild)
INSTALL_REPO="/mnt/home/ang3lo/nix-config"
COPY_REPO=true
if ! confirm "Install/clone nix-config into /mnt/home/ang3lo/nix-config?" "y"; then
	COPY_REPO=false
fi

# Summary before destructive actions
printf '\n%s=== Installation Plan ===%s\n' "$BOLD" "$RESET"
printf '  Host:          %s\n' "$SELECTED_HOST"
printf '  Disk mode:     %s\n' "$PARTITION_MODE"
[[ -n $DISKO_OVERRIDE_DEVICE ]] && printf '  Target disk:   %s (swap=%sG, luks=%s)\n' \
	"$DISKO_OVERRIDE_DEVICE" "$DISKO_OVERRIDE_RAM_GB" "${DISKO_OVERRIDE_LUKS_GB:-100%}"
if [[ $SELECTED_HOST == "pc-angelo" ]]; then
	printf '  SSH host key:  %s\n' "${SSH_KEY_SRC:-none (agenix secrets will need key or YubiKey re-keying)}"
	printf '  sbctl keys:    %s\n' "${SBCTL_SRC:-auto-generate (requires BIOS Setup Mode)}"
fi
printf '  Copy config:   %s\n' "$COPY_REPO"
printf '  Dry run:       %s\n\n' "$DRY_RUN"

if [[ $PARTITION_MODE != "skip" ]]; then
	warn "DESTRUCTIVE ACTION: Disko will erase the GPT partition table on the target disk!"
	if ! $DRY_RUN; then
		wipe_ack="$(prompt "Type WIPE to continue, or anything else to abort" "")"
		[[ $wipe_ack == "WIPE" ]] || die "Aborted by user."
	fi
else
	confirm "Proceed with installing onto /mnt?" "n" || die "Aborted by user."
fi

# Apply custom disko settings if chosen
if [[ $PARTITION_MODE == "disko-custom" ]]; then
	TARGET_DISKO="$REPO_DIR/hosts/$SELECTED_HOST/disko.nix"
	if [[ -f "$REPO_DIR/hosts/$SELECTED_HOST/hardware/galaxybook5/disko.nix" ]]; then
		TARGET_DISKO="$REPO_DIR/hosts/$SELECTED_HOST/hardware/galaxybook5/disko.nix"
	fi
	REL_MODULE="../../../../modules/system/disko.nix"
	[[ $TARGET_DISKO == "$REPO_DIR/hosts/$SELECTED_HOST/disko.nix" ]] &&
		REL_MODULE="../../modules/system/disko.nix"
	LUKS_EXPR="null"
	[[ -n $DISKO_OVERRIDE_LUKS_GB ]] && LUKS_EXPR="$DISKO_OVERRIDE_LUKS_GB"

	info "Updating $TARGET_DISKO..."
	if $DRY_RUN; then
		printf '  [dry-run] write %s (device=%s, ramSize=%s, luksSizeGB=%s)\n' \
			"$TARGET_DISKO" "$DISKO_OVERRIDE_DEVICE" "$DISKO_OVERRIDE_RAM_GB" "$LUKS_EXPR"
	else
		cat >"$TARGET_DISKO" <<EOF
import $REL_MODULE {
  device = "$DISKO_OVERRIDE_DEVICE";
  ramSize = $DISKO_OVERRIDE_RAM_GB;
  luksSizeGB = $LUKS_EXPR;
}
EOF
	fi
fi

# Step 1: Partition, format, and mount with Disko
if [[ $PARTITION_MODE != "skip" ]]; then
	info "Running Disko (you will be prompted for the LUKS passphrase)..."
	run_cmd nix "${NIX_FLAGS[@]}" run github:nix-community/disko -- \
		--mode disko "$DISKO_FILE"
fi

if ! $DRY_RUN && ! mountpoint -q /mnt; then
	die "/mnt is not mounted. Mount your target filesystems to /mnt first."
fi

# Step 2: Inject SSH host key & Secure Boot keys
if [[ -n $SSH_KEY_SRC ]]; then
	info "Installing SSH host key into /mnt/persist/etc/ssh and /mnt/etc/ssh..."
	for ssh_dir in /mnt/persist/etc/ssh /mnt/etc/ssh; do
		run_cmd install -d -m 0755 "$ssh_dir"
		run_cmd install -m 0600 "$SSH_KEY_SRC" "$ssh_dir/ssh_host_ed25519_key"
		if [[ -f "${SSH_KEY_SRC}.pub" ]]; then
			run_cmd install -m 0644 "${SSH_KEY_SRC}.pub" "$ssh_dir/ssh_host_ed25519_key.pub"
		fi
	done
fi

if [[ -n $SBCTL_SRC ]]; then
	info "Installing sbctl PKI bundle..."
	for sbctl_dir in /mnt/var/lib/sbctl /mnt/persist/var/lib/sbctl; do
		run_cmd install -d -m 0700 "$(dirname "$sbctl_dir")"
		run_cmd cp -a "$SBCTL_SRC" "$sbctl_dir"
	done
fi

# Step 3: Stage nix-config on target system so flake & out-of-store symlinks work
FLAKE_SOURCE="$REPO_DIR"
if $COPY_REPO; then
	info "Copying repository to $INSTALL_REPO..."
	if [[ $REPO_DIR != "$INSTALL_REPO" ]]; then
		run_cmd mkdir -p /mnt/home/ang3lo
		if [[ -e $INSTALL_REPO ]]; then
			warn "$INSTALL_REPO already exists; leaving it untouched."
		else
			run_cmd cp -a "$REPO_DIR" "$INSTALL_REPO"
		fi
	fi
	FLAKE_SOURCE="$INSTALL_REPO"
fi

# Mark any untracked edits (e.g. custom disko.nix) so git+file:// sees them
if ! $DRY_RUN; then
	run_git -C "$FLAKE_SOURCE" add -N . 2>/dev/null || true
fi

# Step 4: Build directly into /mnt/nix/store (avoids filling Live ISO RAM), then run nixos-install
BUILD_ARGS=(
	build
	--store /mnt
	--extra-substituters "auto?trusted=1"
	--impure
	--accept-flake-config
	--no-write-lock-file
	--override-input ang3lo-nur "git+file://$FLAKE_SOURCE/pkgs/ang3lo-nur"
	--override-input th3m1ghtyduck-nur "git+file://$FLAKE_SOURCE/pkgs/th3m1ghtyduck-nur"
	--override-input samsung-galaxy-book-linux-fixes "git+file://$FLAKE_SOURCE/pkgs/samsung-galaxy-book-linux-fixes"
)

info "Building NixOS system closure for #$SELECTED_HOST into /mnt..."
if $DRY_RUN; then
	run_cmd nix "${NIX_FLAGS[@]}" "${BUILD_ARGS[@]}" \
		--out-link /mnt/tmp/nix-config-install-system \
		"git+file://$FLAKE_SOURCE#nixosConfigurations.\"$SELECTED_HOST\".config.system.build.toplevel"
	run_cmd nixos-install --no-root-password --no-channel-copy --system "<built-system-path>"
else
	mkdir -p /mnt/tmp
	nix "${NIX_FLAGS[@]}" "${BUILD_ARGS[@]}" \
		--out-link /mnt/tmp/nix-config-install-system \
		"git+file://$FLAKE_SOURCE#nixosConfigurations.\"$SELECTED_HOST\".config.system.build.toplevel"
	SYSTEM_PATH="$(readlink -f /mnt/tmp/nix-config-install-system)"
	rm -f /mnt/tmp/nix-config-install-system
	rmdir /mnt/tmp 2>/dev/null || true
	info "Installing bootloader and profile..."
	nixos-install --no-root-password --no-channel-copy --system "$SYSTEM_PATH"
fi

if $COPY_REPO; then
	info "Setting ownership of /mnt/home/ang3lo to 1000:100..."
	run_cmd chown -R 1000:100 /mnt/home/ang3lo
fi

printf '\n'
ok "Installation complete!"
if [[ -z $SSH_KEY_SRC && $SELECTED_HOST == "pc-angelo" ]]; then
	warn "No SSH host key was installed, and pc-angelo sets users.mutableUsers = false."
	warn "Copy ssh_host_ed25519_key to /mnt/persist/etc/ssh/ (or re-key secrets with your YubiKey) before rebooting so you can log in."
fi
if [[ -z $SBCTL_SRC && $SELECTED_HOST == "pc-angelo" ]]; then
	warn "Secure Boot (lanzaboote): ensure BIOS Secure Boot is disabled or in Setup Mode for first boot."
fi
info "When ready, run: sudo reboot"
