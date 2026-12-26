{...}: {
  imports = [
    ./reduce-disk-usage.nix
    ./auto-upgrade.nix
  ];

  # Set your time zone.
  time.timeZone = "Europe/Lisbon";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pt_PT.UTF-8";
    LC_IDENTIFICATION = "pt_PT.UTF-8";
    LC_MEASUREMENT = "pt_PT.UTF-8";
    LC_MONETARY = "pt_PT.UTF-8";
    LC_NAME = "pt_PT.UTF-8";
    LC_NUMERIC = "pt_PT.UTF-8";
    LC_PAPER = "pt_PT.UTF-8";
    LC_TELEPHONE = "pt_PT.UTF-8";
    LC_TIME = "pt_PT.UTF-8";
  };

  services.openssh.enable = true;

  # btrfs already trims continuously with discard=async, and the weekly pass took 17 min
  services.fstrim.enable = false;

  # Allow unfree packages
  # gtk2 is marked broken but lutris still needs it
  nixpkgs = {
    config = {
      allowUnfree = true;
      doCheckByDefault = false;
      problems.handlers = {
        "gtk+".broken = "warn";
        # FIXME: drop once sphinx or python312 users (binaryninja-personal, ist-fenix-auto-enroller) update
        sphinx.unsupportedPython = "warn";
      };
    };
  };

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "ang3lo"
    ];
    # "local" keeps wrappers, FHS rootfs and AppImage extraction off eu.nixbuild.net
    system-features = [
      "benchmark"
      "big-parallel"
      "kvm"
      "nixos-test"
      "local"
    ];
    # caps local builds only. "auto" jobs with unlimited cores oversubscribed the 8
    # cores next to a ~22GB desktop session and caused OOM kills and swap thrashing
    max-jobs = 2;
    cores = 4;
    http-connections = 128;
    # cache.nixos.org often hits HTTP/2 framing errors
    http2 = false;
    connect-timeout = 10;
    stalled-download-timeout = 30;
    download-attempts = 3;
    keep-outputs = true;
  };

  # This value defines the first NixOS version this machine was installed on.
  # Do NOT change it after the initial install.
  system.stateVersion = "26.05";
}
