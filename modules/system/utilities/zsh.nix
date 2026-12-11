{pkgs, ...}: {
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    syntaxHighlighting.enable = true;
  };

  environment.shells = with pkgs; [zsh];

  users.defaultUserShell = pkgs.zsh;
}
