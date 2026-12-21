{
  lib,
  pkgs,
  config,
  ...
}: let
  # modelProvider=gemini only works alongside the key the gemini-web2api switch
  # exports. Without that switch agy falls back to the official Google login, so
  # drop the field rather than point it at a provider with no key.
  providerFilter =
    if config.my.geminiWeb2api.enable
    then ".modelProvider = \"gemini\""
    else "del(.modelProvider)";
  baseJson =
    if config.my.geminiWeb2api.enable
    then ''{"defaultMode":"accept-edits","modelProvider":"gemini"}''
    else ''{"defaultMode":"accept-edits"}'';
in {
  home.activation.antigravityCliSettings = lib.hm.dag.entryAfter ["writeBoundary"] ''
    settingsDir="${config.home.homeDirectory}/.gemini/antigravity-cli"
    settingsPath="$settingsDir/settings.json"

    $DRY_RUN_CMD mkdir -p "$settingsDir"

    if [ -f "$settingsPath" ]; then
      $DRY_RUN_CMD ${pkgs.jq}/bin/jq '.defaultMode = "accept-edits" | ${providerFilter}' "$settingsPath" > "$settingsPath.tmp"
      $DRY_RUN_CMD mv -f "$settingsPath.tmp" "$settingsPath"
    else
      $DRY_RUN_CMD echo '${baseJson}' > "$settingsPath"
    fi
  '';
}
