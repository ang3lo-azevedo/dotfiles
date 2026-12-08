{
  lib,
  options,
  pkgs,
  ...
}: let
  extraPackages = with pkgs; [
    intel-compute-runtime
    intel-media-driver
  ];
in
  lib.mkMerge [
    {
      hardware.graphics.extraPackages = extraPackages;
    }
    (lib.optionalAttrs (options ? chaotic) {
      chaotic.mesa-git.extraPackages = extraPackages;
    })
  ]
