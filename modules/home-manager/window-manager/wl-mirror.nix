{pkgs, ...}: {
  # niri has no native output mirroring, so wl-mirror provides it for projecting.
  home.packages = with pkgs; [
    wl-mirror
  ];
}
