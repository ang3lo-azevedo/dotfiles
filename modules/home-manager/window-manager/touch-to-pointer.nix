{
  pkgs,
  lib,
  ...
}: let
  pyEnv = pkgs.python3.withPackages (ps: [ps.evdev]);

  # Emulates phone-style touch (tap, one-finger drag-scroll, long-press select,
  # two-finger scroll) for any focused window not listed in TOUCH_NATIVE_APPS.
  # Wayland never exposes whether a client binds wl_touch, so this opts out
  # known touch-native apps instead of trying to detect support at runtime.
  starter = pkgs.writeShellApplication {
    name = "touch-to-pointer";
    runtimeInputs = [pyEnv pkgs.niri pkgs.gnugrep pkgs.coreutils];
    runtimeEnv.BRIDGE = ./scripts/touch-to-pointer.py;
    text = builtins.readFile ./scripts/touch-to-pointer.sh;
  };
in {
  systemd.user.services.touch-to-pointer = {
    Unit = {
      Description = "Phone-style touch (tap, drag-scroll, long-press select) for apps that ignore wl_touch";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };

    Service = {
      # Comma-separated app-ids with native wl_touch support, skipped to avoid double events
      Environment = [
        "TOUCH_NATIVE_APPS=zen,zen-beta,zen-twilight,firefox,org.mozilla.firefox,chromium,chromium-browser,google-chrome,helium,net.imput.helium,org.gnome.Nautilus,com.github.xournalpp.xournalpp,org.gnome.World.Secrets"
      ];
      ExecStart = lib.getExe starter;
      Restart = "always";
      RestartSec = "3";
    };

    Install.WantedBy = ["graphical-session.target"];
  };
}
