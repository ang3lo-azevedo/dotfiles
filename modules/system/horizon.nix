{inputs, ...}: {
  imports = [inputs.horizon.nixosModules.default];

  # Enables horizon launcher and adds runtime libraries to nix-ld
  programs.horizon.enable = true;
}
