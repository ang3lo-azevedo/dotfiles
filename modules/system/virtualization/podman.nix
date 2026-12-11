{pkgs, ...}: {
  virtualisation = {
    #docker.enable = true;
    podman = {
      enable = true;
      dockerCompat = true;
    };
  };

  environment.systemPackages = with pkgs; [
    podman-compose
  ];

  environment.variables.PODMAN_COMPOSE_PROVIDER = "${pkgs.podman-compose}/bin/podman-compose";
}
