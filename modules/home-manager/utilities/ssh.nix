{lib, ...}: {
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      "*" = {
        IdentitiesOnly = "yes";
      };

      "gitlab.rnl.tecnico.ulisboa.pt" = {
        User = "git";
        IdentityFile = "~/.ssh/gitlab_ist";
      };

      "github-muskyboi" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/muskyboi";
      };

      "github-th3m1ghtyduck" = {
        HostName = "github.com";
        User = "git";
        IdentityFile = "~/.ssh/th3m1ghtyduck";
      };

      "kitkat.serverhive.in" = {
        Port = 5156;
        User = "nos4a2";
        IdentitiesOnly = "yes";
        IdentityFile = "~/.ssh/id_ed25519";
      };

      "sigma.ist.utl.pt sigma.tecnico.ulisboa.pt sigma02.ist.utl.pt" = {
        IdentitiesOnly = "yes";
        PubkeyAuthentication = "no";
        PreferredAuthentications = "password";
      };

      "eu.nixbuild.net" = {
        IdentityFile = "~/.ssh/my-nixbuild-key";
        PubkeyAcceptedKeyTypes = "ssh-ed25519";
        ServerAliveInterval = 60;
        StrictHostKeyChecking = "accept-new";
      };

      "gitlab-syssec.dpss.inesc-id.pt 146.193.41.153" = {
        User = "git";
        IdentityFile = "~/.ssh/gitlab_ist";
      };

      "github.com gist.github.com" = {
        User = "git";
        IdentityFile = "~/.ssh/key";
        IdentitiesOnly = "yes";
      };

      "homelab 10.42.0.10 192.168.7.*" = {
        IdentitiesOnly = "yes";
        IdentityFile = "~/.ssh/id_ed25519";
      };
    };
  };

  # Copy config to avoid OpenSSH permissions errors with store symlinks
  home.file.".ssh/config".target = lib.mkForce ".ssh/config_hm";
  home.activation.copySshConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cp -f ~/.ssh/config_hm ~/.ssh/config
    chmod 600 ~/.ssh/config
  '';
}
