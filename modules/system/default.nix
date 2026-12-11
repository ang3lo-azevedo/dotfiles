{
  # shared by all hosts
  imports = [
    ./networking
    ./binary-cache.nix
    ./configuration.nix
    ./ssl-certs.nix
  ];
}
