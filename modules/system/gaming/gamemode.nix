{
  lib,
  pkgs,
  ...
}: let
  # Paused while a game runs and restored after. auto-cpufreq has to go or it
  # keeps reasserting the powersave governor over GameMode's performance one.
  # restic, llama-swap and the user daemons free CPU, IO, VRAM and the camera.
  resumedUnits = [
    "auto-cpufreq.service"
    "llama-swap.service"
    "restic-backups-gdrive-shared.timer"
    "restic-backups-nas.timer"
  ];
  # started again by their timers
  backupUnits = [
    "restic-backups-gdrive-shared.service"
    "restic-backups-nas.service"
  ];

  # gamemoded launches these as the user, so user units and swaync reach the
  # session directly while the system units lean on the polkit rule below.
  mkHook = name: text: sysUnits:
    pkgs.writeShellApplication {
      inherit name text;
      runtimeInputs = [pkgs.systemd pkgs.swaynotificationcenter];
      runtimeEnv = {
        SYS_UNITS = sysUnits;
        USER_UNITS = ["syncthing.service" "wluma.service"];
      };
    };

  startHook = mkHook "gamemode-start" (builtins.readFile ./scripts/gamemode-start.sh) (resumedUnits ++ backupUnits);
  endHook = mkHook "gamemode-end" (builtins.readFile ./scripts/gamemode-end.sh) resumedUnits;
in {
  # gamemode ships a polkit rule granting its governor, cpu, gpu and procsys
  # (split-lock) helpers only to this group, so without it desiredgov and the
  # privileged tweaks are denied
  users.users.ang3lo.extraGroups = ["gamemode"];

  programs.gamemode = {
    enable = true;
    settings = {
      general = {
        renice = 10;
        inhibit_screensaver = 1;
        desiredgov = "performance";
      };
      custom = {
        start = lib.getExe startHook;
        end = lib.getExe endHook;
      };
    };
  };

  # Let the games session pause these specific system units without a password
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" && subject.user == "ang3lo") {
        var unit = action.lookup("unit");
        if (unit && (unit == "auto-cpufreq.service" || unit == "llama-swap.service" || unit.indexOf("restic-backups-") == 0)) {
          return polkit.Result.YES;
        }
      }
    });
  '';
}
