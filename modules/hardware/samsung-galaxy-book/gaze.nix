{
  config,
  inputs,
  pkgs,
  ...
}: {
  imports = [inputs.gaze.nixosModules.default];

  services.gaze = {
    enable = true;
    # zstd-sys in gaze requires system libzstd
    package = inputs.gaze.packages.${pkgs.stdenv.hostPlatform.system}.gaze.overrideAttrs (old: {
      buildInputs = (old.buildInputs or []) ++ [pkgs.zstd];
    });

    settings = {
      cameras.rgb = "/dev/video${toString config.hardware.samsungGalaxyBook.webcamFixBook5.loopbackVideoNr}";

      storage.encrypt_templates = true;
    };

    # sudo stays fingerprint-only
    pam.defaultServices = ["polkit-1"];
  };

  # not on login: the camera relay only starts inside the session
  security.pam.services.swaylock.gaze = {
    enable = true;
    # run the face scan alongside the password prompt so typing the password and
    # pressing enter unlocks right away instead of waiting out the scan
    simultaneous = true;
  };
}
