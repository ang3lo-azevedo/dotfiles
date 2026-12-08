_: {
  # Syncthing runs as a home-manager user service; open its ports here.
  # 22000/tcp+udp: sync protocol (TCP + QUIC), 21027/udp: local discovery
  networking.firewall = {
    allowedTCPPorts = [22000];
    allowedUDPPorts = [22000 21027];
  };
}
