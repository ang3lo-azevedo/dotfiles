{
  config,
  lib,
  pkgs,
  ...
}: let
  colors = config.lib.stylix.colors.withHashtag;

  themeCss = pkgs.writeText "stylix.theme.css" ''
    /**
     * @name Stylix
     * @description Pitch-dark OLED theme matching Equibop monochrome aesthetic for Discord Phoenix
     * @author ang3lo
     * @version 1.0.0
     * @mode dark
     */
    :root {
      /* Surfaces matching Equibop */
      --bg-tertiary: ${colors.base00};
      --bg-secondary: ${colors.base00};
      --bg-primary: ${colors.base01};
      --bg-elevated: ${colors.base02};
      --channeltextarea-background: ${colors.base02};
      --ui-border-color: ${colors.base02};
      --border-subtle: ${colors.base02};

      /* Extended aliases recognized by mana theme */
      --bg-1: ${colors.base01};
      --bg-2: ${colors.base00};
      --bg-3: ${colors.base00};
      --bg-4: ${colors.base02};
      --background-primary: ${colors.base01};
      --background-secondary: ${colors.base00};
      --background-tertiary: ${colors.base00};
      --background-floating: ${colors.base02};
      --bg-base-primary: ${colors.base01};
      --bg-base-secondary: ${colors.base00};
      --bg-base-tertiary: ${colors.base00};

      /* Monochrome White Brand (matching quick.css) */
      --accent-color: ${colors.base07};
      --brand-500: ${colors.base07};
      --brand-experiment: ${colors.base07};
      --accent-1: ${colors.base07};
      --accent-2: ${colors.base06};
      --button-filled-brand-background: ${colors.base07};
      --control-primary-background-default: ${colors.base07};
      --control-primary-text-default: ${colors.base00};
      --text-brand: ${colors.base00};

      /* Typography */
      --text-normal: ${colors.base05};
      --text-primary: ${colors.base05};
      --text-muted: ${colors.base04};
      --text-secondary: ${colors.base04};
    }
  '';

  themesJson = pkgs.writeText "themes.json" (
    builtins.toJSON {
      active = "stylix.theme.css";
      quick_css = "";
    }
  );

  desktopThemesJson = pkgs.writeText "desktop-themes.json" (
    builtins.toJSON {
      theme = "file:stylix.theme.css";
    }
  );
in {
  home.packages = [
    pkgs.discord-phoenix
    pkgs.sunbird
  ];

  # Sunbird validates that theme files reside directly inside the themes directory
  # without resolving outside (symlinks to /nix/store fail path containment check).
  # We copy the Stylix-generated theme and configuration directly into place.
  home.activation.discordPhoenixStylixTheme = lib.hm.dag.entryAfter ["linkGeneration"] ''
    sunbirdDir="${config.xdg.dataHome}/discord-phoenix/sunbird"
    themesDir="$sunbirdDir/themes"
    storageDir="$sunbirdDir/storage"
    $DRY_RUN_CMD mkdir -p "$themesDir" "$storageDir"

    $DRY_RUN_CMD cp -f "${themeCss}" "$themesDir/.stylix.theme.css.tmp"
    $DRY_RUN_CMD chmod 644 "$themesDir/.stylix.theme.css.tmp"
    $DRY_RUN_CMD mv -f "$themesDir/.stylix.theme.css.tmp" "$themesDir/stylix.theme.css"

    $DRY_RUN_CMD cp -f "${themesJson}" "$sunbirdDir/.themes.json.tmp"
    $DRY_RUN_CMD chmod 644 "$sunbirdDir/.themes.json.tmp"
    $DRY_RUN_CMD mv -f "$sunbirdDir/.themes.json.tmp" "$sunbirdDir/themes.json"

    $DRY_RUN_CMD cp -f "${desktopThemesJson}" "$storageDir/.desktop-themes.json.tmp"
    $DRY_RUN_CMD chmod 644 "$storageDir/.desktop-themes.json.tmp"
    $DRY_RUN_CMD mv -f "$storageDir/.desktop-themes.json.tmp" "$storageDir/desktop-themes.json"

    if [ -f "$sunbirdDir/plugins.json" ]; then
      $DRY_RUN_CMD ${pkgs.jq}/bin/jq \
        '.enabled = ((.enabled // []) + ["desktop-themes"] | unique) | .disabled = ((.disabled // []) - ["desktop-themes"]) | .settings["desktop-themes"].theme = "file:stylix.theme.css"' \
        "$sunbirdDir/plugins.json" > "$sunbirdDir/.plugins.json.tmp" && \
      $DRY_RUN_CMD chmod 644 "$sunbirdDir/.plugins.json.tmp" && \
      $DRY_RUN_CMD mv -f "$sunbirdDir/.plugins.json.tmp" "$sunbirdDir/plugins.json"
    else
      $DRY_RUN_CMD echo '{"disabled":[],"enabled":["desktop-themes"],"settings":{"desktop-themes":{"theme":"file:stylix.theme.css"}},"staff":false,"remote_shell":true}' > "$sunbirdDir/plugins.json"
    fi
  '';
}
