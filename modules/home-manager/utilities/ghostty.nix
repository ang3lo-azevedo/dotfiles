{config, ...}: {
  programs.ghostty = {
    enable = true;
    settings = {
      window-decoration = "none";
      window-padding-y = "12,12";
      window-padding-x = "12,12";
      window-padding-balance = true;
      confirm-close-surface = false;

      # Niri spawns Ghostty from the CLI, where single-instance defaults off, so every
      # window cold-starts GTK/GPU/fontconfig. Forcing it on lets new windows attach to
      # the running process and open instantly.
      gtk-single-instance = true;

      # Remote hosts rarely carry the xterm-ghostty terminfo, so ssh sessions
      # break keys, colors and clear. ssh-terminfo copies it over on connect,
      # ssh-env sets the TERM fallback. This key merges, so the other defaults stay.
      shell-integration-features = "ssh-env,ssh-terminfo";
    };
  };

  # "ghostty -e" still burns ~1.5s of GTK init in the launcher even when it hands
  # off, so -e launches go through "+new-window", which only messages the daemon
  # (~150ms). Starting it with the session keeps the first window fast too.
  xdg.configFile."systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source = "${config.programs.ghostty.package}/share/systemd/user/app-com.mitchellh.ghostty.service";
}
