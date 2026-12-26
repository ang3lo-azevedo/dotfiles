# shellcheck shell=bash
usage() {
	cat <<-'EOF'
		opencode-night init [PROJECT]
		opencode-night [--online] [--allow DOMAIN]... [--setup CMD] [--model MODEL]
		               [--rounds N] PROJECT [DURATION]

		Works through PROJECT/TASK.md on a separate clone, in a sandbox that reaches
		only llama-swap. The result lands in PROJECT as a night/* branch.

		  init         write a TASK.md template
		  --online     web search, plus GitHub and the package registries
		  --allow D    also allow this site, implies --online (*.example.com works)
		  --setup CMD  run CMD in the clone first, with network (for example "npm ci")
		  --model      default: llama-cpp/qwen4-35b-a3b#high
		  --rounds     most fresh sessions to start (default 40)
		  DURATION     anything timeout(1) takes (default 6h)
	EOF
}

die() {
	echo "opencode-night: $*" >&2
	exit 1
}

if [[ ${1:-} == init ]]; then
	task=${2:-.}/TASK.md
	[[ -e $task ]] && die "$task already exists"
	install -m 644 "$TASK_TEMPLATE" "$task"
	echo "Wrote $task"
	exit
fi

setup='' model='llama-cpp/qwen4-35b-a3b#high' rounds=40 online='' domains=$ALLOWED_DOMAINS
while [[ ${1:-} == -* ]]; do
	case $1 in
	--online)
		online=1
		shift
		continue
		;;
	--allow)
		[[ ${2:-} =~ ^(\*\.)?([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,}$ ]] || die "not a domain: ${2:-}"
		online=1 domains+=" $2"
		;;
	--setup) setup=${2:?} ;;
	--model) model=${2:?} ;;
	--rounds) rounds=${2:?} ;;
	*)
		usage
		exit 0
		;;
	esac
	shift 2
done
[[ $# -ge 1 && $# -le 2 ]] || {
	usage >&2
	exit 2
}
duration=${2:-6h}
timeout "$duration" true 2>/dev/null || die "bad duration: $duration"

repo=$(git -C "$1" rev-parse --show-toplevel) || die "$1 is not a git repository"
[[ -f $repo/TASK.md ]] || die "no TASK.md, create one with: opencode-night init $1"
grep -qE '^[[:space:]]*[-*] \[ \]' "$repo/TASK.md" || die "TASK.md has no unchecked '- [ ]' items"
base=$(git -C "$repo" rev-parse --verify HEAD) || die "the repository has no commits"
[[ -z $(git -C "$repo" status --porcelain --untracked-files=no) ]] ||
	echo "Warning: uncommitted changes are not part of the clone" >&2
[[ ! -e $repo/.gitmodules ]] || echo "Warning: submodules are not cloned" >&2

stamp=$(date +%Y%m%d-%H%M%S)
branch=night/$stamp
run=${XDG_STATE_HOME:-$HOME/.local/state}/opencode-night/$(basename "$repo")-$stamp
mkdir -p "$run"/{etc,llm,out}
chmod 700 "$run"

git clone -q --no-hardlinks --single-branch "$repo" "$run/repo"
git -C "$run/repo" remote remove origin
if ! git -C "$repo" ls-files --error-unmatch TASK.md >/dev/null 2>&1; then
	echo /TASK.md >>"$run/repo/.git/info/exclude"
fi
cp "$repo/TASK.md" "$run/repo/TASK.md"

echo "agent:x:$(id -u):$(id -g)::/home/agent:/bin/sh" >"$run/etc/passwd"
echo "127.0.0.1 localhost" >"$run/etc/hosts"

# The caller's tools, dev shell included. Only store paths exist in the sandbox.
path=$SANDBOX_PATH
IFS=: read -ra dirs <<<"$PATH"
for dir in "${dirs[@]}"; do
	dir=$(readlink -f "$dir") || continue
	[[ $dir == /nix/store/* ]] && path+=:$dir
done

sandbox=(
	bwrap --unshare-all --die-with-parent --new-session --clearenv
	--ro-bind /nix/store /nix/store
	--proc /proc --dev /dev
	--size 2147483648 --tmpfs /tmp
	--size 2147483648 --tmpfs /home/agent
	--ro-bind "$run/etc" /etc
	--symlink "$SANDBOX_SH" /bin/sh
	--symlink "$SANDBOX_ENV" /usr/bin/env
	--bind "$run/repo" /work
	--chdir /work
	--setenv HOME /home/agent
	--setenv PATH "$path"
	--setenv LANG C.UTF-8
	--setenv GIT_AUTHOR_NAME "$(git -C "$repo" config user.name || echo agent)"
	--setenv GIT_AUTHOR_EMAIL "$(git -C "$repo" config user.email || echo agent@localhost)"
)
for var in PKG_CONFIG_PATH NIX_CFLAGS_COMPILE NIX_LDFLAGS; do
	[[ -z ${!var:-} ]] || sandbox+=(--setenv "$var" "${!var}")
done

limited=(systemd-run --user --scope --quiet -p MemoryMax=8G -p MemorySwapMax=1G -p TasksMax=2048)

if [[ -n $setup ]]; then
	echo "Setup: $setup"
	cp -L /etc/resolv.conf "$run/etc/resolv.conf"
	"${limited[@]}" "${sandbox[@]}" --share-net \
		--setenv SSL_CERT_FILE "$CA_BUNDLE" \
		--setenv NIX_SSL_CERT_FILE "$CA_BUNDLE" --setenv NODE_EXTRA_CA_CERTS "$CA_BUNDLE" \
		-- "$SANDBOX_SH" -c "$setup" </dev/null 2>&1 | tee "$run/setup.log" ||
		die "setup failed, see $run/setup.log"
fi

echo "Loading the model"
id=${model#*/}
curl -sSf -m 600 -o /dev/null "$LLAMA_URL/v1/chat/completions" \
	-H 'Content-Type: application/json' \
	-d "{\"model\":\"${id%%#*}\",\"max_tokens\":1,\"messages\":[{\"role\":\"user\",\"content\":\"hi\"}]}" ||
	die "llama-swap cannot serve ${id%%#*} (docked? external disk mounted?)"

