{pkgs, ...}: let
  systemctl = "${pkgs.systemd}/bin/systemctl";
  swaync = "${pkgs.swaynotificationcenter}/bin/swaync-client";

  # Paused while a game runs and restored after. auto-cpufreq has to go or it
  # keeps reasserting the powersave governor over GameMode's performance one.
  # restic, ollama and the user daemons free CPU, IO, VRAM and the camera.
  sysUnits = [
    "auto-cpufreq.service"
    "ollama.service"
    "restic-backups-gdrive-shared.timer"
    "restic-backups-gdrive-shared.service"
    "restic-backups-nas.timer"
    "restic-backups-nas.service"
  ];
  userUnits = ["syncthing.service" "wluma.service"];

  # gamemoded launches these as the user, so user units and swaync reach the
  # session directly while the system units lean on the polkit rule below.
  # systemd 262 denies multi-unit stop/start calls under per-unit polkit rules,
  # so each system unit is toggled in its own systemctl call.
  startHook = pkgs.writeShellScript "gamemode-start" ''
    for unit in ${toString sysUnits}; do
      ${systemctl} --no-ask-password stop "$unit" || true
    done
    ${systemctl} --user stop ${toString userUnits} || true
    ${swaync} -dn || true
  '';

  endHook = pkgs.writeShellScript "gamemode-end" ''
    ${swaync} -df || true
    ${systemctl} --user reset-failed ${toString userUnits} || true
    ${systemctl} --user start ${toString userUnits} || true
    for unit in auto-cpufreq.service ollama.service restic-backups-gdrive-shared.timer restic-backups-nas.timer; do
      ${systemctl} --no-ask-password start "$unit" || true
    done
  '';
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
        start = toString startHook;
        end = toString endHook;
      };
    };
  };

  # Let the games session pause these specific system units without a password
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" && subject.user == "ang3lo") {
        var unit = action.lookup("unit");
        if (unit && (unit == "auto-cpufreq.service" || unit == "ollama.service" || unit.indexOf("restic-backups-") == 0)) {
          return polkit.Result.YES;
        }
      }
    });
  '';
}
