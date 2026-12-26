{
  config,
  lib,
  ...
}: {
  imports = [
    ./bat.nix
    ./direnv.nix
    ./eza.nix
    ./fzf.nix
    ./ripgrep.nix
    ./shell-aliases.nix
    ./starship.nix
    ./tealdeer.nix
    ./zoxide.nix
  ];

  # tools installed with uv tool / pipx land here
  home.sessionPath = ["$HOME/.local/bin"];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "sudo"
      ];
    };

    history = {
      size = 10000;
      path = "$HOME/.zsh_history";
    };

    # Gated by my.geminiWeb2api.enable: a terminal agy picks up the proxy from
    # here, so the switch in dev/code-editors/gemini-cli.nix turns it off too.
    initContent = lib.optionalString config.my.geminiWeb2api.enable ''
      for p in /run/agenix /run/secrets; do
        if [[ -z "$GOOGLE_GEMINI_BASE_URL" && -f "$p/gemini_base_url" ]]; then
          export GOOGLE_GEMINI_BASE_URL="$(< "$p/gemini_base_url")"
        fi
        if [[ -z "$GEMINI_API_KEY" && -f "$p/gemini_api_key" ]]; then
          export GEMINI_API_KEY="$(< "$p/gemini_api_key")"
          export OPENAI_API_KEY="$GEMINI_API_KEY"
        fi
      done
    '';
  };
}
