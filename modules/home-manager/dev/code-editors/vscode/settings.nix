{
  lib,
  pkgs,
  config,
  ...
}: let
  sharedSettings = import ../shared-settings.nix;
  vscodeSettings =
    sharedSettings.sharedSettings
    // {
      "workbench.colorTheme" = "Perfect Dark Theme";
    };

  settingsJson = builtins.toJSON vscodeSettings;
  settingsFile = pkgs.writeText "vscode-settings.json" settingsJson;
in {
  programs.vscode.profiles.default.userSettings = lib.mkForce {};

  # a writable copy instead of a store symlink, so the editor can still save settings
  home.activation.vscodeSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settingsDir="${config.home.homeDirectory}/.config/Code/User"
    settingsPath="$settingsDir/settings.json"

    $DRY_RUN_CMD mkdir -p "$settingsDir"

    $DRY_RUN_CMD cp -f "${settingsFile}" "$settingsPath"
    $DRY_RUN_CMD chmod u+w "$settingsPath"
  '';
}
