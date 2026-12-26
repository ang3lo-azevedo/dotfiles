# shellcheck shell=bash
# Runs inside the sandbox

# Clients skip the proxy for loopback, which in here is not the host's. Bridge the
# allowed host ports through the proxy so 127.0.0.1 URLs keep working.
auth=${HTTP_PROXY#*://}
port=${auth##*:}
# The user name is the whole command line, which overflows socat's header buffer.
# Only the password is checked.
auth=${auth%@*}
auth=srt:${auth##*:}
for bridge in $BRIDGE_PORTS; do
	socat -d0 "TCP-LISTEN:$bridge,bind=127.0.0.1,fork,reuseaddr" \
		"PROXY:localhost:127.0.0.1:$bridge,proxyport=$port,proxyauth=$auth" </dev/null &
done

mkdir -p "$HOME/.config/opencode/themes"
[[ -z ${CONFIG_opencode:-} ]] || ln -s "$CONFIG_opencode" "$HOME/.config/opencode/opencode.json"
[[ -z ${CONFIG_cli:-} ]] || ln -s "$CONFIG_cli" "$HOME/.config/opencode/cli.json"
[[ -z ${CONFIG_stylix:-} ]] || ln -s "$CONFIG_stylix" "$HOME/.config/opencode/themes/stylix.json"

# acp has no --standalone and always wants a background server. Register that one in
# the throwaway home, so no other sandbox looks for it.
if [[ ${1:-} == acp ]]; then
	unset XDG_STATE_HOME
	exec opencode "$@"
fi
exec opencode --standalone "$@"
