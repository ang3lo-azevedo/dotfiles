{pkgs, ...}: {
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
    btop
    ntfs3g
  ];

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
