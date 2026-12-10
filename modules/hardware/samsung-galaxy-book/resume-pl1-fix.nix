{
  inputs,
  lib,
  ...
}: let
  localPath = inputs.self + "/pkgs/samsung-galaxy-book-linux-fixes";
  fixesSrc =
    if builtins.pathExists (localPath + "/nixos/resume-pl1-fix.nix")
    then localPath
    else inputs.samsung-galaxy-book-linux-fixes;
in {
  imports = [
    (fixesSrc + "/nixos/resume-pl1-fix.nix")
  ];

  hardware.samsungGalaxyBook.resumePl1Fix.enable = lib.mkDefault true;
}
