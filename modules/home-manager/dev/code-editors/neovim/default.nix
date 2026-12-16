{
  inputs,
  config,
  ...
}: let
  utils = inputs.nixCats.utils;

  # stylix base16, except the backgrounds: neovim stays off pure OLED black
  stylixBase16 = let
    c = config.lib.stylix.colors.withHashtag;
  in {
    inherit
      (c)
      base03
      base04
      base05
      base06
      base07
      base08
      base09
      base0A
      base0B
      base0C
      base0D
      base0E
      base0F
      ;
    base00 = "#0a0a0a";
    base01 = "#111111";
    base02 = "#1c1c1c";
  };
in {
  imports = [
    inputs.nixCats.homeModule
  ];

  # kickstart.nvim via nixCats: nix pins the plugins, lazy.nvim loads them from the store
  config.nixCats = {
    enable = true;

    # exposes inputs named plugins-<name> as pkgs.neovimPlugins
    addOverlays = [
      (utils.standardPluginOverlay inputs)
    ];

    packageNames = ["nvim"];
    luaPath = ./.;

    categoryDefinitions.replace = {pkgs, ...}: {
      lspsAndRuntimeDeps = with pkgs; {
        general = [
          universal-ctags
          ripgrep
          fd
          stdenv.cc.cc
          nix-doc
          lua-language-server
          tree-sitter
          nixd
          stylua
          clang-tools
          gopls
          go # gopls needs the go toolchain
          pyright
          ruff
          bash-language-server
          tinymist
          websocat # typst-preview.nvim
          alejandra
          wl-clipboard
          copilot-language-server
          lazygit
          google-antigravity-cli
          claude-code
          nodejs
          (writeShellScriptBin "claude-agent-acp" ''
            exec ${pkgs.nodejs}/bin/npx -y @agentclientprotocol/claude-agent-acp "$@"
          '')
          (writeShellScriptBin "gemini" ''
            args=()
            is_acp=false
            for arg in "$@"; do
              if [ "$arg" = "--experimental-acp" ]; then
                is_acp=true
              elif [ "$arg" = "--yolo" ]; then
                args+=("--dangerously-skip-permissions")
              else
                args+=("$arg")
              fi
            done

            if [ "$is_acp" = true ] || [ "''${1:-}" = "acp" ]; then
              exec ${pkgs.google-antigravity-cli}/bin/agy acp "''${args[@]}"
            else
              exec ${pkgs.google-antigravity-cli}/bin/agy "''${args[@]}"
            fi
          '')
        ];
        kickstart-debug = [
          delve
        ];
        kickstart-lint = [
          markdownlint-cli
        ];
      };

      startupPlugins = with pkgs.vimPlugins; {
        general = [
          vim-sleuth
          lazy-nvim
          comment-nvim
          gitsigns-nvim
          which-key-nvim
          telescope-nvim
          telescope-fzf-native-nvim
          telescope-ui-select-nvim
          nvim-web-devicons
          plenary-nvim
          nvim-lspconfig
          lazydev-nvim
          fidget-nvim
          conform-nvim
          nvim-cmp
          luasnip
          cmp_luasnip
          cmp-nvim-lsp
          cmp-path
          tokyonight-nvim
          todo-comments-nvim
          mini-nvim
          nvim-treesitter.withAllGrammars
          # configured in lua/custom/plugins
          copilot-lua
          copilot-cmp
          friendly-snippets
          lazygit-nvim
          codecompanion-nvim
          lspkind-nvim
          nvim-surround
          trouble-nvim
          flash-nvim
          nvim-ts-autotag
          typst-preview-nvim
          (pkgs.vimUtils.buildVimPlugin {
            pname = "antigravity-cli.nvim";
            version = "unstable-2026-03-24";
            src = pkgs.fetchFromGitHub {
              owner = "NakLast";
              repo = "antigravity-cli.nvim";
              rev = "main";
              hash = "sha256-WFmvFexY0B/1NOdlPmdGCVu/Kv8XGekkMRk8H8mmnio=";
            };
          })
        ];
        kickstart-debug = [
          nvim-dap
          nvim-dap-ui
          nvim-dap-go
          nvim-nio
        ];
        kickstart-indent_line = [
          indent-blankline-nvim
        ];
        kickstart-lint = [
          nvim-lint
        ];
        kickstart-autopairs = [
          nvim-autopairs
        ];
        kickstart-neo-tree = [
          neo-tree-nvim
          nui-nvim
          nvim-web-devicons
          plenary-nvim
        ];
      };

      optionalPlugins = {};

      sharedLibraries = {
        general = with pkgs; [];
      };
    };

    packageDefinitions.replace = {
      nvim = {pkgs, ...}: {
        settings = {
          suffix-path = true;
          suffix-LD = true;
          wrapRc = true;
          aliases = ["vim"];
          hosts.python3.enable = true;
          hosts.node.enable = true;
          # neovim 0.13 renamed nvim.desktop to org.neovim.nvim.desktop, but the
          # nixCats wrapper still reads the old name. Restore it until nixCats
          # catches up (its main branch still hardcodes the old path).
          neovim-unwrapped = pkgs.neovim-unwrapped.overrideAttrs (o: {
            postInstall =
              (o.postInstall or "")
              + ''
                ln -sf org.neovim.nvim.desktop "$out/share/applications/nvim.desktop"
              '';
          });
        };
        categories = {
          general = true;
          gitPlugins = true;
          customPlugins = true;

          kickstart-autopairs = true;
          kickstart-neo-tree = true;
          kickstart-debug = true;
          kickstart-lint = true;
          kickstart-indent_line = true;
          kickstart-gitsigns = true;

          have_nerd_font = true;

          # read in lua via nixCats('base16')
          base16 = stylixBase16;
        };
      };
    };
  };
}
