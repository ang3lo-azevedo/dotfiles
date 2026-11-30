{
  pkgs,
  inputs,
  ...
}: {
  # Unset QT_STYLE_OVERRIDE to prevent kvantum crash on Qt Quick
  home.packages = [
    (inputs.nix-wrapper-modules.lib.evalPackage [
      {inherit pkgs;}
      ({wlib, ...}: {
        imports = [wlib.modules.default];
        package = pkgs.xr.kaon;
        binName = "kaon";
        unsetVar = ["QT_STYLE_OVERRIDE"];
      })
    ])
  ];
}
