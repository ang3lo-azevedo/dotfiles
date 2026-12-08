{
  services.nordvpn.enable = true;

  users.users.ang3lo.extraGroups = ["nordvpn"];

  # Previous custom service ran as root; nixpkgs runs nordvpnd as user nordvpn
  systemd.tmpfiles.rules = [
    "Z /var/lib/nordvpn 0750 nordvpn nordvpn - -"
  ];

  networking.firewall = {
    checkReversePath = false;
    allowedTCPPorts = [443];
    allowedUDPPorts = [1194];
  };
}
