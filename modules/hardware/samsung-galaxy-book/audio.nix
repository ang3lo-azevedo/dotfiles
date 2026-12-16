{
  inputs,
  lib,
  pkgs,
  ...
}: let
  localPath = inputs.self + "/pkgs/samsung-galaxy-book-linux-fixes";
  fixesSrc =
    if builtins.pathExists (localPath + "/nixos/samsung-speaker-fix.nix")
    then localPath
    else inputs.samsung-galaxy-book-linux-fixes;
in {
  imports = [
    "${fixesSrc}/nixos/samsung-speaker-fix.nix"
  ];

  # Build from the merged submodule rather than the pinned upstream v0.3.26 tag
  hardware.samsungGalaxyBook.speakerFix.source = lib.mkDefault "local";

  # deleting the I2C devices while the audio driver is active freezes the kernel,
  # and the service stops on Thunderbolt unplug
  systemd.services.max98390-hda-i2c-setup.serviceConfig.ExecStop =
    lib.mkForce "${pkgs.coreutils}/bin/true";

  # Per-amp tuning the driver auto-loads by this name. hardware.firmware wants
  # eval-time store paths, which an agenix secret is not, so decrypt it into the
  # kernel's built-in /lib/firmware search instead. Encrypted as the repo is public.
  age.secrets."max98390-galaxybook.bin" = {
    file = inputs.self + "/secrets/max98390-galaxybook.bin.age";
    path = "/lib/firmware/max98390-galaxybook.bin";
    owner = "root";
    group = "root";
    mode = "0444";
    symlink = false;
  };
}
