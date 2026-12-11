{
  config,
  pkgs,
  ...
}: {
  # desktop-only, pc-angelo
  imports = [
    ./dev
    ./display-manager
    ./gaming
    ./cyber
    ./services
    ./utilities
    ./secure-boot.nix
    ./scx.nix
    ./zram.nix
    #./impermanence.nix
    ./virtualization
    ./window-manager
  ];

  # Configure keymap in X11
  services = {
    xserver.xkb = {
      layout = "pt";
      variant = "";
    };

    pcscd.enable = true;
  };

  # big enough to read the LUKS prompt on HiDPI
  console = {
    keyMap = "pt-latin1";
    earlySetup = true;
    font = "ter-v32n";
    packages = with pkgs; [terminus_font];
  };

  environment.systemPackages = with pkgs; [
    so-crates
  ];

  # Define a user account. Don't forget to set a password with 'passwd'.
  users = {
    mutableUsers = false;
    users = {
      ang3lo = {
        isNormalUser = true;
        description = "ang3lo";
        extraGroups = [
          "wheel"
          "networkmanager"
          "dialout"
          "i2c"
          "video"
          "render"
          "input"
        ];
        subUidRanges = [
          {
            startUid = 100000;
            count = 65536;
          }
        ];
        subGidRanges = [
          {
            startGid = 100000;
            count = 65536;
          }
        ];
        hashedPasswordFile = config.age.secrets.user_password.path;
      };
      root = {
        hashedPasswordFile = config.age.secrets.root_password.path;
      };
    };
  };

  hardware.enableAllFirmware = true;

  # for prebuilt binaries like the IntelliJ Copilot agent
  programs.nix-ld.enable = true;
}
