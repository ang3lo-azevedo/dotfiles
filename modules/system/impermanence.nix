{
  pkgs,
  inputs,
  lib,
  ...
}: {
  imports = [inputs.impermanence.nixosModules.impermanence];

  # drop this and the rollback service with a tmpfs root (see disko.nix)
  boot.initrd.systemd.storePaths = [pkgs.btrfs-progs pkgs.coreutils pkgs.util-linux];
  boot.initrd.systemd.services.rollback = {
    description = "Rollback BTRFS root subvolume to a clean state";
    wantedBy = ["initrd.target"];
    after = ["dev-pool-root.device"];
    before = ["sysroot.mount"];
    unitConfig.DefaultDependencies = "no";
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.coreutils}/bin/mkdir /btrfs_tmp
      ${pkgs.util-linux}/bin/mount -t btrfs /dev/pool/root /btrfs_tmp
      if [ -e /btrfs_tmp/root ]; then
        ${pkgs.btrfs-progs}/bin/btrfs subvolume list -o /btrfs_tmp/root \
          | ${pkgs.coreutils}/bin/sort -rk9 \
          | while IFS= read -r line; do
              subvol_path="''${line#*path }"
              ${pkgs.btrfs-progs}/bin/btrfs subvolume delete "/btrfs_tmp/$subvol_path"
            done
        ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /btrfs_tmp/root
      fi
      ${pkgs.btrfs-progs}/bin/btrfs subvolume create /btrfs_tmp/root
      ${pkgs.util-linux}/bin/umount /btrfs_tmp
    '';
  };

  # Fix permissions of /var/lib/private after impermanence bind-mounts
  systemd.services."systemd-tmpfiles-resetup" = {
    serviceConfig.RemainAfterExit = lib.mkForce false;
  };

  fileSystems."/persist".neededForBoot = true;

  environment.persistence."/persist" = {
    enable = true;
    hideMounts = true;
    directories = [
      "/var/log"
      "/var/lib/bluetooth"
      # nixos tracks uid/gid allocations here: losing it causes mismatches after reboot
      "/var/lib/nixos"
      "/var/lib/systemd"
      "/etc/NetworkManager/system-connections"
      "/var/lib/NetworkManager"
      "/var/lib/iwd"
      # fingerprint enrollment data for fprintd
      "/var/lib/fprint"
      # gaze face enrollments and models
      "/var/lib/gaze"
      "/var/cache/gaze"
      "/etc/gaze"
      # sbctl stores the secure boot signing keys here
      "/var/lib/sbctl"
      "/etc/ssh"
      # boltd stores Thunderbolt device authorization state
      "/var/lib/boltd"
      "/var/lib/nordvpn"
      # mullvad stores device.json, account history and settings in /etc, not /var/lib
      "/etc/mullvad-vpn"
      "/var/cache/mullvad-vpn"
      "/var/lib/containers"
      "/var/lib/libvirt"
      # systemd-pcrlock stores PCR policy files used to unseal the TPM at boot
      "/var/lib/pcrlock.d"
      # DynamicUser puts dnscrypt-proxy, open-webui and bloodhound-ce state here
      "/var/lib/private/dnscrypt-proxy"
      "/var/lib/private/open-webui"
      "/var/lib/private/bloodhound-ce"
      "/var/lib/postgresql"
      "/var/lib/neo4j"
      # usbmuxd pairing records for trusted iOS/iPadOS devices
      "/var/lib/lockdown"
      "/var/lib/fwupd"
      "/var/lib/searx-secret"
      # undocked fallback GGUF for llama-swap
      "/var/lib/llm-models/fallback"
    ];
    files = [
      "/etc/machine-id"
    ];
  };
}
