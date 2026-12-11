{
  inputs,
  config,
  lib,
  ...
}: {
  imports = [inputs.nirinit.nixosModules.nirinit];

  services.nirinit = {
    enable = true;
    settings = {
      launch = {
        "com.mitchellh.ghostty" = "ghostty";
        "org.mozilla.firefox" = "firefox";
        "Code" = "code";
        "Spotify" = "spotify";
        "com.discord.libdiscord" = "sunbird";
        "sunbird" = "sunbird";
      };
      # right-screen.sh lays these out. Zed restores its own session, so one
      # spawn per saved window would leave extra blank windows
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

  # a restart on switch would reopen every window mid-session
  systemd.user.services.nirinit = {
    restartIfChanged = false;
    stopIfChanged = false;
    # with Restart=always it would restart the session target before the next
    # niri sets NIRI_SOCKET
    wants = lib.mkForce [];
  };

  environment.systemPackages = [config.services.nirinit.package];
}
