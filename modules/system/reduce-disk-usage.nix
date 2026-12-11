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
      options = "--delete-older-than 3d";
    };

    settings = {
      auto-optimise-store = true;
    };
  };

  services.journald.settings.Journal.SystemMaxUse = "200M";
}
