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

    # fallback for when the server is down, port from modules/system/services/searxng.nix
    searxnglocal = {
      name = "SearXNG (local)";
      urls = [{template = "http://127.0.0.1:29483/search?q={searchTerms}";}];
      icon = "http://127.0.0.1:29483/favicon.ico";
      definedAliases = ["@sl"];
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

    # Zen drops any engine whose template lacks {searchTerms}
    gemini = {
      name = "Gemini";
      urls = [{template = "https://gemini.google.com/app?q={searchTerms}";}];
      icon = "https://gemini.google.com/favicon.ico";
      updateInterval = 24 * 60 * 60 * 1000;
      definedAliases = ["@g-ai"];
    };

    # open-webui 0.13 only prefills the composer from ?q= (it has no auto-send param),
    # so Enter is still needed once the page opens
    openwebui = {
      name = "Open WebUI";
      urls = [{template = "http://127.0.0.1:8080/?q={searchTerms}";}];
      icon = "http://127.0.0.1:8080/static/favicon.png";
      definedAliases = ["@ai"];
    };
  };
}
