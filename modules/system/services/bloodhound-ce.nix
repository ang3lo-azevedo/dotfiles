{
  pkgs,
  lib,
  ...
}: let
  dataDir = "/var/lib/bloodhound-ce";
  configFile = "${dataDir}/bloodhound.config.json";

  adminPassword = "BloodHoundLocal1!";

  configTemplate = pkgs.writeText "bloodhound.config.json" (
    builtins.toJSON {
      bind_addr = "127.0.0.1:8080";
      root_url = "http://localhost:8080/";
      work_dir = "${dataDir}/work";
      graph_driver = "neo4j";
      database = {
        addr = "127.0.0.1:5432";
        username = "bloodhound";
        secret = "bloodhound";
        database = "bloodhound";
      };
      neo4j = {
        addr = "127.0.0.1:7687";
        username = "neo4j";
        secret = "neo4j";
        database = "neo4j";
      };
      crypto.jwt.signing_key = "@JWT@";
      default_admin = {
        principal_name = "admin";
        password = adminPassword;
        email_address = "admin@bloodhound.local";
        first_name = "Admin";
        last_name = "User";
        expire_now = false;
      };
    }
  );

  bloodhound-launch = pkgs.writeShellScriptBin "bloodhound" ''
    set -eu

    cleanup() {
      echo ""
      echo "Stopping BloodHound CE (API + neo4j + postgresql)..."
      sudo systemctl stop bloodhound-ce.service neo4j.service postgresql.service
      exit 0
    }
    trap cleanup INT TERM

    echo "Starting BloodHound CE (postgresql + neo4j + API)..."
    sudo systemctl start bloodhound-ce.service

    echo "Waiting for the API on http://localhost:8080 ..."
    for _ in $(seq 1 90); do
      if ${pkgs.curl}/bin/curl -sf -o /dev/null http://localhost:8080/ui/login; then
        break
      fi
      sleep 1
    done

    echo ""
    echo "BloodHound CE: http://localhost:8080/"
    echo "Login:         admin / ${adminPassword}"
    echo ""

    (${pkgs.xdg-utils}/bin/xdg-open http://localhost:8080/ &>/dev/null) &

    echo "Following the API log. Ctrl+C stops BloodHound CE and both databases."
    journalctl -u bloodhound-ce -f
  '';
in {
  services.postgresql = {
    enable = true;
    enableTCPIP = true;
    settings.listen_addresses = lib.mkDefault "localhost";
    ensureDatabases = ["bloodhound"];
    ensureUsers = [
      {
        name = "bloodhound";
        ensureDBOwnership = true;
      }
    ];
    authentication = ''
      host all all 127.0.0.1/32 trust
      host all all ::1/128      trust
    '';
  };

  services.neo4j = {
    enable = true;
    defaultListenAddress = "127.0.0.1";
    bolt.listenAddress = "127.0.0.1:7687";
    extraServerConfig = ''
      dbms.security.auth_enabled=false
    '';
  };

  # started on demand by the launcher; postgresql.target is wanted by
  # multi-user.target and would otherwise start the database at boot
  systemd.targets.postgresql.wantedBy = lib.mkForce [];

  systemd.services = {
    postgresql.wantedBy = lib.mkForce [];
    neo4j.wantedBy = lib.mkForce [];

    bloodhound-ce = {
      description = "BloodHound CE API server";
      after = [
        "postgresql.service"
        "neo4j.service"
      ];
      requires = [
        "postgresql.service"
        "neo4j.service"
      ];

      preStart = ''
        mkdir -p ${dataDir}/work
        jwt=$(head -c 32 /dev/urandom | base64 -w0)
        sed "s|@JWT@|$jwt|" ${configTemplate} > ${configFile}
        chmod 600 ${configFile}
      '';

      serviceConfig = {
        ExecStart = "${pkgs.bloodhound-ce}/bin/bloodhound-ce -configfile ${configFile}";
        DynamicUser = true;
        StateDirectory = "bloodhound-ce";
        Restart = "on-failure";
        RestartSec = 3;
      };
    };
  };

  environment.systemPackages = [bloodhound-launch];
}
