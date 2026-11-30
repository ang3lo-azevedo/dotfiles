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
        package = pkgs.sidequest;
        binName = "sidequest";
        runtimeLibs = [
          pkgs.libglvnd
          pkgs.libpulseaudio
          pkgs.vulkan-loader
        ];
        suffixVar = [
          [
            "LD_LIBRARY_PATH"
            ":"
            "/run/opengl-driver/lib"
          ]
        ];
      })
    ])
  ];
}
