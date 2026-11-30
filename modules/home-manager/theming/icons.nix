{
  pkgs,
  lib,
  config,
  ...
}: let
  home = config.home.homeDirectory;
  steamVrLogo = "${home}/.local/share/Steam/appcache/librarycache/250820/logo.png";
  steamVrDesktop = "${home}/.local/share/applications/valve-steamvr.desktop";
in {
  home = {
    # Fallback theme for missing icons in Vimix
    packages = with pkgs; [
      papirus-icon-theme
    ];

    # Remove unmanaged SteamVR desktop entry before Home Manager link check
    activation.dropSteamVrDesktop = lib.hm.dag.entryBefore ["checkLinkTargets"] ''
      if [ -e "${steamVrDesktop}" ] && [ ! -L "${steamVrDesktop}" ]; then
        $DRY_RUN_CMD rm -f "${steamVrDesktop}"
      fi
    '';
  };

  xdg = {
    dataFile = {
      # Expose ImHex icon to hicolor theme
      "icons/hicolor/scalable/apps/imhex.svg".source = "${pkgs.unstable.imhex}/share/pixmaps/imhex.svg";

      # SteamVR logo symlink for launcher icons
      "icons/hicolor/256x256/apps/steamvr.png".source = config.lib.file.mkOutOfStoreSymlink steamVrLogo;
    };

    desktopEntries = {
      stegsolve = {
        name = "Stegsolve";
        comment = "A steganographic image analyzer, solver and data extractor for challanges";
        exec = "stegsolve";
        icon = "applications-graphics";
        categories = ["Graphics"];
        type = "Application";
      };

      valve-steamvr = {
        name = "SteamVR";
        comment = "URI handler for steamvr://";
        exec = ''"${home}/.local/share/Steam/steamapps/common/SteamVR/bin/linux64/vrurlhandler" %U'';
        icon = "steamvr";
        terminal = false;
        type = "Application";
        categories = ["Game"];
        mimeType = ["x-scheme-handler/steamvr"];
      };
    };
  };
}
