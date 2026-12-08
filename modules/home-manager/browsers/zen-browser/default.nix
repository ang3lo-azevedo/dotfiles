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

  # installs.ini maps browser installation hashes to profiles and takes priority
  # over profiles.ini. Stale entries pointing to old profiles cause sessions to
  # open the wrong profile (no cookies/logins). Clear it whenever it doesn't
  # reference ang3lo so Firefox rebuilds it correctly from profiles.ini.
  home.activation.zenBrowserInstalls = lib.hm.dag.entryAfter ["writeBoundary"] ''
    _installs="$HOME/.config/zen/installs.ini"
    if [ -f "$_installs" ] && ! grep -q "Default=${profileName}" "$_installs" 2>/dev/null; then
      rm -f "$_installs"
    fi
  '';

  # search.json.mozlz4 inspects zen-beta/lib/*/application.ini; keep it local so
  # Nix doesn't upload zen-beta-bin-unwrapped (~412 MiB) to eu.nixbuild.net.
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
    # zen-beta-bin-unwrapped just copies a ~412 MiB unpacked tarball and runs
    # autoPatchelfHook; keep it local instead of uploading the source to nixbuild.net.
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
        # Imported as plain attrsets, not modules: settings.nix returns an attrset of
        # about:config prefs, search.nix returns the search engine configuration.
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

        # Force all Zen UI animations to be very fast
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

        # Force an empty userContent to completely override Stylix's web page theming.
        # This keeps Stylix for the Zen Browser UI, but prevents it from forcing black
        # backgrounds on websites.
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
