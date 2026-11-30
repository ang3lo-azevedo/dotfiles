{
  inputs,
  pkgs,
  ...
}: {
  # Upstream openlogi module from ang3lo-nur
  imports = [inputs.ang3lo-nur.nixosModules.openlogi];

  # Disable nixpkgs openlogi module to avoid duplicate option declarations
  disabledModules = ["programs/openlogi.nix"];

  programs.openlogi = {
    enable = true;
    launchAtLogin = true;

    # Use cached binary from nixpkgs instead of compiling from NUR source
    package = inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.openlogi;
  };
}
