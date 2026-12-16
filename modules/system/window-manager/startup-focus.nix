{
  lib,
  pkgs,
  ...
}: let
  # While this include is non-empty, no window grabs focus on open, so the login
  # restore (nirinit and right-screen.sh) builds the layout without the view
  # scrolling to each new app. right-screen.sh empties it and reloads at the end.
  no-focus = pkgs.writeShellScript "niri-no-focus" ''
    cat > "$1" <<'KDL'
    window-rule {
        open-focused false
    }
    KDL
  '';
in {
  # niri reads window rules once at startup, so write it before niri starts to
  # also catch the windows nirinit restores in parallel.
  systemd.user.services.niri.serviceConfig.ExecStartPre = lib.mkAfter [
    "-${no-focus} %t/niri-no-focus.kdl"
  ];

  # niri warns on reload if the optional include is missing
  systemd.user.tmpfiles.rules = [
    "f %t/niri-no-focus.kdl 0644 - - -"
  ];
}
