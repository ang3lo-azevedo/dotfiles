{
  pkgs,
  lib,
  ...
}: let
  pyEnv = pkgs.python3.withPackages (ps: [ps.evdev]);

  # Zed and other GPUI/Wayland apps never bind wl_touch, so the compositor drops
  # every tap. While a listed app is focused this reads the touchscreen and gives
  # it phone-style touch: a tap clicks, a one-finger drag scrolls, and selecting
  # text needs a long-press first and then a drag. Two fingers also scroll.
  # Touch-native apps are untouched because emulation stays off for them.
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
      # Comma-separated app-ids that lack touch support, so taps become clicks there
      Environment = ["TOUCH_EMU_APPS=dev.zed.Zed"];
      ExecStart = lib.getExe starter;
      Restart = "always";
      RestartSec = "3";
    };

    Install.WantedBy = ["graphical-session.target"];
  };
}
