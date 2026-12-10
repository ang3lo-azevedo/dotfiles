{
  inputs,
  lib,
  ...
}: let
  localPath = inputs.self + "/pkgs/samsung-galaxy-book-linux-fixes";
  fixesSrc =
    if builtins.pathExists (localPath + "/nixos/webcam-fix-book5.nix")
    then localPath
    else inputs.samsung-galaxy-book-linux-fixes;
in {
  imports = [
    (fixesSrc + "/nixos/webcam-fix-book5.nix")
  ];

  hardware.samsungGalaxyBook.webcamFixBook5 = {
    enable = lib.mkDefault true;
    # ipu-bridge-fix already sets rotation
    videoFlip = false;
    loopbackVideoNr = 50;
    lowNoise.enable = true;
    relativeLuminanceTarget = 0.14;
    systray.enable = true;
    # Denoise and color calibration
    relayColorFilter = "videomedian filtersize=5 lum-only=false ! videobalance contrast=1.25 saturation=1.9 hue=-0.06 brightness=-0.11 ! videoconvert";
  };
}
