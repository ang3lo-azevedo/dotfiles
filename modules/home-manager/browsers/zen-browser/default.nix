{
  inputs,
  pkgs,
  lib,
  config,
  ...
}: let
  profileName = "ang3lo";
in {
  imports = [
    inputs.zen-browser.homeModules.beta
    ./mods
    ./routing.nix
    ./searxng-cookies.nix
  ];

  # installs.ini overrides profiles.ini, and a stale entry opens the wrong
  # profile (no cookies or logins). Firefox regenerates it when missing.
  home.activation.zenBrowserInstalls = lib.hm.dag.entryAfter ["writeBoundary"] ''
    _installs="$HOME/.config/zen/installs.ini"
    if [ -f "$_installs" ] && ! grep -q "Default=${profileName}" "$_installs" 2>/dev/null; then
      rm -f "$_installs"
    fi
  '';

  # search.json.mozlz4 reads zen-beta/lib/*/application.ini, and building it remotely
  # would upload zen-beta-bin-unwrapped (~412 MiB) to nixbuild.net
  home.file."${config.xdg.configHome}/zen/${profileName}/search.json.mozlz4".source = lib.mkForce (
    config.programs.zen-browser.profiles.${profileName}.search.file.overrideAttrs (old: {
      preferLocalBuild = true;
      requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
    })
  );

  _module.args.profileName = profileName;

  stylix.targets.zen-browser.profileNames = [profileName];

  programs.zen-browser = {
    enable = true;
    # only copies a ~412 MiB tarball and patchelfs it: not worth uploading to nixbuild.net
    unwrappedPackage =
      (inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.beta-unwrapped.override {
        inherit (config.programs.zen-browser) policies enablePrivateDesktopEntry;
      }).overrideAttrs
      (old: {
        preferLocalBuild = true;
        requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
      });
    nativeMessagingHosts = [pkgs.bitwarden-desktop];
    profiles.${profileName} =
      {
        extensions.force = true;
        extensions.packages = builtins.filter (p: p != null) (
          builtins.map (v: v.firefoxPackage) (builtins.attrValues config.my.browsers.extensions)
        );
        # plain attrsets, not modules
        settings =
          import ./settings.nix
          // lib.optionalAttrs (config.my.browsers.insecureOriginsAsSecure != []) {
            # Firefox matches bare hostnames here, so drop the scheme and port
            "dom.securecontext.allowlist" =
              lib.concatMapStringsSep "," (
                o: builtins.elemAt (builtins.match "([a-z]+://)?([^:/]+).*" o) 1
              )
              config.my.browsers.insecureOriginsAsSecure;
          };
        search = import ./search.nix {inherit pkgs config;};

        userChrome = ''
          * {
            transition-duration: 0.1s !important;
            animation-duration: 0.1s !important;
          }

          /* Zen resets Stylix's accent icon fill on every toolbar button but this one */
          #tabs-newtab-button {
            --toolbarbutton-icon-fill: currentColor !important;
          }
        '';

        # keeps stylix on the browser UI but off web pages
        userContent = pkgs.lib.mkForce "";
      }
      // import ./spaces {inherit (pkgs) lib;};
  };

  xdg.mimeApps = let
    value = let
      zen-browser = inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.beta; # or twilight
    in
      if zen-browser.meta ? desktopFileName
      then [zen-browser.meta.desktopFileName]
      else ["zen-beta.desktop"];

    associations = builtins.listToAttrs (
      map
      (name: {
        inherit name value;
      })
      [
        "application/x-extension-shtml"
        "application/x-extension-xhtml"
        "application/x-extension-html"
        "application/x-extension-xht"
        "application/x-extension-htm"
        "x-scheme-handler/unknown"
        "x-scheme-handler/mailto"
        "x-scheme-handler/chrome"
        "x-scheme-handler/about"
        "x-scheme-handler/https"
        "x-scheme-handler/http"
        "application/xhtml+xml"
        "application/json"
        "application/pdf"
        "text/plain"
        "text/html"
      ]
    );
  in {
    associations.added = associations;
    defaultApplications = associations;
  };
}
