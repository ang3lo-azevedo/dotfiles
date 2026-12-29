{
  config,
  pkgs,
  lib,
  ...
}: let
  egpuDevice = "0x7590"; # RX 9060 XT (Navi 44), the only 16 GB card
  egpuName = "RX 9060 XT"; # how llama-server --list-devices names it

  port = 8081; # open-webui already has 8080

  # Qwen4 35B-A3B is a Mixture of Experts with ~3B parameters active per token, so
  # it stays fast with part of it outside the 16 GB eGPU. The Heretic v3 builds
  # refuse ~1% of prompts and leave the routed experts and MTP head untouched.
  # It uses a Q8_0 per-layer embedding table instead of the shipped IQ4_NL one:
  # it is memory-mapped and only a few rows are read per token, so the bigger
  # table costs disk space and nothing else.
  bigModel = "qwen4-35b-a3b"; # docked default
  # Undocked fallback: no eGPU and no external disk, so it has to fit the internal
  # disk and run on the iGPU out of shared RAM. MiniCPM5 is a MoE with 2.5B active,
  # so each token reads a third of what a dense 8B does.
  smallModel = "minicpm5-15b-a2.5b";

  defaultEnvFile = "/run/open-webui-default.env";

  # The internal disk is nearly full, so the big models live on the external NVMe.
  # activeDir is a fixed bind mount that the reconcile points at the external
  # store when docked and at a small internal store otherwise, so llama-swap's
  # config never changes when the disk comes and goes.
  extUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa"; # WD_BLACK SN7100 in the TB enclosure
  extRoot = "/mnt/external";
  extStore = "${extRoot}/llm";
  modelsRoot = "/var/lib/llm-models";
  activeDir = "${modelsRoot}/active";
  fallbackDir = "${modelsRoot}/fallback"; # internal, holds only the small model

  reconcile = pkgs.writeShellApplication {
    name = "llm-reconcile";
    runtimeInputs = [pkgs.systemd pkgs.util-linux pkgs.coreutils pkgs.curl];
    runtimeEnv = {
      EGPU_DEVICE = egpuDevice;
      BIG_MODEL = bigModel;
      SMALL_MODEL = smallModel;
      DEFAULT_ENV_FILE = defaultEnvFile;
      WEBUI_HEALTH_URL = "http://127.0.0.1:8080/health";
      EXT_UUID = extUuid;
      EXT_ROOT = extRoot;
      EXT_STORE = extStore;
      ACTIVE_DIR = activeDir;
      FALLBACK_DIR = fallbackDir;
      STORE_MARKER = "/run/llm-active-store";
    };
    text = builtins.readFile ./llama-cpp/scripts/reconcile.sh;
  };

  # nixpkgs' b12977 loads Qwen4's MTP draft head but never engages it.
  #
  # ROCm instead of Vulkan on the RX 9060 XT is the one alternative worth
  # revisiting. The flash attention op that Qwen4's sparse layers need has open
  # HIP PRs (#33992, #35400) and no Vulkan one, so long prompts could read
  # faster. It means a second llama.cpp build, since the iGPU still needs Vulkan,
  # and ROCm is a huge, slow build in Nix, so it waits until those PRs land.
  llamaCppTag = "b13590";

  # Since b13265 the Vulkan backend compiles its shaders at runtime with a bundled
  # shaderc, which CMake would download at configure time. These are the pins
  # from ggml/src/ggml-vulkan/cmake/shaderc/sources.json at that tag, laid out
  # the way upstream's own .devops/nix/package.nix does it.
  shadercArchives = lib.mapAttrs (_: pkgs.fetchurl) {
    shaderc = {
      url = "https://codeload.github.com/google/shaderc/tar.gz/b64fd42c4a2a9d501c47aca5d3571f7673a5e9cc";
      sha256 = "b0f73c2f50df5f24e78fae6d04f1e95131c65ea3ea13fd8998a317a5d632a51f";
    };
    glslang = {
      url = "https://codeload.github.com/KhronosGroup/glslang/tar.gz/e1b562a8bed273a02f30b59b66a5d499793cede5";
      sha256 = "907174a24713c6202c146f164bf81783f1fbc79c8cb821a30f18f159eb980312";
    };
    spirv-tools = {
      url = "https://codeload.github.com/KhronosGroup/SPIRV-Tools/tar.gz/ef96ed763b43b59b33b31b362f09a02b729fa1c9";
      sha256 = "82c62146083fd558735a3171cf97cfc47903ca7d368482e87f94bd44883c0f00";
    };
    spirv-headers = {
      url = "https://codeload.github.com/KhronosGroup/SPIRV-Headers/tar.gz/04fd3caa1e8267e4d95c806cad901181728e1006";
      sha256 = "392f4801409aad9c4f1b77745f179952fd6264e4c8bd0fc1bc45dfa6807bf6d0";
    };
  };
  shadercSources = pkgs.runCommand "ggml-vulkan-shaderc-sources" {
    SHADERC = shadercArchives.shaderc;
    GLSLANG = shadercArchives.glslang;
    SPIRV_TOOLS = shadercArchives.spirv-tools;
    SPIRV_HEADERS = shadercArchives.spirv-headers;
  } (builtins.readFile ./llama-cpp/scripts/shaderc-sources.sh);

  llamaCpp = pkgs.llama-cpp-vulkan.overrideAttrs (old: {
    version = "1.2.0-${llamaCppTag}";
    src = pkgs.fetchFromGitHub {
      owner = "ggml-org";
      repo = "llama.cpp";
      tag = llamaCppTag;
      hash = "sha256-vWvK27treRlw8VYQukXPWZXzPcwwXKRqQvoABl7csgw=";
    };
    npmDepsHash = "sha256-DTRhawes52okfj8z8F5fhrU7KeAOUoxyAcb1xaaRyiw=";
    cmakeFlags = old.cmakeFlags ++ [(lib.cmakeFeature "GGML_VULKAN_SHADERC_SOURCE_DIR" "${shadercSources}")];
  });

  llamaServe = pkgs.writeShellApplication {
    name = "llama-serve";
    # Vulkan runs on the Lunar Lake iGPU and the RX 9060 XT alike, so local
    # inference keeps working whether or not the eGPU is plugged in
    runtimeInputs = [llamaCpp pkgs.gawk];
    runtimeEnv.EGPU_NAME = egpuName;
    text = builtins.readFile ./llama-cpp/scripts/llama-serve.sh;
  };

  mkModel = {
    name,
    file,
    ctx,
    flags,
  }: {
    inherit name;
    # An idle model fills the eGPU and pushes mpv onto the iGPU
    ttl = 15 * 60;
    cmd = lib.concatStringsSep " " [
      (lib.getExe llamaServe)
      "--port \${PORT}"
      "--model ${activeDir}/${file}"
      # the q8_0 KV cache halves KV memory, which is what makes room for the context
      "--ctx-size ${toString ctx} --flash-attn on --cache-type-k q8_0 --cache-type-v q8_0"
      # one user, and each extra slot reserves its own KV cache
      "--parallel 1"
      # The default picked 2 threads for the CPU-side experts (30 vs 39 tok/s).
      # 8 is no faster than the 4 P-cores.
      "--threads 4"
      "--no-webui"
      flags
    ];
  };

  # Qwen's settings for thinking mode, which Qwen4 uses by default
  qwen4Sampling = "--temp 1.0 --top-p 0.95 --top-k 20 --min-p 0";
