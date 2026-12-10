{pkgs, ...}: {
  home.packages = with pkgs; [
    intellij-idea
    #jetbrains.idea-oss
  ];
}
