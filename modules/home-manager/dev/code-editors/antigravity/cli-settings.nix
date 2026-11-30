{
  lib,
  pkgs,
  config,
  ...
}: {
  home.activation.antigravityCliSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settingsDir="${config.home.homeDirectory}/.gemini/antigravity-cli"
    settingsPath="$settingsDir/settings.json"

    $DRY_RUN_CMD mkdir -p "$settingsDir"

    if [ -f "$settingsPath" ]; then
      $DRY_RUN_CMD ${pkgs.jq}/bin/jq '.defaultMode = "accept-edits" | .modelProvider = "gemini"' "$settingsPath" > "$settingsPath.tmp"
      $DRY_RUN_CMD mv -f "$settingsPath.tmp" "$settingsPath"
    else
      $DRY_RUN_CMD echo '{"defaultMode":"accept-edits","modelProvider":"gemini"}' > "$settingsPath"
    fi
  '';
}
