{
  lib,
  pkgs,
  ...
}: {
  home.packages = [
    (lib.setPrio 15 pkgs.unstable.binutils)
  ];
}
