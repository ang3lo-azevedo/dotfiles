{pkgs, ...}: {
  imports = [
    ./python
    ./java
    ./android
    ./git.nix
    ./lazygit.nix
    ./code-editors
    ./adb.nix
    ./make.nix
    ./just.nix
    ./go.nix
    ./latex.nix
    ./typst.nix
    ./game-dev
    ./tmux.nix
  ];

  home.packages = with pkgs; [
    nixfmt
    nil
    nix-output-monitor
    nvd
    nix-tree
    cargo
    nodejs
  ];
}
