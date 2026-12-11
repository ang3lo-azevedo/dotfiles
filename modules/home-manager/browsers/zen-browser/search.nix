{
  pkgs,
  config,
  ...
}: {
  force = true;
  default = config.my.browsers.search.name;
  engines = {
    "${config.my.browsers.search.name}" = {
      urls = [{template = config.my.browsers.search.url;}];
      icon = config.my.browsers.search.icon;
      updateInterval = 24 * 60 * 60 * 1000;
      definedAliases = ["@sx"];
    };

    mynixos = {
      name = "My NixOS";
      urls = [
        {
          template = "https://mynixos.com/search?q={searchTerms}";
          params = [
            {
              name = "query";
              value = "searchTerms";
            }
          ];
        }
      ];

      icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
      definedAliases = ["@nx"]; # must start with "@"
    };
  };
}
