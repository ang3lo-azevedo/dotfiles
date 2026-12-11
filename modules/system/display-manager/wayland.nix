{
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";

    MOZ_ENABLE_WAYLAND = "1";
    SDL_VIDEODRIVER = "wayland";
    QT_QPA_PLATFORM = "wayland";
    QT_AUTO_SCREEN_SCALE_FACTOR = "1";

    XDG_SESSION_TYPE = "wayland";
  };
}
