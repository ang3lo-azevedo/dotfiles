{
  lib,
  pkgs,
  ...
}: {
  programs.swaylock = {
    enable = true;
    # PAM runs its modules one after the other, so the finger is read outside it
    # to work at the same time as the face scan and the password
    package = pkgs.writeShellApplication {
      name = "swaylock";
      runtimeInputs = [pkgs.coreutils pkgs.fprintd];
      runtimeEnv.SWAYLOCK = lib.getExe pkgs.swaylock;
      text = builtins.readFile ./scripts/swaylock-fingerprint.sh;
    };
    settings.font = "Lilex Nerd Font";
  };

  /*
     xdg.configFile."swaylock" = {
    source = swaylockDir;
    recursive = true;
  };
  */
}
