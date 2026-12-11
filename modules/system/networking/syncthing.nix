_: {
  # the service itself runs from home-manager
  # 22000/tcp+udp: sync protocol (TCP + QUIC), 21027/udp: local discovery
  networking.firewall = {
    allowedTCPPorts = [22000];
    allowedUDPPorts = [22000 21027];
  };
}
