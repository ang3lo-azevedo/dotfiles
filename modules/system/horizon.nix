{inputs, ...}: {
  imports = [inputs.horizon.nixosModules.default];

  # also adds its runtime libraries to nix-ld
  programs.horizon.enable = true;
}
