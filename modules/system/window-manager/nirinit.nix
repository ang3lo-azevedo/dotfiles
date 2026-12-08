{
  inputs,
  config,
  lib,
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
      # Launched in a fixed layout by niri's right-screen.sh instead.
      # Skip dev.zed.Zed too: Zed restores its own session on first launch, so
      # spawning it once per saved window creates N-1 extra blank windows.
      skip.apps = [
        "app.btop"
        "app.nix-config-term"
        "com.discord.libdiscord"
        "dev.zed.Zed"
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
    # Restart=always would otherwise bring the session target back up right
    # after niri exits, before the next niri has set NIRI_SOCKET, and every
    # session service then starts without a compositor
    wants = lib.mkForce [];
  };

  environment.systemPackages = [config.services.nirinit.package];
}
