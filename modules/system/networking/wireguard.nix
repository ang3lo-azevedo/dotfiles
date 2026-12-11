{pkgs, ...}: {
  environment.systemPackages = [pkgs.wireguard-tools];

  # Declarative tunnels (use privateKeyFile with agenix):
  # networking.wireguard.interfaces.wg0 = { ...
}
