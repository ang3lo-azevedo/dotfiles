{pkgs, ...}: let
  # NomaiVR changes the action manifest path, which xrizer asserts against
  xrizer = pkgs.xrizer.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace src/input/action_manifest.rs \
          --replace-fail 'assert_eq!(p, manifest_path);' \
            'if p.as_path() != manifest_path { warn!("action manifest path changed from {} to {}", p.display(), manifest_path.display()); }'
      '';
  });
in {
  services.wivrn = {
    enable = true;
    openFirewall = true;
    package = pkgs.wivrn.override {inherit xrizer;};
    autoStart = true;
  };

  programs.steam = {
    package = pkgs.steam.override {
      extraProfile = ''
        export PRESSURE_VESSEL_IMPORT_OPENXR_1_RUNTIMES=1
        unset TZ
      '';
    };
  };
}
