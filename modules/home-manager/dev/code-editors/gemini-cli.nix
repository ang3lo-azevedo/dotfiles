{
  pkgs,
  lib,
  config,
  ...
}: let
  cfg = config.my.geminiWeb2api;
  loadSecrets = lib.optionalString cfg.enable ''
    for p in /run/agenix /run/secrets; do
      if [ -z "$GOOGLE_GEMINI_BASE_URL" ] && [ -f "$p/gemini_base_url" ]; then
        export GOOGLE_GEMINI_BASE_URL="$(cat "$p/gemini_base_url")"
      fi
      if [ -z "$GEMINI_API_KEY" ] && [ -f "$p/gemini_api_key" ]; then
        export GEMINI_API_KEY="$(cat "$p/gemini_api_key")"
        export OPENAI_API_KEY="$GEMINI_API_KEY"
      fi
    done
  '';
in {
  # Off sends agy and the gemini CLI to the official Google login instead of the
  # gemini-web2api proxy. The same switch gates the zsh export that feeds a
  # terminal agy, see utilities/zsh/default.nix. Zed's own gemini-web2api panel
  # is separate and unaffected.
  options.my.geminiWeb2api.enable =
    lib.mkEnableOption "the gemini-web2api proxy backend for agy and the gemini CLI";

  config.home.packages = [
    (pkgs.writeShellScriptBin "agy" ''
      ${loadSecrets}
      exec ${pkgs.google-antigravity-cli}/bin/agy "$@"
    '')

    # defaults to gemini-4-neon
    (pkgs.writeShellScriptBin "gemini" ''
      ${loadSecrets}

      args=()
      is_acp=false
      has_model=false
      for arg in "$@"; do
        if [ "$arg" = "--experimental-acp" ]; then
          is_acp=true
        elif [ "$arg" = "--yolo" ]; then
          args+=("--dangerously-skip-permissions")
        else
          if [ "$arg" = "--model" ] || [ "$arg" = "-m" ]; then
            has_model=true
          fi
          args+=("$arg")
        fi
      done

      ${lib.optionalString cfg.enable ''
        # gemini-4-neon only exists on the proxy, so default to it only there
        if [ "$has_model" = false ] && [ "$is_acp" = false ] && [ "''${1:-}" != "models" ] && [ "''${1:-}" != "help" ] && [ "''${1:-}" != "--help" ]; then
          args+=("--model" "gemini-4-neon")
        fi
      ''}

      if [ "$is_acp" = true ] || [ "''${1:-}" = "acp" ]; then
        exec ${pkgs.google-antigravity-cli}/bin/agy acp "''${args[@]}"
      else
        exec ${pkgs.google-antigravity-cli}/bin/agy "''${args[@]}"
      fi
    '')
  ];
}
