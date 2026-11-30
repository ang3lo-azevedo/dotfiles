{
  config,
  lib,
  pkgs,
  ...
}: let
  themeCss = pkgs.replaceVars ./sunbird/stylix.theme.css config.lib.stylix.colors.withHashtag;
in {
  home.packages = [
    pkgs.discord-phoenix
    pkgs.sunbird
  ];

  home.activation.discordPhoenixStylixTheme = lib.hm.dag.entryAfter ["linkGeneration"] ''
    $DRY_RUN_CMD ${pkgs.bash}/bin/bash ${./sunbird/setup-theme.sh} \
      "${config.xdg.dataHome}/discord-phoenix/sunbird" \
      "${themeCss}" \
      "${./sunbird/themes.json}" \
      "${./sunbird/desktop-themes.json}" \
      "${pkgs.jq}/bin/jq"
  '';
}
