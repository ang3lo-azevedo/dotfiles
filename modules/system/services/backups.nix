{
  config,
  lib,
  pkgs,
  inputs,
  ...
}: let
  resticPassword = config.age.secrets.restic_password.path;
  rcloneConf = config.age.secrets.rclone-conf.path;

  commonConfig = {
    initialize = true;
    paths = ["/persist" "/home" "/var/lib/sbctl"];
    passwordFile = resticPassword;
    rcloneConfigFile = rcloneConf;
    exclude = [
      # Cache & temp
      "/home/*/.cache"
      "/home/*/.local/share/Trash"

      # Build / package manager caches
      "/home/*/.gradle"
      "/home/*/.npm"
      "/home/*/.m2"
      "/home/*/.cargo/registry"
      "/home/*/.cargo/git"

      # Containers
      "/home/*/.local/share/containers"

      # Re-downloadable Steam & Proton data (keeps compatdata saves)
      "/home/*/.local/share/Steam/steamapps/common"
      "/home/*/.local/share/Steam/steamapps/shadercache"
      "/home/*/.local/share/Steam/steamapps/downloading"
      "/home/*/.local/share/Steam/compatibilitytools.d"
      "/home/*/.local/share/Steam/appcache"

      # Unity Hub editor installs
      "/home/*/Unity/Hub/Editor"

      # VMs & downloads (uncomment if you don't want these backed up)
      #"/persist/var/lib/libvirt/images"
      #"/home/*/vms"
      #"/home/*/Downloads"

      # System logs & core dumps
      "/persist/var/lib/systemd/coredump"
      "/persist/var/lib/systemd/journal"
    ];
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
    timerConfig = {
      OnCalendar = "daily";
      RandomizedDelaySec = "1h";
      Persistent = true;
    };
  };

  repos = {
    nas = "rclone:nas:homes/ang3lo/backups/pc-angelo";
    gdrive-shared = "rclone:gdrive_shared_drive:/backups/pc-angelo";
  };

  networkACService = {
    wants = ["network-online.target"];
    after = ["network-online.target"];

    unitConfig.ConditionACPower = true;

    # one catch-up run per 12h when Persistent=true fires for a missed timer
    startLimitIntervalSec = 12 * 60 * 60;
    startLimitBurst = 1;
  };

  desktopNotify = urgency: title: body: ''
    ${pkgs.util-linux}/bin/runuser -u ang3lo -- \
      env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
      ${pkgs.libnotify}/bin/notify-send --urgency=${urgency} \
        ${lib.escapeShellArg title} ${lib.escapeShellArg body}
  '';
in {
  services.restic.backups = {
    nas = commonConfig // {repository = repos.nas;};
    gdrive-shared = commonConfig // {repository = repos.gdrive-shared;};
  };

  environment.systemPackages = [
    pkgs.restic
    pkgs.rclone
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.rem
  ];

  systemd.services = lib.mkMerge (
    [
      # mirror to the personal drive server-side
      {
        restic-backups-gdrive-shared.postStart = ''
          echo "Restic backup complete! Triggering Google Server-Side Sync to personal drive..."
          ${pkgs.rclone}/bin/rclone sync -v --drive-server-side-across-configs \
            --config ${rcloneConf} \
            gdrive_shared_drive:/backups/pc-angelo gdrive:/backups/pc-angelo
        '';
      }
    ]
    ++ lib.mapAttrsToList (name: repo: {
      "restic-backups-${name}" =
        networkACService
        // {
          # overdue means Persistent=true is catching up a missed run
          preStart = ''
            mkdir -p /persist/var/lib/restic
            state_file=/persist/var/lib/restic/last-run-${name}
            if [ -f "$state_file" ]; then
              last_run=$(cat "$state_file")
              now=$(date +%s)
              age=$((now - last_run))
              if [ "$age" -gt 82800 ]; then
                title="Missed Backup Starting"
                body="Backup [${name}] was overdue, running now."
              else
                title="Backup Started"
                body="Restic backup [${name}] started."
              fi
            else
              title="Backup Started"
              body="Restic backup [${name}] started."
            fi
            ${pkgs.util-linux}/bin/runuser -u ang3lo -- \
              env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
              ${pkgs.libnotify}/bin/notify-send --urgency=normal "$title" "$body"
          '';
          unitConfig =
            networkACService.unitConfig
            // {
              OnFailure = "restic-backup-failed-${name}.service";
              OnSuccess = "restic-backup-success-${name}.service";
            };
        };
      "restic-backup-success-${name}" = {
        description = "Notify restic backup success: ${name}";
        script = ''
          date +%s > /persist/var/lib/restic/last-run-${name}
          ${desktopNotify "normal" "Backup Complete" "Restic backup [${name}] finished successfully."}
        '';
        serviceConfig.Type = "oneshot";
      };
      "restic-backup-failed-${name}" = {
        description = "Notify restic backup failure: ${name}";
        script = desktopNotify "critical" "Backup Failed" "Restic backup [${name}] failed. Check: journalctl -u restic-backups-${name}";
        serviceConfig.Type = "oneshot";
      };

      "restic-check-${name}" =
        networkACService
        // {
          description = "Restic integrity check: ${name}";
          unitConfig =
            networkACService.unitConfig
            // {
              OnFailure = "restic-check-failed-${name}.service";
              OnSuccess = "restic-check-success-${name}.service";
            };
          environment.RCLONE_CONFIG = rcloneConf;
          script = ''
            # a random 2.5% each week covers the repo in ~40 weeks without a bandwidth spike
            ${pkgs.restic}/bin/restic --repo ${lib.escapeShellArg repo} \
              --password-file ${resticPassword} check --read-data-subset=2.5%
          '';
          serviceConfig.Type = "oneshot";
        };
      "restic-check-success-${name}" = {
        description = "Notify restic check success: ${name}";
        script = desktopNotify "normal" "Backup Check Passed" "Restic integrity check [${name}] passed.";
        serviceConfig.Type = "oneshot";
      };
      "restic-check-failed-${name}" = {
        description = "Notify restic check failure: ${name}";
        script = desktopNotify "critical" "Backup Check Failed" "Restic check [${name}] failed. Run: restic -r ${repo} check";
        serviceConfig.Type = "oneshot";
      };
    })
    repos
  );

  systemd.timers =
    lib.mapAttrs' (name: _:
      lib.nameValuePair "restic-check-${name}" {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnCalendar = "weekly";
          RandomizedDelaySec = "2h";
          Persistent = true;
        };
      })
    repos;
}
