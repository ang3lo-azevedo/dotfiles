{
  nix = {
    optimise = {
      automatic = true;
      dates = [
        "03:45"
      ];
    };

    gc = {
      automatic = true;
      dates = "daily";
      randomizedDelaySec = "1h";
      options = "--delete-older-than 3d";
    };
  };

  # Persistent timers catch up the moment the laptop wakes, all at once, so keep
  # the store maintenance from competing with the session
  systemd.services = let
    background = {
      Nice = 19;
      IOSchedulingClass = "idle";
      CPUSchedulingPolicy = "idle";
    };
  in {
    nix-gc.serviceConfig = background;
    nix-optimise.serviceConfig = background;
  };

  services.journald.settings.Journal.SystemMaxUse = "200M";
}
