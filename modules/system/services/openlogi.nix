{
  lib,
  pkgs,
  ...
}: {
  programs.openlogi.enable = true;

  # Upstream nixpkgs programs.openlogi omits the agent user unit
  systemd.user.services.openlogi-agent = {
    description = "OpenLogi background agent";
    wantedBy = ["graphical-session.target"];
    after = ["graphical-session.target"];
    partOf = ["graphical-session.target"];

    serviceConfig = {
      ExecStart = lib.getExe' pkgs.openlogi "openlogi-agent";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
