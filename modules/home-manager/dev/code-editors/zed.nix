{
  lib,
  pkgs,
  config,
  ...
}: let
  commit-msg = pkgs.writeShellApplication {
    name = "zed-commit-msg";
    runtimeInputs = [
      pkgs.git
      pkgs.wl-clipboard
    ];
    text = builtins.readFile ./scripts/zed-commit-msg.sh;
  };
  commitMsgTask = "commit message to clipboard";
  rightDockWidth = 300;
  mkModel = name: display_name: {
    inherit name display_name;
    max_tokens = 65536;
  };

  # max_tokens matches the model's llama-swap --ctx-size, which rejects longer requests
  mkLocal = name: display_name: max_tokens: {
    inherit name display_name max_tokens;
    # Zed rejects the whole settings file if any of these is missing. Without
    # tools the agent can only paste code into the chat instead of editing files,
    # and llama-server has no vision projector loaded for images.
    capabilities = {
      tools = true;
      images = false;
      parallel_tool_calls = false;
      prompt_cache_key = false;
    };
  };

  gemini-url = pkgs.writeShellApplication {
    name = "zed-gemini-url";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = builtins.readFile ./scripts/zed-gemini-url.sh;
  };

  zedPackage = pkgs.symlinkJoin {
    name = "zed-editor-web2api";
    paths = [pkgs.zed-editor];
    nativeBuildInputs = [pkgs.makeWrapper];
    ZEDITOR = "${pkgs.zed-editor}/bin/zeditor";
    KEY_LOADER = "${./scripts/zed-gemini-key.sh}";
    postBuild = builtins.readFile ./scripts/zed-wrap.sh;
  };
