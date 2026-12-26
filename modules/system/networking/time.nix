_: {
  # Load rtc_cmos in initrd so the clock is not stuck at a stale date until userspace
  boot.initrd.kernelModules = ["rtc_cmos"];

  # by IP: with a wrong hardware clock dnscrypt-proxy rejects TLS certs, so DNS
  # is down until NTP has synced
  services.timesyncd = {
    enable = true;
    servers = [
      "192.53.103.108" # PTB
      "194.242.2.4" # Mullvad
    ];
    fallbackServers = [
      "0.nixos.pool.ntp.org"
      "1.nixos.pool.ntp.org"
      "2.nixos.pool.ntp.org"
      "3.nixos.pool.ntp.org"
    ];
  };
}
