{
  config,
  pkgs,
  lib,
  ...
}: let
  egpuDevice = "0x7590"; # RX 9060 XT (Navi 44), the only 16 GB card

  # Mixture of Experts: only ~3.3B of the 30B parameters run per token, so it stays
  # fast even with part of it outside the 16 GB eGPU. q4 instead of q3 for answer
  # quality, at about half the speed (~36 vs ~67 tok/s).
  bigModel = "huihui_ai/qwen3-abliterated:30b-a3b-instruct-2507-q4_K_M"; # docked chat
  # The coder models also live on the external store and are set in zed and
  # opencode, not here.
  # Undocked fallback: no eGPU and no external disk, so it has to be small enough
  # for the internal disk.
  smallModel = "huihui_ai/qwen3-abliterated:8b";

  defaultEnvFile = "/run/open-webui-default.env";

  # The internal disk is nearly full, so the big models live on the external NVMe.
  # OLLAMA_MODELS is a fixed bind mount that the reconcile points at the external
  # store when docked and at a small internal store otherwise, so ollama's config
  # never changes when the disk comes and goes.
  extUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa"; # WD_BLACK SN7100 in the TB enclosure
  extRoot = "/mnt/external";
  extStore = "${extRoot}/ollama";
  # Keep the bind mount outside /var/lib/ollama so systemd's StateDirectory setup
  # never hits EBUSY on a nested submount.
  modelsRoot = "/var/lib/ollama-models";
  activeDir = "${modelsRoot}/active"; # bind mount, the real OLLAMA_MODELS
  fallbackDir = "${modelsRoot}/fallback"; # internal, holds only the small set
  storeMarker = "/run/ollama-active-store"; # records which store is bound now

  reconcile = pkgs.writeShellApplication {
    name = "ollama-reconcile";
    runtimeInputs = [pkgs.systemd pkgs.util-linux pkgs.coreutils];
    text = ''
      # --- eGPU presence decides open-webui's default model ---
      # card*/device/device is the PCI id file on real cards. The matching glob
      # entries under drm connectors (card1-DP-3/...) are directories, so -f skips them.
      egpu=0
      for d in /sys/class/drm/card*/device/device; do
        [ -f "$d" ] || continue
        if [ "$(cat "$d")" = "${egpuDevice}" ]; then egpu=1; break; fi
      done

      if [ "$egpu" -eq 1 ]; then line="DEFAULT_MODELS=${bigModel}"; else line="DEFAULT_MODELS=${smallModel}"; fi
      if [ "$(cat ${defaultEnvFile} 2>/dev/null || true)" != "$line" ]; then
        printf '%s\n' "$line" > ${defaultEnvFile}
        systemctl try-restart --no-block open-webui.service || true
      fi

      # Unmount any leftover bind mount from the old /var/lib/ollama/active layout
      # so DynamicUser's id-mapped mount on /var/lib/private/ollama cannot hit EBUSY.
      if mountpoint -q /var/lib/private/ollama/active 2>/dev/null; then
        umount /var/lib/private/ollama/active 2>/dev/null || umount -l /var/lib/private/ollama/active 2>/dev/null || true
      fi

      mkdir -p ${activeDir} ${fallbackDir}
      chown ollama:ollama ${modelsRoot} ${activeDir} ${fallbackDir}

      # --- external disk presence decides which store backs activeDir ---
      want=fallback
      if [ -e /dev/disk/by-uuid/${extUuid} ]; then
        mountpoint -q ${extRoot} || mount ${extRoot} 2>/dev/null || true
        if mountpoint -q ${extRoot} && [ -d ${extStore}/blobs ]; then
          want=external
        fi
      fi
      if [ "$want" = external ]; then src=${extStore}; else src=${fallbackDir}; fi

      # Re-point the bind only on a real change, so we do not bounce ollama needlessly.
      prev="$(cat ${storeMarker} 2>/dev/null || true)"
      if [ "$prev" != "$want" ] || ! mountpoint -q ${activeDir}; then
        if mountpoint -q ${activeDir}; then
          umount ${activeDir} 2>/dev/null || umount -l ${activeDir} 2>/dev/null || true
        fi
        mount --bind "$src" ${activeDir}
        printf '%s\n' "$want" > ${storeMarker}
        # no-op at boot (ollama not up yet), re-exec on dock changes so the new
        # mount namespace picks up the swapped backing store
        systemctl try-restart --no-block ollama.service || true
      fi

      # Release stale mounts after the disk disappears, without unmounting it
      # while attached (it is shared with games under ${extRoot}/games).
      if [ ! -e /dev/disk/by-uuid/${extUuid} ] && mountpoint -q ${extRoot}; then
        umount ${extRoot} 2>/dev/null || umount -l ${extRoot} 2>/dev/null || true
      fi
    '';
  };
