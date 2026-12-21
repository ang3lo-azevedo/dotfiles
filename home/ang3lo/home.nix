{inputs, ...}: {
  home = {
    username = "ang3lo";
    homeDirectory = "/home/ang3lo";
    stateVersion = "26.05";
    enableNixpkgsReleaseCheck = false;
    sessionVariables = {
      EDITOR = "zeditor";
      BROWSER = "zen-beta";
      TERMINAL = "ghostty";
      EXPLORER = "$TERMINAL +new-window -e yazi";
      MUSIC_PLAYER = "spotify";
      DISCORD = "discord-phoenix";
      YOUTUBE_PLAYER = "grayjay";
    };
  };

  imports = [
    inputs.stylix.homeModules.stylix
    "${inputs.self}/modules/home-manager"
  ];

  programs.home-manager.enable = true;

  stylix.overlays.enable = false;
  # Home Manager master is on 27.05 while Stylix master still declares 26.11
  stylix.enableReleaseChecks = false;
}