in {
  home.activation.zedOpenAiUrl = lib.hm.dag.entryAfter ["writeBoundary"] ''
    run ${lib.getExe gemini-url} "${config.home.homeDirectory}/.config/zed/settings.json"
  '';

  # Fonts come from the stylix zed target.
  programs.zed-editor = {
    enable = true;
    package = zedPackage;

    themes.perfect-dark = import ./zed-perfect-dark.nix;

    # Language servers required by extensions
    extraPackages = with pkgs; [
      gopls
      powershell
      semgrep
    ];

    # Zed counterparts of shared-extensions.nix. Languages Zed ships built in
    # (C/C++, Go, Python, Markdown) need no extension.
    extensions = [
      "nix"
      "material-icon-theme"
      "basher"
      "comment"
      "csv"
      "docker-compose"
      "dockerfile"
      "git-firefly"
      "github-actions"
      "groovy"
      "html"
      "java"
      "kdl"
      "kotlin"
      "latex"
      "log"
      "ltex"
      "make"
      "neocmake"
      "powershell"
      "rainbow-csv"
      "sql"
      "toml"
      "typst"
    ];

    userTasks = [
      {
        label = commitMsgTask;
        command = lib.getExe commit-msg;
        reveal = "no_focus";
        hide = "on_success";
        allow_concurrent_runs = false;
      }
    ];

    # explorer.confirmDelete = false
    userKeymaps = [
      {
        context = "ProjectPanel && not_editing";
        bindings = {
          delete = [
            "project_panel::Trash"
            {skip_prompt = true;}
          ];
          backspace = [
            "project_panel::Trash"
            {skip_prompt = true;}
          ];
        };
      }
      # Takes over the default git::GenerateCommitMessage binding
      {
        context = "GitCommit > Editor && mode == auto_height";
        bindings.alt-l = [
          "task::Spawn"
          {task_name = commitMsgTask;}
        ];
      }
      {
        context = "CommitEditor > Editor";
        bindings.alt-l = [
          "task::Spawn"
          {task_name = commitMsgTask;}
        ];
      }
    ];

    userSettings = {
      # Managed by Nix
      auto_update = false;

      telemetry = {
        diagnostics = false;
        metrics = false;
      };

      autosave.after_delay.milliseconds = 1000;
      relative_line_numbers = "enabled";
      vim_mode = true;
      # By default d, x and c overwrite the system clipboard too
      vim.use_system_clipboard = "on_yank";
      # Inferred types and parameter names inline, from the language servers
      inlay_hints.enabled = true;
      # mkForce: the stylix zed target sets its own base16 theme
      theme = lib.mkForce "Perfect Dark";
      icon_theme = "Material Icon Theme";
      # Keep Zed on its own default fonts (IBM Plex). The stylix zed target
      # otherwise points these at the system monospace and sans, which would
      # pull in Lilex and Inter. Lilex stays the coding font in Ghostty.
      buffer_font_family = lib.mkForce "IBM Plex Mono";
      ui_font_family = lib.mkForce "IBM Plex Sans";
      buffer_font_fallbacks = [
        "Apple Color Emoji"
        "JetBrainsMono Nerd Font Mono"
      ];
      ui_font_fallbacks = [
        "Apple Color Emoji"
        "DejaVu Sans"
        "JetBrainsMono Nerd Font"
      ];
      terminal = {
        font_family = "IBM Plex Mono";
        font_fallbacks = [
          "Apple Color Emoji"
          "Lilex Nerd Font Mono"
          "JetBrainsMono Nerd Font Mono"
        ];
      };

      # Every panel of the right dock opens at the width of the agent panel
      project_panel = {
        dock = "right";
        default_width = rightDockWidth;
      };
      git_panel = {
        dock = "right";
        default_width = rightDockWidth;
      };
      outline_panel.dock = "left";
      debugger.dock = "bottom";
      collaboration_panel = {
        dock = "right";
        button = false;
        default_width = rightDockWidth;
      };

      # window.controlsStyle = "hidden": niri draws no decorations of its own
      window_decorations = "server";

      # subtle: predictions only on alt-\
      # zed provider (Zeta) needs a signed-in account on a plan that includes it
      edit_predictions = {
        provider = "zed";
        mode = "subtle";
      };
      agent_servers = {
        claude-acp = {
          type = "registry";
          default_config_options.mode = "auto";
        };
        # the registry build is outdated
        antigravity-acp = {
          command = "${pkgs.google-antigravity-cli}/bin/agy";
          args = ["acp"];
        };
        github-copilot-cli.type = "registry";
        opencode = {
          command = lib.getExe pkgs.opencode;
          args = ["acp"];
        };
      };
      language_models.openai_compatible.gemini-web2api.available_models = [
        (mkModel "gemini-4-neon" "Gemini 4 Neon")
        (mkModel "gemini-4-neon-thinking" "Gemini 4 Neon (Thinking)")
        (mkModel "gemini-4-argon" "Gemini 4 Argon")
        (mkModel "gemini-4-argon-thinking" "Gemini 4 Argon (Thinking)")
        (mkModel "gemini-4-argon-thinking-medium" "Gemini 4 Argon (Thinking Medium)")
        (mkModel "gemini-4-carbon" "Gemini 4 Carbon")
        (mkModel "gemini-4-hydrogen" "Gemini 4 Hydrogen")
        (mkModel "gemini-4-hydrogen-thinking" "Gemini 4 Hydrogen (Thinking)")
        (mkModel "gemini-3.8-flash" "Gemini 3.8 Flash")
        (mkModel "gemini-3.8-flash-thinking" "Gemini 3.8 Flash (Thinking)")
        (mkModel "gemini-3.7-flash" "Gemini 3.7 Flash")
        (mkModel "gemini-3.7-flash-thinking" "Gemini 3.7 Flash (Thinking)")
        (mkModel "gemini-3.6-flash" "Gemini 3.6 Flash")
        (mkModel "gemini-3.6-flash-thinking" "Gemini 3.6 Flash (Thinking)")
        (mkModel "gemini-3.5-flash-lite" "Gemini 3.5 Flash Lite")
        (mkModel "gemini-3.5-flash-lite-thinking" "Gemini 3.5 Flash Lite (Thinking)")
        (mkModel "gemini-3.1-pro" "Gemini 3.1 Pro")
        (mkModel "gemini-3.1-pro-thinking" "Gemini 3.1 Pro (Thinking)")
        (mkModel "gemini-video" "Gemini Video")
        (mkModel "gemini-image" "Gemini Image")
        (mkModel "gemini-canvas" "Gemini Canvas")
        (mkModel "gemini-music" "Gemini Music")
      ];
      # local llama-swap, which ignores the key but Zed refuses to send without one
      language_models.openai_compatible.llama-cpp = {
        api_url = "http://127.0.0.1:8081/v1";
        available_models = [
          (mkLocal "qwen4-35b-a3b-coder" "Qwen4 35B Coder build (abliterated)" 98304)
          (mkLocal "qwen4-35b-a3b" "Qwen4 35B (abliterated)" 131072)
          (mkLocal "minicpm5-15b-a2.5b" "MiniCPM5 15B-A2.5B (abliterated, undocked)" 131072)
        ];
      };
      agent = {
        enable_feedback = false;

        # Compact at 40k tokens remaining rather than the default 90%: file-heavy
        # agent turns (a reasoning reply up to 16k plus large tool outputs) can
        # add over 24k at once, and the coder's 98k context has no room to spare.
        # llama-server rejects an over-length request instead of truncating, and
        # 40k keeps the summary prompt small enough that Zed does not drop its
        # stream and return an empty summary.
        auto_compact = {
          enabled = true;
          threshold = -40000;
        };

        # No prompts, except for commands that are hard to undo or leave the
        # machine. A fetched page or a cloned repo can steer an agent that never
        # asks, and the abliterated local models will not refuse on their own.
        tool_permissions = {
          default = "allow";
          tools.terminal.always_confirm = map (pattern: {inherit pattern;}) [
            "\\bsudo\\b"
            "\\brm\\s+-[a-z]*r"
            "\\bgit\\s+(push|reset\\s+--hard|clean)"
            "\\bnixos-rebuild\\b"
            "\\bhome-manager\\s+switch\\b"
            "\\b(curl|wget)\\b.*\\|\\s*(ba|z)?sh\\b"
            "\\b(dd|mkfs|wipefs|shred)\\b"
          ];
        };

        default_model = {
          provider = "llama-cpp";
          model = "qwen4-35b-a3b-coder";
        };
        commit_message_model = {
          provider = "llama-cpp";
          model = "minicpm5-15b-a2.5b";
        };

        dock = "right";
        # A flexible panel ignores default_width and opens at half the window.
        # 300 is the narrowest the panel goes.
        flexible = false;
        default_width = rightDockWidth;
        threads_sidebar = {
          position = "right";
          default_width = 200;
        };
      };
      title_bar = {
        #show_sign_in = false;
        show_onboarding_banner = false;
      };

      languages.Nix = {
        language_servers = [
          "nil"
          "!nixd"
        ];
        format_on_save = "on";
      };

      lsp.nil = {
        binary.path = "nil";
        settings = {
          formatting.command = ["nixfmt"];
          # Unset, nil asks to fetch missing flake inputs on every start
          nix.flake.autoArchive = true;
        };
      };
    };
  };
}