in {
  # Stable mountpoint for the external drive (shared by ollama models and games),
  # independent of udisks session automounts. nofail keeps boot clean when absent.
  fileSystems.${extRoot} = {
    device = "/dev/disk/by-uuid/${extUuid}";
    fsType = "ext4";
    options = ["nofail" "noauto" "x-systemd.device-timeout=5s"];
  };

  services = {
    # Vulkan build runs on the Lunar Lake iGPU and the RX 9060 XT alike, so local
    # inference keeps working whether or not the eGPU is plugged in
    ollama = {
      enable = true;
      package = pkgs.ollama-vulkan;
      # Static user/group ensures tmpfiles and external-disk models share a stable UID.
      user = "ollama";
      group = "ollama";
      modelsDir = activeDir;
      # Only the small set is auto-pulled: it is all the internal fallback can hold,
      # and the two 30B-A3B MoEs (chat and coder) live on the external store where
      # they persist. syncModels stays off so it never prunes them.
      loadModels = [smallModel];
      environmentVariables = {
        # the q8_0 KV cache (needs flash attention) halves KV memory, which is what
        # makes room for a 32k context
        OLLAMA_FLASH_ATTENTION = "1";
        OLLAMA_KV_CACHE_TYPE = "q8_0";
        OLLAMA_CONTEXT_LENGTH = "32768";
        # a second model cannot fit beside a 30B, and allowing one only pushes it
        # onto the CPU
        OLLAMA_MAX_LOADED_MODELS = "1";
        # one user, and each extra slot reserves its own KV cache
        OLLAMA_NUM_PARALLEL = "1";
      };
    };

    # drm card add/remove fire on eGPU hotplug, the block rule on the external NVMe
    # appearing or leaving. Either way, re-run the reconcile.
    udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="drm", KERNEL=="card[0-9]*", RUN+="${pkgs.systemd}/bin/systemctl --no-block start ollama-reconcile.service"
      ACTION=="remove", SUBSYSTEM=="drm", KERNEL=="card[0-9]*", RUN+="${pkgs.systemd}/bin/systemctl --no-block start ollama-reconcile.service"
      ACTION=="add", SUBSYSTEM=="block", ENV{ID_FS_UUID}=="${extUuid}", RUN+="${pkgs.systemd}/bin/systemctl --no-block start ollama-reconcile.service"
      ACTION=="remove", SUBSYSTEM=="block", ENV{ID_FS_UUID}=="${extUuid}", RUN+="${pkgs.systemd}/bin/systemctl --no-block start ollama-reconcile.service"
    '';

    # Local chat UI on http://127.0.0.1:8080 wired to the ollama above
    open-webui = {
      enable = true;
      # the reconcile rewrites DEFAULT_MODELS here on eGPU hotplug
      environmentFile = defaultEnvFile;
      environment = {
        OLLAMA_BASE_URL = "http://127.0.0.1:11434";
        # everything stays on this machine
        ENABLE_OPENAI_API = "False";
        ANONYMIZED_TELEMETRY = "False";
        # single user on localhost, so skip the account wall
        WEBUI_AUTH = "False";
        # env wins over the on-disk config, so DEFAULT_MODELS applies on every start
        ENABLE_PERSISTENT_CONFIG = "False";
        # No TASK_MODEL: a separate model for titles and search queries ends up on
        # the CPU and was ~7x slower than reusing the loaded chat model.
        # Embed on the CPU inside open-webui (empty engine = sentence-transformers).
        # Through ollama the embedder evicted the 30B, which takes ~40 s to reload.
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
        # ollama rejects instead of truncating
        WEB_FETCH_MAX_CONTENT_LENGTH = "12000";
        # no timeout by default, so one dead site can hold an answer for minutes
        WEB_LOADER_TIMEOUT = "10";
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
      };
    };
  };

  systemd = {
    services = {
      # Run reconcile before ollama starts (including during nixos-rebuild switch)
      # and let ollama read/write the external store through its strict sandbox.
      ollama = {
        wants = ["ollama-reconcile.service"];
        after = ["ollama-reconcile.service"];
        serviceConfig.ReadWritePaths = [extRoot];
      };

      # Bind the right model store onto activeDir and set the open-webui default
      # before ollama reads any model. Also re-run on dock hotplug via udev.
      # No RemainAfterExit: it must re-run on every dock hotplug, and an already
      # exited oneshot re-runs on the next start, an active one would not.
      ollama-reconcile = {
        description = "Bind the active ollama store and pick the open-webui default model";
        wantedBy = ["multi-user.target"];
        before = ["ollama.service" "open-webui.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe reconcile;
        };
      };
    };

    # Mountpoints and the internal fallback store, owned by the ollama service user.
    # activeDir starts as an empty dir, the reconcile bind-mounts the backing store over it.
    tmpfiles.rules = [
      "d ${extRoot} 0755 root root -"
      "d ${modelsRoot} 0755 ollama ollama -"
      "d ${activeDir} 0755 ollama ollama -"
      "d ${fallbackDir} 0755 ollama ollama -"
      "f ${defaultEnvFile} 0644 root root - DEFAULT_MODELS=${smallModel}"
    ];
  };
}
