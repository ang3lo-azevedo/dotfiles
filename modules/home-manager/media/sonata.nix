{
  pkgs,
  inputs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  # nixpkgs already ships an unrelated "sonata" (an MPD client), so pull this
  # music player straight from its own flake rather than through pkgs.
  sonata = inputs.sonata.packages.${system};

  # Upstream gitignores desktop-ui/dist and its flake never builds the frontend,
  # so the Tauri bundle fails on a missing frontendDist. Build the Vite frontend
  # here and drop it in before the Rust compile.
  frontend = pkgs.buildNpmPackage {
    pname = "sonata-desktop-ui";
    inherit (sonata.sonata-desktop) version;
    src = "${inputs.sonata}/desktop-ui";
    npmDepsHash = "sha256-zB++/OpnRbGJVPbpa7vIA+Kjnn9sBiTPD0dhXN3tgOs=";
    dontNpmInstall = true;
    installPhase = "cp -r dist $out";
  };

  sonata-desktop = sonata.sonata-desktop.overrideAttrs (old: {
    preBuild =
      (old.preBuild or "")
      + ''
        cp -r ${frontend} desktop-ui/dist
      '';
  });
in {
  home.packages = [
    sonata.sonata # terminal client
    sonata-desktop # Tauri GUI
  ];
}
