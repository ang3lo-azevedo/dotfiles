{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ./zsh.nix
    ./distrobox.nix
    ./gparted.nix
    ./wine.nix
  ];

  environment.systemPackages = with pkgs; [
    git
    gh
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    age
    ragenix
    age-plugin-yubikey
    yubikey-manager
    pcsclite
    pcsc-tools
    btop-rocm
    nvtop
    ntfs3g
  ];

  # cap_perfmon lets btop read the Intel GPU PMU with perf_event_paranoid=2
  # rocm-smi is linked via rpath, so it still loads under the capability wrapper
  security.wrappers.btop = {
    owner = "root";
    group = "root";
    capabilities = "cap_perfmon+ep";
    source = lib.getExe pkgs.btop-rocm;
  };

  services = {
    gvfs.enable = true;
    udisks2.enable = true;

    # without these Nautilus waits ~25s on Tracker3 D-Bus activation at every launch
    gnome = {
      tinysparql.enable = true;
      localsearch.enable = true;
    };
  };
}
