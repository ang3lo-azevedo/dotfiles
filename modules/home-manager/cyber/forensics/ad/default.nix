{
  imports = [
    # BloodHound's legacy GUI throws in nixpkgs, and CE needs Postgres + Neo4j, so it is
    # a NixOS service (modules/system/services/bloodhound-ce.nix) started with `bloodhound`.
    ./bloodhound-quickwin.nix
    ./certipy.nix
    ./coercer.nix
    ./enum4linux-ng.nix
    ./evil-winrm.nix
    ./kerbrute.nix
    ./ldapsearch.nix
    ./mitm6.nix
    ./netexec.nix
    ./rusthound-ce.nix
    ./smbmap.nix
  ];
}
