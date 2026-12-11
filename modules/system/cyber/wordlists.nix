{pkgs, ...}: let
  # dirb's own share/wordlists/dirb is a relative symlink that breaks once
  # wordlists drops share/dirb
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

  # Kali-style /usr/share/wordlists
  systemd.tmpfiles.rules = [
    "d /usr/share 0755 root root -"
    "L+ /usr/share/wordlists - - - - ${wordlists}/share/wordlists"
  ];
}
