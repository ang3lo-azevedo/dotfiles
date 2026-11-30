{
  nix = {
    optimise = {
      automatic = true;
      dates = [
        "03:45"
      ];
    };

    # Keep 3 days of generations
    gc = {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 3d";
    };

    settings = {
      auto-optimise-store = true;
    };
  };

  # Cap systemd journal size
  services.journald.settings.Journal.SystemMaxUse = "200M";
}
