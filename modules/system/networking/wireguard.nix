{pkgs, ...}: {
  # Wireguard CLI tools (wg, wg-quick)
  environment.systemPackages = [pkgs.wireguard-tools];

  # Declarative tunnels (use privateKeyFile with agenix):
  # networking.wireguard.interfaces.wg0 = { ...
}
