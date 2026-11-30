{
  inputs,
  config,
  ...
}: {
  imports = [inputs.nirinit.nixosModules.nirinit];

  services.nirinit = {
    enable = true;
    # You can configure custom launch commands for specific app_ids here:
    settings = {
      launch = {
        "com.mitchellh.ghostty" = "ghostty";
        "org.mozilla.firefox" = "firefox";
        "Code" = "code";
        "Spotify" = "spotify";
        "com.discord.libdiscord" = "sunbird";
        "sunbird" = "sunbird";
      };
      # Launched in a fixed layout by niri's right-screen.sh instead
      skip.apps = [
        "app.btop"
        "app.nix-config-term"
        "com.discord.libdiscord"
        "equibop"
        "sunbird"
        "zapfast"
      ];
    };
  };

  # Prevent nixos-rebuild switch from restarting nirinit and re-opening all windows mid-session
  systemd.user.services.nirinit = {
    restartIfChanged = false;
    stopIfChanged = false;
  };

  environment.systemPackages = [config.services.nirinit.package];
}
