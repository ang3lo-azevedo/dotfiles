{pkgs, ...}: {
  home.packages = [
    # nixpkgs dropped the unversioned `gcr` attribute
    pkgs.gcr_4
    pkgs.dconf
    pkgs.seahorse
  ];

  # PAM only auto-unlocks the 'login' keyring
  home.file.".local/share/keyrings/default" = {
    text = "login\n";
    force = true;
  };
}
