{
  lib,
  pkgs,
  config,
  ...
}: let
  sharedSettings = import ../shared-settings.nix;
  antigravitySettings =
    sharedSettings.sharedSettings
    // {
      "workbench.colorTheme" = "Perfect Dark Theme";
      "antigravity.agent.openOnReload" = false;
      "antigravity.chat.openOnStartup" = false;
      "antigravity.agent.openOnStartup" = false;
    };

  settingsJson = builtins.toJSON antigravitySettings;
  settingsFile = pkgs.writeText "antigravity-settings.json" settingsJson;
in {
  # a writable copy instead of a store symlink, so the IDE can still save settings
  home.activation.antigravitySettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settingsDir="${config.home.homeDirectory}/.antigravity-ide/User"
    settingsPath="$settingsDir/settings.json"

    $DRY_RUN_CMD mkdir -p "$settingsDir"

    $DRY_RUN_CMD cp "${settingsFile}" "$settingsPath.tmp"
    $DRY_RUN_CMD chmod u+w "$settingsPath.tmp"
    $DRY_RUN_CMD mv -f "$settingsPath.tmp" "$settingsPath"
  '';
}
