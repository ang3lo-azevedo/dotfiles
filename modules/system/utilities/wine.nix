{
  pkgs,
  lib,
  ...
}: {
  environment.systemPackages = [
    pkgs.wineWow64Packages.full
    pkgs.winetricks
  ];

  boot.kernel.sysctl = {
    # mkDefault: platformOptimizations sets it too
    "vm.max_map_count" = lib.mkDefault 2147483642;
  };
}
