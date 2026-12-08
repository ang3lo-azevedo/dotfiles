{pkgs, ...}: let
  # dirb installs share/wordlists/dirb as a relative symlink to ../dirb/wordlists,
  # which breaks when wordlists strips share/dirb; link directly to the store path.
  dirbWordlists = pkgs.runCommand "dirb-wordlists" {} ''
    mkdir -p "$out/share/wordlists"
    ln -s "${pkgs.dirb}/share/dirb/wordlists" "$out/share/wordlists/dirb"
  '';

  wordlists = pkgs.wordlists.override {
    lists = with pkgs; [
      nmap
      rockyou
      seclists
      wfuzz
      dirbWordlists
    ];
  };
in {
  environment.systemPackages = [wordlists];
  environment.pathsToLink = ["/share/wordlists"];

  # Expose standard Kali/FHS wordlist path (/usr/share/wordlists/dirb/common.txt, etc.)
  systemd.tmpfiles.rules = [
    "d /usr/share 0755 root root -"
    "L+ /usr/share/wordlists - - - - ${wordlists}/share/wordlists"
  ];
}
