{
  services.nordvpn.enable = true;

  users.users.ang3lo.extraGroups = ["nordvpn"];

  # state is still root-owned from an old custom service, nixpkgs runs nordvpnd as nordvpn
  systemd.tmpfiles.rules = [
    "Z /var/lib/nordvpn 0750 nordvpn nordvpn - -"
  ];

  networking.firewall = {
    checkReversePath = false;
    allowedTCPPorts = [443];
    allowedUDPPorts = [1194];
  };
}
