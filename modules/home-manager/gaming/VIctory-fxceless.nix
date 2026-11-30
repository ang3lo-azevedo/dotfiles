{
  pkgs,
  inputs,
  ...
}: let
  victoryPkg =
    (pkgs.VIctory-fxceless.override {
      proton-ge-bin =
        inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.proton-cachyos-bin_x86_64_v3;
    }).overrideAttrs
    (old: {
      preferLocalBuild = true;
      requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
    });
in {
  home.packages = [victoryPkg];
}
