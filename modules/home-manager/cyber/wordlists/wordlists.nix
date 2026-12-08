{pkgs, ...}: let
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
  home.packages = [
    wordlists
  ];
}
