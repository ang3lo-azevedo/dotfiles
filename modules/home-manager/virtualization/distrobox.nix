{config, ...}: let
  boxHome = name: "${config.xdg.dataHome}/distrobox/${name}";
in {
  programs.distrobox = {
    enable = true;

    containers = {
      kali = {
        image = "docker.io/kalilinux/kali-rolling:latest";
        home = boxHome "kali";
        additional_packages = "kali-linux-headless";
        # Mask tpm-udev tmpfiles to prevent chown failure in rootless container
        pre_init_hooks = "mkdir -p /etc/tmpfiles.d && : > /etc/tmpfiles.d/tpm-udev.conf";
      };

      blackarch = {
        image = "docker.io/library/archlinux:latest";
        home = boxHome "blackarch";
        additional_packages = "curl";
        init_hooks = "grep -q blackarch /etc/pacman.conf || { curl -fsSL -o /tmp/strap.sh https://blackarch.org/strap.sh && bash /tmp/strap.sh; }";
      };
    };
  };
}
