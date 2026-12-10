{
  profileName,
  lib,
  ...
}: let
  rules = {
    "Space" = [
      "stremio.com"
      "nuvio.tv"
      "torbox.app"
      "elfhosted.com"
    ];
    "Cyber" = [
      "portswigger.net"
      "pwn.college"
      "hackthebox.com"
      "tryhackme.com"
      "ctftime.org"
      "crackmes.one"
      "gtfobins.github.io"
      "revshells.com"
      "cspbypass.com"
      "swisskyrepo.github.io"
    ];
  };
in {
  programs.zen-browser.profiles.${profileName} = {
    spaceRouting = {
      force = true;
      defaultExternalRoute = "most-recent-space";
    };

    spaces =
      lib.mapAttrs (_space: domains: {
        routes = lib.listToAttrs (
          map (domain: {
            name = "route-${domain}";
            value = {
              reference = domain;
              matchType = "contains";
            };
          })
          domains
        );
      })
      rules;
  };
}
