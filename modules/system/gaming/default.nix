{inputs, ...}: {
  imports = [
    ./steam
    ./cpuid-fault.nix
    ./gamemode.nix
    ./openrgb.nix
    ./vr
    inputs.steam-config-nix.nixosModules.default
    inputs.nix-gaming.nixosModules.platformOptimizations
  ];

  # nix-gaming cache lives in binary-cache.nix
}
