{
  lib,
  pkgs,
  ...
}: let
  # niri renders on the eGPU if it's there at login. Off: no fps gain in GTA VI
  # and the eGPU can then only be detached after logging out
  renderOnEgpu = false;

  egpu-disconnect = pkgs.writeShellApplication {
    name = "egpu-disconnect";
    runtimeInputs = [
      pkgs.psmisc
      pkgs.procps
    ];
    text = builtins.readFile ./scripts/egpu-disconnect.sh;
  };

  # niri only reads render-drm-device at startup, so pick it before niri starts.
  # Never fails, niri must always start
  niri-egpu-render = pkgs.writeShellApplication {
    name = "niri-egpu-render";
    runtimeInputs = [pkgs.coreutils];
    bashOptions = [];
    text = builtins.readFile ./scripts/niri-egpu-render.sh;
  };
in {
  environment.systemPackages = [egpu-disconnect];

  # empty it when off, /run/user can outlive a logout
  systemd.user.services.niri.serviceConfig.ExecStartPre =
    if renderOnEgpu
    then ["-${lib.getExe niri-egpu-render} %t/niri-egpu-render.kdl"]
    else ["-${pkgs.coreutils}/bin/truncate -s 0 %t/niri-egpu-render.kdl"];

  # niri warns on reload if the includes are missing
  systemd.user.tmpfiles.rules = [
    "f %t/niri-egpu-ignore.kdl 0644 - - -"
    "f %t/niri-egpu-render.kdl 0644 - - -"
  ];
}
