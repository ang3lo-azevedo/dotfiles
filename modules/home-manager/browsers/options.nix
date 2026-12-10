{lib, ...}: let
  inherit (lib) mkOption types;
  defaults = import ../../shared/browser-defaults.nix;
in {
  options.my.browsers = {
    extensions = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            firefoxPackage = mkOption {
              type = types.nullOr types.package;
              default = null;
              description = "The Nix package for the Firefox add-on (.xpi).";
            };
            chromeId = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The ID of the extension in the Chrome Web Store.";
            };
            chromiumUrl = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "Direct URL to a .crx or .zip file for custom extensions.";
            };
            chromiumHash = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "The sha256 hash of the custom extension download.";
            };
            chromiumSubfolder = mkOption {
              type = types.nullOr types.str;
              default = null;
              description = "Subfolder inside the zip where the manifest is located (e.g. uBlock0.chromium).";
            };
          };
        }
      );
      default = {};
      description = "Shared browser extensions.";
    };
    insecureOriginsAsSecure = mkOption {
      type = types.listOf types.str;
      default = defaults.insecureOriginsAsSecure;
      example = ["http://192.168.1.10:8080"];
      description = "HTTP origins granted secure-context APIs (camera, clipboard, service workers, ...).";
    };
    search = {
      name = mkOption {
        type = types.str;
        default = defaults.search.name;
        description = "Name of the default search engine.";
      };
      url = mkOption {
        type = types.str;
        default = defaults.search.url;
        description = "URL of the search engine with {searchTerms} placeholder.";
      };
      icon = mkOption {
        type = types.str;
        default = defaults.search.icon;
        description = "Icon URL for the search engine.";
      };
    };
  };
}
