{
  inputs,
  lib,
  pkgs,
  ...
}: {
  services.fprintd.enable = true;

  environment.systemPackages = [pkgs.tpm-keyring-unlock];

  users.users.ang3lo.extraGroups = ["tss"];

  security = {
    tpm2 = {
      enable = true;
      tctiEnvironment.enable = true;
    };

    pam.services = {
      sudo.fprintAuth = true;
      # the swaylock wrapper in home-manager reads the finger itself
      swaylock.fprintAuth = false;
      greetd.fprintAuth = true;
      polkit.fprintAuth = true;

      # fprintd gives no password, so the keyring one is unsealed from the TPM
      # for pam_gnome_keyring. Optional, it never decides auth
      login = {
        fprintAuth = true;
        enableGnomeKeyring = true;
        rules.auth = {
          fprintd.control = lib.mkForce "[success=1 default=ignore]";
          tpm_keyring_authtok = {
            control = "optional";
            modulePath = "${pkgs.tpm-keyring-unlock}/lib/security/pam_tpm_keyring_authtok.so";
            # pam_gnome_keyring is at 12200
            order = 12199;
          };
        };
      };
    };
  };

  # HACK: drop once joshuagrisham/libfprint egismoc-sdcp is merged and in nixpkgs
  nixpkgs.overlays = [
    (_: prev: {
      libfprint = prev.libfprint.overrideAttrs (old: {
        src = inputs.libfprint-src;

        # nixpkgs patches don't apply to the fork; fail task_ssm on wait-finger
        # timeout so the next egismoc_open does not abort with task_ssm != NULL
        patches = [./patches/egismoc-wait-finger-task-ssm.patch];

        # add 1c7a:05a5
        postPatch = ''
          sed -i "/subdir('tests')/d" meson.build
          sed -i "/subdir('examples')/d" meson.build

          if [ -f libfprint/drivers/egismoc.c ]; then
            sed -i '/.pid = 0x0582/a \ \ { .vid = 0x1c7a, .pid = 0x05a5, .driver_data = 0 },' libfprint/drivers/egismoc.c
          fi
        '';

        doCheck = false;
        doInstallCheck = false;

        # the fork dropped the meson tests option
        mesonFlags = lib.remove "-Dtests=false" old.mesonFlags;
      });
    })
  ];
}
