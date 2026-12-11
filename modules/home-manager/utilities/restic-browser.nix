{
  pkgs,
  config,
  ...
}: {
  home.packages = with pkgs; [
    restic-browser
  ];

  # standard rclone config path, where Restic Browser looks
  home.file.".config/rclone/rclone.conf".source = config.lib.file.mkOutOfStoreSymlink "/run/agenix/rclone-conf";
}
