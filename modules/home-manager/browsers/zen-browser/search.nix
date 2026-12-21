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

    # AI Studio ignores the query (prompt-prefill is only a standing feature request),
    # but Zen drops any engine whose template lacks {searchTerms}, so pass it as a
    # prompt param that AI Studio discards today and may honour later
    googleaistudio = {
      name = "Google AI Studio";
      urls = [{template = "https://aistudio.google.com/prompts/new_chat?prompt={searchTerms}";}];
      icon = "https://aistudio.google.com/favicon.ico";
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
