{
  lib,
  pkgs,
  config,
  ...
}: let
  sharedSettings = import ../shared-settings.nix;
  vscodiumSettings =
    builtins.removeAttrs sharedSettings.sharedSettings [
      "github.copilot.enable"
      "github.copilot.chat.cli.mcp.enabled"
    ]
    // {
      "workbench.colorTheme" = "Perfect Dark Theme";

      # Hides the built-in chat, inline suggestions and agent UI.
      "chat.disableAIFeatures" = true;
    };

  settingsJson = builtins.toJSON vscodiumSettings;
  settingsFile = pkgs.writeText "vscodium-settings.json" settingsJson;
in {
  programs.vscodium.profiles.default.userSettings = lib.mkForce {};

  # a writable copy instead of a store symlink, so the editor can still save settings
  home.activation.vscodiumSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settingsDir="${config.home.homeDirectory}/.config/VSCodium/User"
    settingsPath="$settingsDir/settings.json"

    $DRY_RUN_CMD mkdir -p "$settingsDir"

    $DRY_RUN_CMD cp -f "${settingsFile}" "$settingsPath"
    $DRY_RUN_CMD chmod u+w "$settingsPath"
  '';
}
