{pkgs, ...}: {
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
  };

  gtk = {
    enable = true;
    # Adwaita/hicolor miss icons for many apps (codium, android-studio,
    # nm-connection-editor), while Papirus covers almost everything.
    iconTheme = {
      package = pkgs.vimix-icon-theme;
      name = "Vimix-dark";
    };
    gtk3.extraConfig.gtk-enable-primary-paste = false;
    gtk4.extraConfig.gtk-enable-primary-paste = false;
  };
}
