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
      # Use webcam loopback node
      cameras.rgb = "/dev/video${toString config.hardware.samsungGalaxyBook.webcamFixBook5.loopbackVideoNr}";

      # Encrypt enrolled face templates with TPM
      storage.encrypt_templates = true;
    };

    # sudo stays fingerprint-only
    pam.defaultServices = ["polkit-1"];
  };

  # Keep login off gaze: camera relay only starts within the user session
  security.pam.services.swaylock.gaze.enable = true;
}
