{pkgs, ...}: let
  python = pkgs.python3.withPackages (p: [p.pygobject3]);

  fileManager1Shim = pkgs.writeShellScript "file-manager1-shim" ''
    export GI_TYPELIB_PATH="${pkgs.glib.out}/lib/girepository-1.0"
    exec ${python}/bin/python3 -I ${./file-manager1-shim.py} ${pkgs.nautilus}/bin/nautilus
  '';
in {
  home.packages = with pkgs; [
    nautilus
    adwaita-icon-theme
  ];

  # The niri session never exports XDG_SESSION_CLASS to the user manager, so the
  # LocalSearch unit's ConditionEnvironment=XDG_SESSION_CLASS=user skips it and
  # every Nautilus launch stalls on the failed Tracker3.Miner.Files activation.
  systemd.user.sessionVariables.XDG_SESSION_CLASS = "user";

  # xdg-desktop-portal stops answering while its ShowItems call to Nautilus is
  # pending, and a cold Nautilus calls the portal during startup, so "show in
  # folder" from any portal client deadlocked until the 25s D-Bus timeout.
  # ~/.local/share comes first in the D-Bus search path, shadowing Nautilus' own.
  xdg.dataFile."dbus-1/services/org.freedesktop.FileManager1.service".text = ''
    [D-BUS Service]
    Name=org.freedesktop.FileManager1
    Exec=${fileManager1Shim}
  '';
}
