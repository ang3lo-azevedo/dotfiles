_: let
  sharedSettings = import ../shared-settings.nix;
in {
  # no programs.cursor module in home-manager
  xdg.configFile."Cursor/User/settings.json".text = builtins.toJSON sharedSettings.sharedSettings;
}
