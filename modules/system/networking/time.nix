_: {
  # by IP: with a wrong hardware clock dnscrypt-proxy rejects TLS certs, so DNS
  # is down until NTP has synced
  services.timesyncd = {
    enable = true;
    servers = [
      "194.242.2.4" # Mullvad
      "192.53.103.108" # PTB
    ];
    fallbackServers = [
      "0.nixos.pool.ntp.org"
      "1.nixos.pool.ntp.org"
      "2.nixos.pool.ntp.org"
      "3.nixos.pool.ntp.org"
    ];
  };
}
