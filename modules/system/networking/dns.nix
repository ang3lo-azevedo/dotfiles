{
  lib,
  pkgs,
  ...
}: {
  services.dnscrypt-proxy = {
    enable = true;
    settings = {
      listen_addresses = [
        "127.0.0.1:53"
        "[::1]:53"
      ];

      dnscrypt_servers = true;
      doh_servers = false;

      # fail fast on dropped ECH packets
      timeout = 2000;

      server_names = [
        "quad9-dnscrypt-ip4-filter-pri"
        "quad9-dnscrypt-ip4-filter-alt"
      ];

      require_dnssec = true;
      require_nolog = true;

      # Quad9 filters malware, ads are blocked locally by OISD
      require_nofilter = false;

      # filled by oisd-blocklist-update.service
      blocked_names.blocked_names_file = "/var/lib/dnscrypt-proxy/blocked-names.txt";

      sources.public-resolvers = {
        urls = [
          "https://raw.githubusercontent.com/DNSCrypt/dnscrypt-resolvers/master/v3/public-resolvers.md"
          "https://download.dnscrypt.info/resolvers-list/v3/public-resolvers.md"
        ];
        cache_file = "/var/lib/dnscrypt-proxy/public-resolvers.md";
        minisign_key = "RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3"; # gitleaks:allow
        refresh_delay = 72;
      };
    };
  };

  services.resolved = {
    enable = true;
    settings.Resolve = {
      # dnscrypt-proxy already validates DNSSEC
      DNSSEC = "false";

      # dnscrypt-proxy already encrypts
      DNSOverTLS = "no";

      Domains = "~.";

      DNS = "127.0.0.1";

      # used if dnscrypt-proxy is down: unencrypted but still Quad9's no-log
      FallbackDNS = "9.9.9.9";
    };
  };

  # captive portal toggle: uses DHCP DNS until turned off or reboot
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "captive-dns";
      runtimeInputs = with pkgs; [
        systemd
        networkmanager
        iproute2
        gawk
        coreutils
      ];
      text = builtins.readFile ./scripts/captive-dns.sh;
    })
  ];

  # DHCP DNS pushed into resolved would bypass dnscrypt-proxy
  networking.networkmanager.dns = lib.mkForce "none";

  # dns=none still lets NM push per-link DNS to resolved over D-Bus, so revert it
  # on every connection
  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = lib.getExe (
        pkgs.writeShellApplication {
          name = "90-clear-per-link-dns";
          runtimeInputs = [pkgs.systemd];
          text = ''
            case "$2" in
              up|dhcp4-change|dhcp6-change)
                resolvectl revert "$1"
                ;;
            esac
          '';
        }
      );
    }
  ];

  # the resolver list download checks TLS certs, which fails before the clock syncs
  systemd = {
    services = {
      dnscrypt-proxy = {
        after = ["time-sync.target"];
        wants = ["time-sync.target"];
        # dnscrypt-proxy crashes on first boot without the blocklist file
        serviceConfig.ExecStartPre = pkgs.writeShellScript "ensure-blocklist" ''
          [ -f /var/lib/dnscrypt-proxy/blocked-names.txt ] || touch /var/lib/dnscrypt-proxy/blocked-names.txt
        '';
      };

      oisd-blocklist-update = {
        description = "Update OISD blocklist for dnscrypt-proxy";
        after = [
          "dnscrypt-proxy.service"
          "network-online.target"
        ];
        wants = ["network-online.target"];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = pkgs.writeShellScript "update-oisd-blocklist" ''
            dir=/var/lib/private/dnscrypt-proxy
            tmp=$(mktemp "$dir/blocked-names.XXXXXX")
            if ${pkgs.curl}/bin/curl -fsSL https://big.oisd.nl/domainswild -o "$tmp"; then
              mv "$tmp" "$dir/blocked-names.txt"
              chmod 644 "$dir/blocked-names.txt"
              systemctl restart dnscrypt-proxy
            else
              rm -f "$tmp"
            fi
          '';
        };
      };
    };
    timers.oisd-blocklist-update = {
      wantedBy = ["timers.target"];
      timerConfig = {
        OnBootSec = "5min";
        OnCalendar = "weekly";
        Persistent = true;
      };
    };
  };
}
