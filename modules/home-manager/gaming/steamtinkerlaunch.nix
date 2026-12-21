{
  config,
  lib,
  pkgs,
  ...
}: {
  # Default template applied to Steam games launched via SteamTinkerLaunch.
  # Kept writable so STL can still edit it from the UI.
  home.activation.steamtinkerlaunchGamemode = lib.hm.dag.entryAfter ["writeBoundary"] ''
    conf="${config.xdg.configHome}/steamtinkerlaunch/default_template.conf"
    if [ -e "$conf" ]; then
      if ${pkgs.gnugrep}/bin/grep -q '^USEGAMEMODERUN=' "$conf"; then
        ${pkgs.gnused}/bin/sed -i 's/^USEGAMEMODERUN=.*/USEGAMEMODERUN="1"/' "$conf"
      else
        printf '\nUSEGAMEMODERUN="1"\n' >> "$conf"
      fi
    fi
  '';
}
