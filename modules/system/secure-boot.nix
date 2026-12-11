{
  lib,
  pkgs,
  ...
}: {
  boot = {
    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      autoGenerateKeys.enable = true;
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
      };
      measuredBoot = {
        enable = true;
        pcrs = [
          0
          4
          7
        ];
      };
      # the ESP is small
      configurationLimit = 3;
    };
    loader.systemd-boot = {
      enable = lib.mkForce false;
      configurationLimit = lib.mkForce 8;
    };
  };

  environment.systemPackages = [
    pkgs.sbctl
    (pkgs.writeShellScriptBin "systemd-pcrlock" "exec ${pkgs.systemd}/lib/systemd/systemd-pcrlock \"$@\"")
  ];
}
