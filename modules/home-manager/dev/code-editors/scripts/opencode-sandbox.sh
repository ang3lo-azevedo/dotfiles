# shellcheck shell=bash
die() {
	echo "opencode-sandbox: $*" >&2
	exit 1
}

# The current directory is the only project the agent can see and change
project=$(realpath .)
home=$(realpath "$HOME")
[[ $home/ != "$project"/* ]] || die "start it inside a project, not in $project"
[[ $project != "$home"/.* ]] || die "refusing to open a hidden folder of your home: $project"

mkdir -p "$SANDBOX_STATE"/{data,state,cache,run,locks}

# srt covers protected names that do not exist with empty read-only placeholders. They
# stay behind when it gets killed, so clear them unless another sandbox is using them.
exec {lock}>"$SANDBOX_STATE/locks/$(sha256sum <<<"$project" | cut -c1-16)"
if flock -xn "$lock"; then
	for name in .bash_profile .bashrc .gitconfig .gitmodules .idea .mcp.json .profile \
		.ripgreprc .vscode .zprofile .zshrc; do
		if [[ -f $name && ! -L $name && ! -s $name && $(stat -c %a "$name") == 444 ]]; then
			rm -f "$name"
		fi
	done
	[[ ! -d .claude || -L .claude ]] || rmdir --ignore-fail-on-non-empty .claude
fi
flock -s "$lock"

# Home is hidden, so its profile links are too: hand over what they point to
path=$PATH
IFS=: read -ra dirs <<<"$path"
path=''
for dir in "${dirs[@]}"; do
	dir=$(readlink -f "$dir") || continue
	[[ $dir == /nix/store/* ]] && path+=${path:+:}$dir
done

for var in user.name user.email; do
	value=$(git config "$var" || true)
	[[ -z $value ]] || case $var in
	user.name) export GIT_AUTHOR_NAME=$value GIT_COMMITTER_NAME=$value ;;
	user.email) export GIT_AUTHOR_EMAIL=$value GIT_COMMITTER_EMAIL=$value ;;
	esac
done

vars=(
	HOME="$HOME" USER="$USER" PATH="$path" TERM="${TERM:-dumb}" COLORTERM="${COLORTERM:-}"
	LANG="${LANG:-C.UTF-8}" LOCALE_ARCHIVE="${LOCALE_ARCHIVE:-}"
	XDG_DATA_HOME="$SANDBOX_STATE/data" XDG_STATE_HOME="$SANDBOX_STATE/state"
	XDG_CACHE_HOME="$SANDBOX_STATE/cache"
	OPENCODE_DISABLE_AUTOUPDATE=1
	BRIDGE_PORTS="$BRIDGE_PORTS"
)
for file in opencode.json cli.json themes/stylix.json; do
	source=$(readlink -f "$HOME/.config/opencode/$file") || continue
	[[ $source == /nix/store/* ]] && vars+=("CONFIG_$(basename "$file" .json)=$source")
done
for var in "${!GIT_AUTHOR_@}" "${!GIT_COMMITTER_@}" PKG_CONFIG_PATH NIX_CFLAGS_COMPILE NIX_LDFLAGS; do
	[[ -z ${!var:-} ]] || vars+=("$var=${!var}")
done

# A clean environment: exported API keys would otherwise come along
exec env -i "${vars[@]}" TMPDIR="$SANDBOX_STATE/run" "$SRT" --settings "$SRT_SETTINGS" -- "$INNER" "$@"
