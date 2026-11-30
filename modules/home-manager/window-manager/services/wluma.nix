{pkgs, ...}: let
  # Percentage taken off the brightness set by hand, from a black screen ("0") to a white one ("100"),
  # for each time-of-day name below. This works from the first start: nothing has to be learned.
  predictor.manual.thresholds = {
    night = {
      "0" = 30;
      "100" = 60;
    };
    dark = {
      "0" = 15;
      "100" = 40;
    };
    dim = {
      "0" = 0;
      "100" = 20;
    };
    normal = {
      "0" = 0;
      "100" = 15;
    };
    bright = {
      "0" = 0;
      "100" = 10;
    };
  };
in {
  services.wluma = {
    enable = true;
    # Patches: clamp target brightness, restore pre-reduction level on exit, and cap max brightness
    package = pkgs.wluma.overrideAttrs (old: {
      patches =
        (old.patches or [])
        ++ [
          ./wluma-unreachable-target.patch
          ./wluma-pre-reduction.patch
          ./wluma-brightness-cap.patch
        ];
    });
    settings = {
      # The laptop exposes no ambient light sensor, so the time of day stands in for it
      als.time.thresholds = {
        "0" = "night";
        "7" = "dark";
        "9" = "dim";
        "11" = "normal";
        "13" = "bright";
        "16" = "normal";
        "18" = "dark";
        "20" = "night";
      };

      output = {
        backlight = [
          {
            name = "eDP-1";
            path = "/sys/class/backlight/intel_backlight";
            capturer = "wayland";
            inherit predictor;
          }
        ];

        # Matched by model so they are found on whichever port they are plugged into.
        # A monitor that is not connected is skipped at startup.
        ddcutil = [
          {
            name = "MSI G27C4 E2";
            capturer = "wayland";
            inherit predictor;
          }
          {
            name = "MSI MP165 E6";
            capturer = "wayland";
            predictor = {
              manual.thresholds =
                predictor.manual.thresholds
                // {
                  night = {
                    "0" = 100;
                    "100" = 100;
                  };
                };
            };
          }
        ];
      };
    };
  };

  # DDC options for MSI monitors
  xdg.configFile."ddcutil/ddcutilrc".text = ''
    [global]
    options: --skip-ddc-checks
  '';

  # Created by the toggle in the swaync panel (monitor-brightness.sh) so that switching
  # automatic brightness off also holds across logins
  systemd.user.services.wluma = {
    Unit.ConditionPathExists = "!%S/wluma-disabled";
    Service = {
      # Notes the screens wluma can see, so output-watch.sh can tell which ones it missed
      ExecStartPre = "-%h/.config/scripts/display/output-watch.sh record";
      ExecStopPost = "-%h/.config/scripts/display/monitor-brightness.sh undim";
      # At night wluma must not hold the screens until the next timer run, up to five minutes
      # after a login or a replugged screen: the ramp stops it and dims them right away.
      # Not blocking, as the ramp waits on a stop of this very unit
      ExecStartPost = "-${pkgs.systemd}/bin/systemctl --user start --no-block night-ramp.service";
    };
  };

  # wluma never looks for screens again after starting, and at login it starts before the
  # eGPU is up. The script is symlinked from the repo, so edits take effect without rebuilding.
  systemd.user.services.output-watch = {
    Unit = {
      Description = "Restart wluma when a screen it missed is plugged in";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "%h/.config/scripts/display/output-watch.sh";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = ["graphical-session.target"];
  };
}
