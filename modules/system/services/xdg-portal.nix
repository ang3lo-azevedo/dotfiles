{
  lib,
  pkgs,
  ...
}: {
  xdg.portal = {
    enable = true;
    config = {
      common.default = [
        "gtk"
      ];

      # Gnome portal provides ScreenCast and Screenshot for niri
      niri = {
        default = lib.mkForce [
          "gnome"
          "gtk"
        ];
        "org.freedesktop.impl.portal.ScreenCast" = [
          "gnome"
        ];
        "org.freedesktop.impl.portal.Screenshot" = [
          "gnome"
        ];
        "org.freedesktop.impl.portal.FileChooser" = [
          "termfilechooser"
        ];
        "org.freedesktop.impl.portal.OpenURI" = [
          "gtk"
        ];
      };
    };
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
      xdg-desktop-portal-termfilechooser
    ];
  };
}
