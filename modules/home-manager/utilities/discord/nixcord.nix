{
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [
    inputs.nixcord.homeModules.nixcord
  ];

  # Off: theming reads the pre-rename discord.equicord.enable nixcord dropped a
  # default for, and only themes the Electron and Equibop clients, not Phoenix.
  stylix.targets.nixcord.enable = false;

  # Make config files writable for apps that panic on read-only configs
  home.activation.fixConfigFiles = lib.hm.dag.entryAfter ["linkGeneration"] ''
    for config_file in \
      "$HOME/.config/dorion/config.json" \
      "$HOME/.config/equibop/settings.json" \
      "$HOME/.config/equibop/settings/settings.json" \
      "$HOME/.config/equibop/settings/quickCss.css"; do
      if [ -L "$config_file" ]; then
        real_file=$(readlink -f "$config_file")
        rm "$config_file"
        cp "$real_file" "$config_file"
        chmod 644 "$config_file"
      fi
    done
  '';

  # drop last switch's copies first, or -b backs them up on every switch.
  # They are regenerated from Nix anyway
  home.activation.dropConfigCopies = lib.hm.dag.entryBefore ["checkLinkTargets"] ''
    for config_file in \
      "$HOME/.config/equibop/settings.json" \
      "$HOME/.config/equibop/settings/settings.json" \
      "$HOME/.config/equibop/settings/quickCss.css"; do
      if [ -f "$config_file" ] && [ ! -L "$config_file" ]; then
        rm "$config_file"
      fi
    done
  '';

  programs.nixcord = {
    enable = true;
    userPlugins = {
      fakeVoiceOptions = ./plugins/fakeVoiceOptions;
      declarativeBookmarks = ./plugins/declarativeBookmarks;
    };
    extraConfig = {
      plugins = {
        fakeVoiceOptions.enable = true;
        declarativeBookmarks = {
          enable = true;
          bookmarks = builtins.toJSON {
            "286528030854217739" = let
              bookmark = guildId: channelId: name: {inherit guildId channelId name;};
            in [
              (bookmark "@me" "__quests__" "Quests")
              (bookmark "1529888082998988921" "1529888083439255766" "#general")
              (bookmark "829696536136777759" "1529927918040387654" "#important-info")
              {
                name = "CTFs";
                iconColor = "#ffc800";
                bookmarks = [
                  (bookmark "687810004002275510" "766773662833442897" "#general")
                  (bookmark "829696536136777759" "829696536656216086" "#general")
                ];
              }
              (bookmark "1482290323580387510" "1482290324347949068" "#geral")
              (bookmark "687810004002275510" "1155999542970421290" "#random")
              (bookmark "1526591904731369543" "1526591904731369546" "#general")
            ];
          };
        };
      };
    };
    # Sunbird's runtime bypasses Phoenix's account access gate, which this
    # account is not on. installPackage is off so discord-phoenix.nix wraps it.
    discord.phoenix = {
      enable = true;
      clientMod = "sunbird";
      installPackage = false;
    };
    equibop = {
      enable = true;
      package = let
        wrapEquibop = eq:
          (pkgs.symlinkJoin {
            name = "equibop-${eq.version}";
            paths = [eq];
            nativeBuildInputs = [pkgs.makeBinaryWrapper];
            postBuild = ''
              wrapProgram $out/bin/equibop \
                --add-flags "--enable-features=WaylandWindowDecorations,WebRtcPipeWireCamera,WebRTCPipeWireCapturer"
            '';
            passthru =
              (eq.passthru or {})
              // {
                override = args: wrapEquibop (eq.override args);
              };
          })
          // {
            override = args: wrapEquibop (eq.override args);
          };
      in
        wrapEquibop pkgs.equibop;
      settings = {
        discordBranch = "stable";
        tray = true;
        minimizeToTray = true;
        arRPC = false;
        trayColor = "";
        trayMainOverride = false;
        splashColor = "rgb(219, 220, 223)";
        # Software encoding avoids green bar artifact on 1080p streams
        hardwareVideoAcceleration = false;
        customTitleBar = false;
        staticTitle = false;
        enableMenu = false;
        enableSplashScreen = false;
        splashProgress = true;
        disableMinSize = true;
        badgeOnlyForMentions = true;
      };
    };
    dorion = {
      #enable = true;
      package = pkgs.vorion;
      clientMods = [
        "Shelter"
        "Equicord"
      ];
    };
    quickCss = builtins.readFile ./quick.css;
    config = {
      autoUpdate = true;
      useQuickCss = true;
      plugins = {
        fakeNitro.enable = true;
        noNitroUpsell.enable = true;
        # questify = {
        #   enable = true;
        #   allowChangingDangerousSettings = true;
        #   autoCompleteQuestsSimultaneously = true;
        #   autoCompleteQuestTypes = {
        #     PLAY_ON_DESKTOP = true;
        #     PLAY_ON_XBOX = true;
        #     PLAY_ON_PLAYSTATION = true;
        #     PLAY_ACTIVITY = true;
        #     WATCH_VIDEO = true;
        #     WATCH_VIDEO_ON_MOBILE = true;
        #     ACHIEVEMENT_IN_ACTIVITY = true;
        #   };
        #   completeVideoQuestsQuicker = true;
        #   makeMobileVideoQuestsDesktopCompatible = true;
        #   resumeInterruptedQuests = true;
        # };
        #spotifyActivityToggle.enable = true;
        spotifyCrack = {
          enable = true;
          noSpotifyAutoPause = false;
        };
        musicControls = {
          enable = true;
          hoverControls = true;
          showSpotifyControls = true;
          showSpotifyLyrics = true;
          useSpotifyUris = true;
        };
        messageLoggerEnhanced.enable = true;
        channelTabs = {
          enable = true;
          bookmarksIndependentFromTabs = false;
          createNewTabIfNotExists = true;
          switchToExistingTab = true;
          openNewTabsInCompactMode = true;
          renderAllTabs = true;
          showTabNumbers = true;
        };
        # Rewrite links to embed fixers (fxtwitter, fixupx, etc.)
        textReplace = {
          enable = true;
          regexRules = let
            rule = name: find: replace: {
              inherit name find replace;
              onlyIfIncludes = "";
              scope = "myMessages";
            };
          in [
            (
              rule "Twitter/X through fxtwitter" ''/https?:\/\/(?:www\.|mobile\.)?(?:twitter|x)\.com(?=\/)/gi''
              "https://fxtwitter.com"
            )
            (
              rule "Instagram through InstaFix"
              ''/https?:\/\/(?:www\.)?instagram\.com(?=\/(?:p|reels?|tv)\/)/gi''
              "https://uuinstagram.com"
            )
            (
              rule "TikTok through fxTikTok" ''/https?:\/\/(?:www\.|m\.)?tiktok\.com(?=\/@[^\s\/]+\/video\/)/gi''
              "https://tnktok.com"
            )
            (
              rule "Reddit through vxreddit"
              ''/https?:\/\/(?:www\.|old\.|new\.)?reddit\.com(?=\/r\/[^\s\/]+\/comments\/)/gi''
              "https://vxreddit.com"
            )
            (
              rule "Bluesky through FxBluesky" ''/https?:\/\/bsky\.app(?=\/profile\/[^\s\/]+\/post\/)/gi''
              "https://fxbsky.app"
            )
          ];
        };
        middleClickTweaks.enable = true;
        showHiddenChannels.enable = true;
        previewMessage.enable = true;
        alwaysTrust.enable = true;
        alwaysAnimate.enable = true;
        addAttachments.enable = true;
        reactionTimestamps.enable = true;
        voiceMessagesInBackground.enable = true;
      };
    };
  };

  xdg.mimeApps.defaultApplications = {
    # Phoenix ships its desktop entry under the app-id, not the launcher name
    "x-scheme-handler/discord" = ["com.discord.libdiscord.desktop"];
  };
}
