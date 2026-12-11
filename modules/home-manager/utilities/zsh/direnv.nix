{
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    # caches the devshell instead of re-evaluating the flake on every cd
    nix-direnv.enable = true;
  };
}
