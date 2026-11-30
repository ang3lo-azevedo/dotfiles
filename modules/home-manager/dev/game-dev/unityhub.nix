{pkgs, ...}: let
  unwrapped = pkgs.unityhub.override {
    extraLibs = p: [p.ncurses];
  };
in {
  home.packages = [
    (pkgs.symlinkJoin {
      name = "unityhub-${unwrapped.version}";
      paths = [unwrapped];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        rm -f "$out/bin/unityhub"
        makeWrapper "${unwrapped}/bin/unityhub" "$out/bin/unityhub" \
          --set-default GDK_SCALE 2 \
          --run 'if [ "$GDK_SCALE" = "2" ]; then export GDK_DPI_SCALE="''${GDK_DPI_SCALE:-0.5}"; fi'
      '';
    })
  ];
}
