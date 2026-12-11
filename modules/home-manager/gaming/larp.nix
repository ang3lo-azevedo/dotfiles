# GTA VI through larp (ang3lo-nur). Its data (prefix, caches, saves) stays on
# the games drive next to the game.
{
  config,
  pkgs,
  ...
}: let
  gamesUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa";
  gtaDir = "/run/media/${config.home.username}/${gamesUuid}/games/gtavii";
  gameDir = "${gtaDir}/GTA6.Xbox.v1.0.2.1-CYBERLEEK";
  # copied from the game on first launch, the drive isn't mounted at login
  icon = "${config.xdg.dataHome}/icons/gta6.png";

  # nixpkgs' proton-ge-bin is still 11-15, larp needs 11-16+ on AMD
  proton = pkgs.fetchzip {
    url = "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton11-17/GE-Proton11-17-x86_64.tar.gz";
    hash = "sha256-dZQ1aV2tC5OD0Z/6HrctckTeWTXYP1h3fPy2Hhj1IzE=";
  };

  mkLauncher = name: larp:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        larp
        pkgs.udisks
        pkgs.util-linux
        pkgs.procps
        pkgs.umu-launcher
      ];
      text = ''
        games="/run/media/$USER/${gamesUuid}"

        if pgrep -f 'larp\.exe' > /dev/null; then
          echo "GTA VI is already running." >&2
          exit 1
        fi

        # udisks can lag right after the drive appears
        for _ in $(seq 10); do
          mountpoint -q "$games" && break
          udisksctl mount -b /dev/disk/by-uuid/${gamesUuid} || sleep 1
        done

        if [ ! -f "${icon}" ]; then
          install -Dm644 ${gameDir}/xbs_logo_480.png "${icon}" || true
        fi

        amd=false
        for card in /sys/class/drm/card*/device/vendor; do
          if [ "$(cat "$card" 2>/dev/null)" = 0x1002 ]; then amd=true; fi
        done
        if ! $amd; then
          echo "The eGPU is not connected." >&2
          exit 1
        fi

        # no ray tracing, so no native d3dcompiler
        if [ ! -d ${gtaDir}/larp-data/pfx ]; then
          larp-setup --skip-d3dcompiler
        fi

        # args after -- go to larp.exe
        exec larp-run "$@" -- --console series-s
      '';
    };

  gta6-larp = mkLauncher "gta6-larp" pkgs.larp;
  # unreleased main, to compare against the rc.3 pin. Shares the same data dir
  gta6-larp-main = mkLauncher "gta6-larp-main" pkgs.larp-main;
in {
  home.packages = [gta6-larp gta6-larp-main];

  xdg = {
    configFile."larp/linux.env".text = ''
      LARP_HOME="${gtaDir}/larp-data"
      LARP_GAME_EXE="${gameDir}/game_scarlett_master.exe"
      PROTONPATH="${proton}"
      LARP_LINUX_GPU="amd"
      # skip the Intel iGPU
      VKD3D_FILTER_DEVICE_NAME="AMD"
      DXVK_FILTER_DEVICE_NAME="AMD"
      # gamepad navigation for Windows launchers, larp has none
      PROTON_USE_XALIA="0"
    '';

    desktopEntries = {
      gta6-larp = {
        name = "GTA VI (larp)";
        exec = "${gta6-larp}/bin/gta6-larp";
        inherit icon;
        categories = ["Game"];
      };

      gta6-larp-main = {
        name = "GTA VI (larp main)";
        exec = "${gta6-larp-main}/bin/gta6-larp-main";
        inherit icon;
        categories = ["Game"];
      };
    };
  };
}