socat -d0 "UNIX-LISTEN:$run/llm/llm.sock,fork,mode=600" "TCP:${LLAMA_URL#http://}" &
helpers=($!)
trap 'kill "${helpers[@]}" 2>/dev/null || true' EXIT

config=$CONFIG_OFFLINE
network=()
if [[ -n $online ]]; then
	config=$CONFIG_ONLINE
	for domain in $domains; do
		domain=${domain//./\\.}
		echo "^${domain/#\*/.+}\$"
	done >"$run/allowed-domains"
	port=$(shuf -i 20000-32000 -n 1)
	cat >"$run/proxy.conf" <<-EOF
		Listen 127.0.0.1
		Port $port
		Allow 127.0.0.1
		LogFile "$run/proxy.log"
		LogLevel Connect
		Filter "$run/allowed-domains"
		FilterType ere
		FilterDefaultDeny Yes
		ConnectPort 443
	EOF
	tinyproxy -d -c "$run/proxy.conf" >/dev/null &
	helpers+=($!)
	sleep 1
	kill -0 "${helpers[-1]}" 2>/dev/null || die "the proxy did not start, see $run/proxy.log"
	socat -d0 "UNIX-LISTEN:$run/llm/proxy.sock,fork,mode=600" "TCP:127.0.0.1:$port" &
	helpers+=($!)
	socat -d0 "UNIX-LISTEN:$run/llm/searxng.sock,fork,mode=600" "TCP:${SEARXNG_URL#http://}" &
	helpers+=($!)

	network=(--setenv ONLINE 1 --setenv SEARXNG_PORT "${SEARXNG_URL##*:}")
	for var in http_proxy https_proxy HTTP_PROXY HTTPS_PROXY; do
		network+=(--setenv "$var" http://127.0.0.1:3128)
	done
	for var in no_proxy NO_PROXY; do
		network+=(--setenv "$var" "localhost,127.0.0.1")
	done
	for var in SSL_CERT_FILE NIX_SSL_CERT_FILE NODE_EXTRA_CA_CERTS GIT_SSL_CAINFO; do
		network+=(--setenv "$var" "$CA_BUNDLE")
	done
fi
# Ctrl-C ends the agent, and what it did so far is still collected below
trap : INT

echo "Running for at most $duration, log: $run/log"
status=0
systemd-inhibit --what=idle:sleep --who=opencode-night --why="unattended run" \
	timeout --foreground --kill-after=30 "$duration" \
	"${limited[@]}" "${sandbox[@]}" \
	--ro-bind "$run/llm" /run/llm \
	--ro-bind "$config" /home/agent/.config/opencode/opencode.json \
	--setenv OPENCODE_DISABLE_AUTOUPDATE 1 \
	--setenv OPENCODE_DISABLE_MODELS_FETCH 1 \
	--setenv LLAMA_PORT "${LLAMA_URL##*:}" \
	"${network[@]}" \
	--setenv MODEL "$model" --setenv ROUNDS "$rounds" \
	-- "$SANDBOX_SH" "$AGENT_SCRIPT" </dev/null 2>&1 | tee -i "$run/log" || status=$?
[[ $status != 124 ]] || echo "Time limit reached"

# The agent could have planted commands in the clone's git config, so git only
# runs on that clone inside the sandbox. Out here a bundle is plain data.
"${sandbox[@]}" --bind "$run/out" /out \
	--setenv GIT_COMMITTER_NAME "$(git -C "$repo" config user.name || echo agent)" \
	--setenv GIT_COMMITTER_EMAIL "$(git -C "$repo" config user.email || echo agent@localhost)" \
	--setenv BASE "$base" --setenv SUBJECT "Night run $stamp" \
	-- "$SANDBOX_SH" "$COLLECT_SCRIPT" </dev/null || die "could not collect the changes, they are in $run/repo"

echo
echo "Task notes: $run/repo/TASK.md"
bundle=$run/out/result.bundle
if [[ ! -f $bundle || -L $bundle ]]; then
	echo "The agent changed nothing"
	exit
fi
git -C "$repo" -c fetch.fsckObjects=true fetch -q --no-tags --no-recurse-submodules \
	--no-write-fetch-head "$bundle" "HEAD:refs/heads/$branch"
git -C "$repo" --no-pager diff --stat "$base" "$branch"
echo "Review: git -C $repo diff $base $branch"
