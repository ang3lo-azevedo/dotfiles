{
  inputs,
  lib,
  ...
}: {
  imports = [
    (inputs.samsung-galaxy-book-linux-fixes + "/nixos/webcam-fix-book5.nix")
  ];

  hardware.samsungGalaxyBook.webcamFixBook5 = {
    enable = lib.mkDefault true;
    # ipu-bridge-fix already sets rotation
    videoFlip = false;
    loopbackVideoNr = 50;
    lowNoise.enable = true;
    exposureTarget = 1.7;
    systray.enable = true;
    # Denoise and color calibration
    relayColorFilter = "videomedian filtersize=5 lum-only=false ! videobalance contrast=1.25 saturation=1.9 hue=-0.06 brightness=-0.11 ! videoconvert";
  };
}
