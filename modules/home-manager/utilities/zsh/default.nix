{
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

    initContent = ''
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
