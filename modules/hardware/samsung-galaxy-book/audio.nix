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

  # Prevent the service from deleting I2C devices when it stops (e.g. when Thunderbolt is unplugged and sound.target is affected)
  # Deleting the I2C devices while the audio driver is active causes a kernel panic/freeze.
  systemd.services.max98390-hda-i2c-setup.serviceConfig.ExecStop =
    lib.mkForce "${pkgs.coreutils}/bin/true";
}
