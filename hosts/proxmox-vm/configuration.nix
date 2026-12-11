{...}: {
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "proxmox-vm";
  networking.networkmanager.enable = true;

  services.qemuGuest.enable = true;

  system.stateVersion = "24.05";
}
