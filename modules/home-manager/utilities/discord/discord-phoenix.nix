{
  config,
  lib,
  pkgs,
  ...
}: let
  themeCss = pkgs.replaceVars ./sunbird/stylix.theme.css {
    inherit
      (config.lib.stylix.colors.withHashtag)
      base00
      base01
      base02
      base03
      base04
      base05
      base07
      ;
  };

  pulseCorkFilter = pkgs.stdenv.mkDerivation {
    pname = "pulse-cork-filter";
    version = "0.1.0";
    src = ./soundshare;

    buildInputs = [pkgs.libpulseaudio.dev];

    buildPhase = ''
      $CC -O2 -Wall -Wextra -Werror -fPIC -shared \
        -Wl,--version-script=pulse-cork-filter.map \
        -o libpulse-cork-filter.so \
        pulse-cork-filter.c -ldl -lpthread
    '';

    installPhase = ''
      install -Dm755 libpulse-cork-filter.so "$out/lib/libpulse-cork-filter.so"
    '';
  };

  wrapWithPulseFilter = pkg: binName:
    pkgs.symlinkJoin {
      name = "${pkg.pname or binName}-pulse-filtered";
      paths = [pkg];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        if [ -L "$out/bin" ]; then
          rm "$out/bin"
          mkdir -p "$out/bin"
          ln -s "${pkg}/bin/"* "$out/bin/"
        fi
        rm -f "$out/bin/${binName}"
        makeWrapper "${pkg}/bin/${binName}" "$out/bin/${binName}" \
          --prefix LD_PRELOAD : "${pulseCorkFilter}/lib/libpulse-cork-filter.so"
      '';
      meta = pkg.meta or {};
    };
in {
  home.packages = [
    (wrapWithPulseFilter pkgs.discord-phoenix "discord-phoenix")
    (wrapWithPulseFilter pkgs.sunbird "sunbird")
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
