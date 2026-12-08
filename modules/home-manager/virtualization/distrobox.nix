{
  config,
  lib,
  ...
}: let
  boxHome = name: "${config.xdg.dataHome}/distrobox/${name}";

  # GTA VI's xmem checkout (its 14 GB of caches, the wine prefix, the saves
  # and the builds) lives on the games drive next to the game, linked from the
  # box's home. Not the whole home: distrobox's init runs as the container's
  # root, which cannot enter the user-only /run/media/<user> that udisks makes
  victoryXmemOnGames = "/run/media/${config.home.username}/5c0f37e8-7132-40a6-aa5b-e83c35ba83aa/games/gtavii/VIctory-xmem";
in {
  # Creates the link only where nothing exists yet
  systemd.user.tmpfiles.rules = ["L ${boxHome "victory-xmem"}/VIctory-xmem - - - - ${victoryXmemOnGames}"];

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

      # VIctory-xmem (GTA VI, see gaming/VIctory-xmem.nix) builds its own patched
      # Mesa, vkd3d-proton and victory.exe from source. The build is manual and
      # runs as the user, so it is not a hook: clone
      # https://github.com/lobomfz/VIctory-xmem to the games drive (linked into ~
      # by the tmpfiles rule above), then in the box run
      # `USE_SYSTEM_WINE=1 ./setup.sh` and `./run.sh shaders`
      victory-xmem = {
        image = "docker.io/library/archlinux:latest";
        home = boxHome "victory-xmem";
        additional_packages = lib.concatStringsSep " " [
          "base-devel"
          "git"
          "unzip"
          "clang"
          "lld"
          "llvm"
          "libclc"
          "cmake"
          "meson"
          "ninja"
          "pkgconf"
          "glslang"
          "spirv-llvm-translator"
          "cbindgen"
          # larp (gaming/larp.nix) compiles its replacement shaders with it
          "directx-shader-compiler"
          "elfutils"
          "python"
          "python-mako"
          "python-packaging"
          "python-yaml"
          "directx-headers"
          "vulkan-headers"
          "vulkan-tools"
          "wayland-protocols"
          "libxdamage"
          "libxfixes"
          "libxrandr"
          "mingw-w64-gcc"
          "mingw-w64-binutils"
          "rustup"
          # The game runs on it, and the build takes widl from it
          "wine"
          # Without it Wine has no audio device and the story load hangs
          # silently, with no error in the log
          "libpulse"
          # distrobox enters the box with the host login shell
          "zsh"
        ];
      };
    };
  };
}
