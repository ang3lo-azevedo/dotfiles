{
  config,
  lib,
  pkgs,
  ...
}: let
  # Match llama-swap's --ctx-size. llama-server rejects larger requests instead of
  # truncating them, and opencode then loops re-reading the same file. All three
  # reason before answering, so the output allowance is large.
  limit = context: {
    inherit context;
    output = 16384;
  };

  # Without these opencode offers low, medium and high for every model, but Qwen4's
  # chat template has no medium and llama-server answers it with a 400. Leaving the
  # variant unset means high.
  qwen4Variants = lib.genAttrs ["none" "low" "high" "xhigh"] (reasoningEffort: {
    inherit reasoningEffort;
  });

  # MiniCPM5's template only switches thinking on or off
  minicpm5Variants =
    lib.mapAttrs (_: enable_thinking: {
      chat_template_kwargs = {inherit enable_thinking;};
    }) {
      none = false;
      thinking = true;
    };

  # Nobody can answer a prompt at night, so nothing asks. The sandbox is what
  # protects the machine, not these permissions.
  mkNightConfig = online:
    pkgs.writeText "opencode-night.json" (builtins.toJSON (
      lib.recursiveUpdate config.programs.opencode.settings {
        permission = {
          "*" = "allow";
          question = "deny";
          webfetch =
            if online
            then "allow"
            else "deny";
          websearch = "deny";
        };
        agent.build.steps = 150;
        mcp.searxng.enabled = online;
      }
    ));

  searxngUrl = "http://127.0.0.1:29483";

  # What the sandboxes may reach. Anything listed here is also a way out for the
  # project's code.
  allowedDomains = [
    "github.com"
    "api.github.com"
    "codeload.github.com"
    "*.githubusercontent.com"
    "registry.npmjs.org"
    "pypi.org"
    "files.pythonhosted.org"
    "crates.io"
    "*.crates.io"
    "proxy.golang.org"
    "sum.golang.org"
  ];

  voiceWhisperModel = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin";
    sha256 = "394221709cd5ad1f40c46e6031ca61bce88931e6e088c188294c6d5a55ffa7e2";
  };

  voicePiperBase = "https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/ryan/high";
  voicePiperModel = pkgs.fetchurl {
    url = "${voicePiperBase}/en_US-ryan-high.onnx";
    sha256 = "b3990d7606e183ec8dbfba70a4607074f162de1a0c412e0180d1ff60bb154eca";
  };
  voicePiperConfig = pkgs.fetchurl {
    url = "${voicePiperBase}/en_US-ryan-high.onnx.json";
    sha256 = "04c0ni1qb8jw7p6l1fb47i81njgzqh7xaj8dpyzb8p1i127vkly6";
  };

  opencodeNight = pkgs.writeShellApplication {
    name = "opencode-night";
    runtimeInputs = with pkgs; [bubblewrap coreutils curl git gnugrep socat systemd tinyproxy];
    runtimeEnv = {
      LLAMA_URL = "http://127.0.0.1:8081";
      SEARXNG_URL = searxngUrl;
      ALLOWED_DOMAINS = lib.concatStringsSep " " allowedDomains;
      CONFIG_OFFLINE = mkNightConfig false;
      CONFIG_ONLINE = mkNightConfig true;
      TASK_TEMPLATE = ./scripts/opencode-night-task.md;
      AGENT_SCRIPT = ./scripts/opencode-night-agent.sh;
      COLLECT_SCRIPT = ./scripts/opencode-night-collect.sh;
      CA_BUNDLE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
      SANDBOX_SH = lib.getExe pkgs.bash;
      SANDBOX_ENV = lib.getExe' pkgs.coreutils "env";
      SANDBOX_PATH = lib.makeBinPath (with pkgs; [
        config.programs.opencode.package
        bash
        coreutils
        diffutils
        findutils
        gawk
        git
        gnugrep
        gnused
        ripgrep
        socat
      ]);
    };
    text = builtins.readFile ./scripts/opencode-night.sh;
  };

  sandboxState = "${config.xdg.stateHome}/opencode-sandbox";
  # llama-swap and SearXNG
  sandboxPorts = ["8081" "29483"];

  sandboxSettings = pkgs.writeText "opencode-sandbox.json" (builtins.toJSON {
    network = {
      allowedDomains = map (port: "127.0.0.1:${port}") sandboxPorts ++ allowedDomains;
      deniedDomains = [];
    };
    filesystem = {
      # Everything is readable by default, so hide whole trees and reopen the project
      denyRead = [config.home.homeDirectory "/mnt" "/run" "/tmp" "/var"];
      # run holds srt's own proxy sockets, which would otherwise sit in the hidden /tmp
      allowRead = ["." "${sandboxState}/run"];
      allowWrite = ["."] ++ map (dir: "${sandboxState}/${dir}") ["data" "state" "cache"];
      denyWrite = [];
    };
  });

  # Keeps its own sessions and logins: opencode stores the cloud tokens next to the
  # sessions, where any command it runs could read them.
  opencodeSandbox = pkgs.writeShellApplication {
    name = "opencode-sandbox";
    runtimeInputs = with pkgs; [coreutils git util-linux];
    runtimeEnv = {
      SANDBOX_STATE = sandboxState;
      BRIDGE_PORTS = lib.concatStringsSep " " sandboxPorts;
      SRT = lib.getExe pkgs.sandbox-runtime;
      SRT_SETTINGS = sandboxSettings;
      INNER = lib.getExe (pkgs.writeShellApplication {
        name = "opencode-sandbox-inner";
        runtimeInputs = [config.programs.opencode.package pkgs.coreutils pkgs.socat];
        text = builtins.readFile ./scripts/opencode-sandbox-inner.sh;
      });
    };
    text = builtins.readFile ./scripts/opencode-sandbox.sh;
  };
