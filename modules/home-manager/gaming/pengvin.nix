# GTA VI natively through PengVIn (flake input). Uses the same dump as larp.nix
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  gamesUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa";
  extRoot = "/mnt/external";
  gtaDir = "${extRoot}/games/gtavii";
  gameDir = "${gtaDir}/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
  # patched RADV and shader caches grow to several GB, keep them by the game
  dataDir = "${gtaDir}/pengvin-data";

  pengvin = inputs.pengvin.packages.${pkgs.stdenv.hostPlatform.system}.pengvin;
  icons = "${inputs.pengvin}/crates/pengvin-gui/assets";

  gta6-pengvin = pkgs.writeShellApplication {
    name = "gta6-pengvin";
    runtimeInputs = [
      pengvin
      pkgs.udisks
      pkgs.util-linux
      pkgs.procps
      pkgs.gamemode
    ];
    text = ''
      games="${extRoot}"

      if pgrep -f 'larp\.exe' > /dev/null; then
        echo "GTA VI is already running under larp." >&2
        exit 1
      fi

      # udisks can lag right after the drive appears
      for _ in $(seq 10); do
        mountpoint -q "$games" && break
        udisksctl mount -b /dev/disk/by-uuid/${gamesUuid} || sleep 1
      done

      amd=false
      for card in /sys/class/drm/card*/device/vendor; do
        if [ "$(cat "$card" 2>/dev/null)" = 0x1002 ]; then amd=true; fi
      done
      if ! $amd; then
        echo "The eGPU is not connected." >&2
        exit 1
      fi

      mkdir -p ${dataDir}/share ${dataDir}/cache
      XDG_DATA_HOME=${dataDir}/share XDG_CACHE_HOME=${dataDir}/cache exec gamemoderun pengvin "''${@:-gui}"
    '';
  };
in {
  home.packages = [gta6-pengvin];

  # the launcher saves its own settings here, so only seed the game folder once
  # (and migrate the old udisks /run/media path if present)
  home.activation.pengvinConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    conf="${config.xdg.configHome}/PengVIn/config.toml"
    oldPrefix="/run/media/${config.home.username}/${gamesUuid}/"
    if [ ! -e "$conf" ]; then
      run mkdir -p "$(dirname "$conf")"
      run sh -c 'printf "game = \"%s\"\n" "$1" > "$2"' _ "${gameDir}" "$conf"
    elif ${pkgs.gnugrep}/bin/grep -qF "$oldPrefix" "$conf"; then
      run ${pkgs.gnused}/bin/sed -i "s|$oldPrefix|${extRoot}/|g" "$conf"
    fi
  '';

  xdg.dataFile = {
    "icons/hicolor/256x256/apps/pengvin.png".source = "${icons}/icon-256.png";
    "icons/hicolor/512x512/apps/pengvin.png".source = "${icons}/icon-512.png";
    "icons/hicolor/256x256/apps/pengvin-title.png".source = "${icons}/title-256.png";
    "icons/hicolor/512x512/apps/pengvin-title.png".source = "${icons}/title-512.png";
  };

  xdg.desktopEntries.gta6-pengvin = {
    name = "GTA VI (PengVIn)";
    exec = "${gta6-pengvin}/bin/gta6-pengvin";
    icon = "pengvin";
    categories = ["Game"];
    settings.StartupWMClass = "pengvin";
  };
}
