{pkgs, ...}: let
  rebind-mouse = pkgs.writeShellApplication {
    name = "egpu-mouse-rebind";
    text = ''
      # connecting the eGPU knocks the Logitech receiver off the USB bus until
      # it's replugged, toggling authorized re-enumerates it
      for d in /sys/bus/usb/devices/*; do
        [ "$(cat "$d/idVendor" 2>/dev/null)" = "046d" ] || continue
        [ "$(cat "$d/idProduct" 2>/dev/null)" = "c53f" ] || continue
        echo 0 > "$d/authorized"
        sleep 1
        echo 1 > "$d/authorized"
      done
    '';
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
