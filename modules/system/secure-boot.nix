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
      # Keep 3 generations to stay within ESP size limits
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
