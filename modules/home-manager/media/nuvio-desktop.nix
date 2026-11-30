{
  pkgs,
  inputs,
  ...
}: {
  home.packages = [
    (inputs.nix-wrapper-modules.lib.evalPackage [
      {inherit pkgs;}
      ({wlib, ...}: {
        imports = [wlib.modules.default];
        package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.nuvio;
        binName = "nuvio";

        # Force x11 with 2x scaling for HiDPI
        unsetVar = ["WAYLAND_DISPLAY"];
        env = {
          XDG_SESSION_TYPE = "x11";
          GDK_SCALE = "2";
          GDK_DPI_SCALE = "2";
          QT_SCALE_FACTOR = "2";
          QT_AUTO_SCREEN_SCALE_FACTOR = "0";
        };
        runShell = [''export JAVA_TOOL_OPTIONS="$JAVA_TOOL_OPTIONS -Dsun.java2d.uiScale=2"''];
      })
    ])
  ];
}