in {
  home.packages = [
    opencodeNight
    opencodeSandbox
    # @renjfk/opencode-voice calls whisper-cli, sox, play, piper and pactl.
    # pactl switches sox to PipeWire's PulseAudio layer and lists mics.
    pkgs.whisper-cpp-vulkan
    pkgs.sox
    pkgs.pulseaudio
    pkgs.piper-tts
  ];

  xdg = {
    configFile."opencode/AGENTS.md".source = ./agent-style.md;
    dataFile = {
      "whisper-cpp/ggml-large-v3-turbo-q5_0.bin".source = voiceWhisperModel;
      "piper-voices/en_US-ryan-high.onnx".source = voicePiperModel;
      "piper-voices/en_US-ryan-high.onnx.json".source = voicePiperConfig;
    };
  };

  programs.opencode = {
    enable = true;

    # stylix generates the "stylix" theme but wires it through tui.json, which
    # OpenCode 2 ignores (and warns about). Select the generated theme through
    # cli.json instead, and drop the dead tui block so the warning stops.
    cli = {
      theme = "stylix";
      # ctrl+r records voice prompts, /rename stays available
      keybinds.session_rename = "none";
      plugins = [
        {
          package = "@renjfk/opencode-voice";
          options = {
            endpoint = "http://127.0.0.1:8081/v1";
            model = "qwen4-35b-a3b";
            # Qwen4 reasons by default and shares llama-server's single slot
            reasoningEffort = "none";
          };
        }
      ];
    };
    tui = lib.mkForce {};

    settings = {
      # opencode's own web search goes through hosted services such as Exa
      permission.websearch = "deny";
      mcp.searxng = {
        type = "local";
        command = [(lib.getExe pkgs.mcp-searxng)];
        environment.SEARXNG_URL = searxngUrl;
      };

      compaction = {
        # llama-server has a single slot, so a summary made in the background would
        # hold up the agent's own requests
        background = false;
        # Tokens left free when compaction starts. New text is counted as 4 characters
        # per token, which undercounts code, so leave more than the default 16k.
        buffer = 24000;
      };

      # local llama-swap as an OpenAI-compatible provider, so the models show up in
      # opencode alongside the cloud ones
      provider.llama-cpp = {
        npm = "@ai-sdk/openai-compatible";
        name = "llama.cpp (local)";
        options.baseURL = "http://127.0.0.1:8081/v1";
        models = {
          qwen4-35b-a3b = {
            name = "Qwen4 35B (abliterated)";
            limit = limit 131072;
            variants = qwen4Variants;
          };
          "minicpm5-15b-a2.5b" = {
            name = "MiniCPM5 15B-A2.5B (abliterated, undocked)";
            limit = limit 131072;
            variants = minicpm5Variants;
          };
        };
      };
    };
  };
}
