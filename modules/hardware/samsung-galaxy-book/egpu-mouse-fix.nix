{pkgs, ...}: let
  rebind-mouse = pkgs.writeShellApplication {
    name = "egpu-mouse-rebind";
    text = builtins.readFile ./scripts/egpu-mouse-rebind.sh;
  };
in {
  systemd.services.egpu-mouse-rebind = {
    description = "Re-enumerate the Logitech receiver after the eGPU connects";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${rebind-mouse}/bin/egpu-mouse-rebind";
    };
  };

  # amdgpu binds after the glitch, and the eGPU is the only AMD device
  services.udev.extraRules = ''
    ACTION=="bind", SUBSYSTEM=="pci", DRIVER=="amdgpu", RUN+="${pkgs.systemd}/bin/systemctl start --no-block egpu-mouse-rebind.service"
  '';
}
