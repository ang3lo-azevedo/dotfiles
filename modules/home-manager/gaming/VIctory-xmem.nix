# GTA VI through VIctory-xmem, which runs in the victory-xmem distrobox
# (virtualization/distrobox.nix). Game settings live in the box, in
# ~/VIctory-xmem/run.conf. `gta6 --update` pulls and builds the latest xmem.
{
  config,
  pkgs,
  ...
}: let
  box = "victory-xmem";
  gamesUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa";
  dump = "games/gtavii/GTA6.Xbox.v1.0.2.1-CYBERLEEK";

  gta6 = pkgs.writeShellApplication {
    name = "gta6";
    runtimeInputs = [
      config.programs.distrobox.package
      pkgs.udisks
      pkgs.util-linux
      pkgs.procps
    ];
    text = ''
      games="/run/media/$USER/${gamesUuid}"

      if pgrep -f 'victory\.exe run' > /dev/null; then
        echo "GTA VI is already running." >&2
        exit 1
      fi

      # xmem itself is on this drive too (virtualization/distrobox.nix), so
      # even an update needs it
      # Right after the drive appears udisks may not know it yet
      for _ in $(seq 10); do
        mountpoint -q "$games" && break
        udisksctl mount -b /dev/disk/by-uuid/${gamesUuid} || sleep 1
      done

      # A drive mounted after the box started stays invisible inside it until
      # the box restarts
      if ! distrobox enter ${box} -- test -d "$games/${dump}"; then
        echo "Restarting the ${box} box so it sees the games drive..."
        distrobox stop --yes ${box}
      fi

      if [ "''${1:-}" = --update ]; then
        # setup.sh rebuilds whatever the pull changed: Mesa, vkd3d-proton and
        # victory.exe. A new shader translator makes the next start prepare
        # every pipeline again. A pull that is not a fast-forward stops here
        exec distrobox enter ${box} -- bash -lc 'cd ~/VIctory-xmem && tools/backup-saves.sh && git pull --ff-only && exec ./setup.sh'
      fi

      # xmem's Mesa only drives AMD cards, so without the eGPU it cannot start
      amd=false
      for card in /sys/class/drm/card*/device/vendor; do
        if [ "$(cat "$card" 2>/dev/null)" = 0x1002 ]; then amd=true; fi
      done
      if ! $amd; then
        echo "The eGPU is not connected." >&2
        exit 1
      fi

      exec distrobox enter ${box} -- bash -lc 'cd ~/VIctory-xmem && exec ./run.sh play "$@"' gta6 "$@"
    '';
  };
in {
  home.packages = [gta6];

  xdg.desktopEntries.gta6 = {
    name = "GTA VI";
    exec = "${gta6}/bin/gta6";
    icon = "applications-games";
    categories = ["Game"];
    comment = "GTA VI (Xbox Series build) through VIctory-xmem on the eGPU";
  };
}
