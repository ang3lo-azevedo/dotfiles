{config, ...}: {
  programs.ssh.extraConfig = ''
    Host eu.nixbuild.net
      PubkeyAcceptedKeyTypes ssh-ed25519
      ServerAliveInterval 15
      ServerAliveCountMax 3
      ConnectTimeout 10
      TCPKeepAlive yes
      IdentityFile ${config.age.secrets.nixbuild_key.path}
  '';

  programs.ssh.knownHosts = {
    nixbuild = {
      hostNames = ["eu.nixbuild.net"];
      publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPIQCZc54poJ8vqawd8TraNryQeJnvH1eLpIDgbiqymM";
    };
  };

  nix = {
    # needs ignore-cache-failures=true on the account, or a failed cachix upload
    # fails the build
    distributedBuilds = true;

    # the remote pulls inputs from caches instead of over the slow uplink
    settings.builders-use-substitutes = true;

    buildMachines = [
      {
        hostName = "eu.nixbuild.net";
        system = "x86_64-linux";
        # Each build gets its own remote VM, so this only caps how many run at once.
        # With every slot busy Nix builds locally instead, and a crate-per-derivation
        # Rust package can fill 16 and push a big build onto the 4-core laptop.
        maxJobs = 64;
        speedFactor = 1;
        supportedFeatures = [
          "benchmark"
          "big-parallel"
        ];
      }
    ];
  };
}
