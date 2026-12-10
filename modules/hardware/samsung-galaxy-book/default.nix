{...}: {
  imports = [
    ./audio.nix
    ./display-brightness.nix
    ./egpu-disconnect.nix
    ./egpu-mouse-fix.nix
    ./fingerprint.nix
    ./gaze.nix
    ./fn-keys
    ./resume-pl1-fix.nix
    ./webcam.nix
    ./usbc-video-fix.nix
  ];
}