in {
  # Stable mountpoint for the external drive (shared by the models and games),
  # independent of udisks session automounts. nofail keeps boot clean when absent.
  fileSystems.${extRoot} = {
    device = "/dev/disk/by-uuid/${extUuid}";
    fsType = "ext4";
    # x-gvfs-show keeps /mnt mounts visible in Nautilus
    options = ["nofail" "noauto" "x-systemd.device-timeout=5s" "x-gvfs-show" "x-gvfs-name=External"];
  };

  services = {
    # llama-swap starts the llama-server of whichever model a request names and
    # stops the previous one, since a second model cannot fit beside Qwen4
    llama-swap = {
      enable = true;
      inherit port;
      listenAddress = "127.0.0.1";
      settings = {
        # cold loads read ~20 GB from the external disk
        healthCheckTimeout = 300;
        models = {
          # Unsloth UD quant: the best general-text perplexity of the builds that
          # fit (4.92 vs 5.08). ~4 GB of experts stay on the CPU.
          ${bigModel} = mkModel {
            name = "Qwen4 35B-A3B (abliterated)";
            file = "Qwen4-35B-A3B-Uncensored-Heretic-v3-UD-Q3_K_XL-00001-of-00002.gguf";
            # 128k: 34 tok/s on prose, 47 on code, 503 tok/s prompt reading
            ctx = 131072;
            flags = lib.concatStringsSep " " [
              # Long prompts copy the CPU-side experts over Thunderbolt once per
              # batch, so 2048-token batches read a 14k prompt ~2x faster
              "--batch-size 2048 --ubatch-size 2048"
              # Two drafted tokens beat three here: prose accepts fewer of them.
              # Keep the draft context's physical batch smaller to spare VRAM beside
              # compositor buffers on the eGPU and shrink draft prefill submissions.
              "--spec-type draft-mtp --spec-draft-n-max 2 --spec-draft-n-ubatch 512"
              # Keep the vision projector on CPU so it does not evict experts or KV from VRAM
              "--mmproj ${activeDir}/mmproj-Qwen4-35B-A3B-BF16.gguf --no-mmproj-offload"
              qwen4Sampling
            ];
          };
          # SC117 abliterated FIT quant: refusals 0.5%, KLD 0.016. ~28 tok/s on the
          # iGPU, where a dense 8B manages 16.
          ${smallModel} = mkModel {
            name = "MiniCPM5 15B-A2.5B (abliterated, undocked)";
            file = "MiniCPM5-15B-A2.5B-abliterated-FIT-Q4_K_M.gguf";
            # Only 2 KV heads, so 128k is ~1.9 GB of KV. Prompts read at ~310
            # tok/s on the iGPU, so a full context takes ~7 minutes to fill.
            ctx = 131072;
            # OpenBMB's thinking-mode settings
            flags = "--temp 1.0 --top-p 0.95 --min-p 0";
          };
        };
      };
    };

    # drm card add/remove fire on eGPU hotplug, the block rule on the external NVMe
    # appearing or leaving. Either way, re-run the reconcile.
    udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="drm", KERNEL=="card[0-9]*", RUN+="${pkgs.systemd}/bin/systemctl --no-block start llm-reconcile.service"
      ACTION=="remove", SUBSYSTEM=="drm", KERNEL=="card[0-9]*", RUN+="${pkgs.systemd}/bin/systemctl --no-block start llm-reconcile.service"
      ACTION=="add", SUBSYSTEM=="block", ENV{ID_FS_UUID}=="${extUuid}", RUN+="${pkgs.systemd}/bin/systemctl --no-block start llm-reconcile.service"
      ACTION=="remove", SUBSYSTEM=="block", ENV{ID_FS_UUID}=="${extUuid}", RUN+="${pkgs.systemd}/bin/systemctl --no-block start llm-reconcile.service"
    '';

    # Local chat UI on http://127.0.0.1:8080 wired to llama-swap above
    open-webui = {
      enable = true;
      # the reconcile rewrites DEFAULT_MODELS here on eGPU hotplug
      environmentFile = defaultEnvFile;
      environment = {
        # llama-swap speaks the OpenAI API, and needs no key
        ENABLE_OLLAMA_API = "False";
        ENABLE_OPENAI_API = "True";
        OPENAI_API_BASE_URL = "http://127.0.0.1:${toString port}/v1";
        OPENAI_API_KEY = "local";
        ANONYMIZED_TELEMETRY = "False";
        # single user on localhost, so skip the account wall
        WEBUI_AUTH = "False";
        # env wins over the on-disk config, so DEFAULT_MODELS applies on every start
        ENABLE_PERSISTENT_CONFIG = "False";
        # No TASK_MODEL: a separate model for titles and search queries ends up on
        # the CPU and was ~7x slower than reusing the loaded chat model.
        # Embed on the CPU inside open-webui (empty engine = sentence-transformers).
        # On the GPU the embedder would evict Qwen4, which takes ~40 s to reload.
        RAG_EMBEDDING_ENGINE = "";
        RAG_EMBEDDING_MODEL = "BAAI/bge-m3";
        # standard architecture, so no code from the model repo needs to run
        RAG_EMBEDDING_MODEL_TRUST_REMOTE_CODE = "False";
        # Keyword plus vector retrieval, reordered by a multilingual reranker on the
        # CPU. Only documents use it, web results go straight to the model.
        ENABLE_RAG_HYBRID_SEARCH = "True";
        RAG_RERANKING_MODEL = "BAAI/bge-reranker-v2-m3";
        # open-webui appends format=json
        ENABLE_WEB_SEARCH = "True";
        WEB_SEARCH_ENGINE = "searxng";
        SEARXNG_QUERY_URL = "http://127.0.0.1:${toString config.services.searx.settings.server.port}/search?q=<query>";
        # each hit is only a title, link and snippet, so more of them cost little
        WEB_SEARCH_RESULT_COUNT = "8";
        # uncapped by default, and a few long pages overflow the context, which
        # llama-server rejects instead of truncating
        WEB_FETCH_MAX_CONTENT_LENGTH = "12000";
        # no timeout by default, so one dead site can hold an answer for minutes
        WEB_LOADER_TIMEOUT = "10";
        # Summarize older turns before hitting --ctx-size (131072) and reuse the
        # loaded model (unset MODEL) so VRAM is not evicted
        ENABLE_CONTEXT_COMPACTION = "True";
        CONTEXT_COMPACTION_TOKEN_THRESHOLD = "72000";
        # pyodide runs the model's Python as WebAssembly in the browser, never on the host
        ENABLE_CODE_INTERPRETER = "True";
        CODE_INTERPRETER_ENGINE = "pyodide";
        # Search and code start on, since the model only calls them when needed. The
        # other builtin tools are off: their schemas cost ~5.6k tokens per message.
        DEFAULT_MODEL_METADATA = builtins.toJSON {
          defaultFeatureIds = ["web_search" "code_interpreter"];
          builtinTools = lib.genAttrs [
            "knowledge"
            "chats"
            "subagents"
            "notes"
            "channels"
            "skills"
            "tools"
            "tasks"
            "automations"
            "calendar"
            "notifications"
            "user_input"
          ] (_: false);
        };
        # open-webui 0.13.4 strips DEFAULT_MODEL_PARAMS.system in apply_params_to_form_data.
        # DEFAULT_INTERFACE_SETTINGS feeds the UI's system message directly.
        DEFAULT_INTERFACE_SETTINGS = builtins.toJSON {
          system = builtins.readFile ./llama-cpp/system-prompt.txt;
        };
      };
    };
  };

  systemd = {
    services = {
      # the bind mount has to exist before llama-swap's private mount namespace is made
      llama-swap = {
        wants = ["llm-reconcile.service"];
        after = ["llm-reconcile.service"];
      };

      # Also re-run on dock hotplug via udev. No RemainAfterExit: an exited oneshot
      # re-runs on the next start, an active one would not.
      llm-reconcile = {
        description = "Bind the active model store and pick the open-webui default model";
        wantedBy = ["multi-user.target"];
        before = ["llama-swap.service" "open-webui.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe reconcile;
        };
      };
    };

    # llama-swap runs as a DynamicUser, so the models only need to be world-readable
    tmpfiles.rules = [
      "d ${extRoot} 0755 root root -"
      "d ${modelsRoot} 0755 root root -"
      "d ${activeDir} 0755 root root -"
      "d ${fallbackDir} 0755 root root -"
      "f ${defaultEnvFile} 0644 root root - DEFAULT_MODELS=${smallModel}"
    ];
  };
}
