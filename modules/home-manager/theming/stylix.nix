{
  pkgs,
  inputs,
  ...
}: let
  appleColorEmojiPackage = inputs.berberman.packages.${pkgs.stdenv.hostPlatform.system}.apple-emoji;
in {
  fonts.fontconfig = {
    enable = true;

    # Apple Color Emoji must beat monochrome fallbacks (DejaVu Sans, Unifont) that
    # also carry emoji glyphs. Other emoji families, Noto included, alias to it.
    configFile.apple-emoji = {
      enable = true;
      priority = 51;
      text = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <alias binding="strong">
            <family>emoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Noto Color Emoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Twemoji Mozilla</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Twemoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Twitter Color Emoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Segoe UI Emoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>EmojiOne Mozilla</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>
          <alias binding="strong">
            <family>Noto Emoji</family>
            <prefer><family>Apple Color Emoji</family></prefer>
          </alias>

          <alias binding="strong">
            <family>sans-serif</family>
            <prefer>
              <family>Inter</family>
              <family>Lilex Nerd Font</family>
              <family>Apple Color Emoji</family>
            </prefer>
            <default>
              <family>DejaVu Sans</family>
            </default>
          </alias>
          <alias binding="strong">
            <family>serif</family>
            <prefer>
              <family>Noto Serif</family>
              <family>Apple Color Emoji</family>
            </prefer>
          </alias>
          <alias binding="strong">
            <family>monospace</family>
            <prefer>
              <family>Lilex Nerd Font Mono</family>
              <family>Apple Color Emoji</family>
            </prefer>
            <default>
              <family>JetBrainsMono Nerd Font Mono</family>
            </default>
          </alias>

          <selectfont>
            <rejectfont>
              <pattern><patelt name="family"><string>Noto Color Emoji</string></patelt></pattern>
              <pattern><patelt name="family"><string>Unifont</string></patelt></pattern>
              <pattern><patelt name="family"><string>Unifont Upper</string></patelt></pattern>
              <pattern><patelt name="family"><string>Unifont CSUR</string></patelt></pattern>
            </rejectfont>
          </selectfont>
        </fontconfig>
      '';
    };
  };

  home.packages = [
    pkgs.dejavu_fonts
    pkgs.nerd-fonts.jetbrains-mono
    # Zed's default UI and editor fonts, shipped upstream as "Zed Plex". nixpkgs
    # does not bundle them, so Zed needs them from the system to look stock.
    pkgs.ibm-plex
  ];

  stylix = {
    enable = true;

    polarity = "dark";

    targets = {
      zen-browser = {
        colors.enable = true;
        # web pages keep the browser's own fallback fonts, Zen's UI still follows GTK
        fonts.enable = false;
      };
      vscode.colors.enable = false;
      # rofi is unused, and its stylix target sets the renamed programs.rofi.font,
      # which warns on every evaluation
      rofi.enable = false;
      # same for river (niri is the compositor here): its target still sets the
      # renamed wayland.windowManager.river.settings
      river.enable = false;

      gtk.extraCss = ''
        * {
          transition-duration: 0.1s;
          animation-duration: 0.1s;
        }

        /* adw-gtk3's light variant hardcodes near-black text on GTK3 message dialog buttons */
        messagedialog.csd.background button:not(.suggested-action):not(.destructive-action) {
          color: @dialog_fg_color;
        }

        messagedialog.csd.background button:not(.suggested-action):not(.destructive-action):backdrop,
        messagedialog.csd.background button:not(.suggested-action):not(.destructive-action):disabled {
          color: alpha(@dialog_fg_color, 0.5);
        }

        .hotkey-overlay {
          font-family: "Inter", "Lilex Nerd Font", "Apple Color Emoji", sans-serif;
          font-size: 14px;
          background-color: #000000;
          color: #ffffff;
          border: 1px solid rgba(255, 255, 255, 0.1);
          border-radius: 8px;
          box-shadow: 0 4px 16px rgba(0, 0, 0, 0.4);
        }

        .hotkey-overlay row {
          border-radius: 6px;
          padding: 2px 8px;
        }

        .hotkey-overlay row:hover {
          background-color: #2a2a2a;
        }
      '';
    };

    fonts = {
      serif = {
        package = pkgs.noto-fonts;
        name = "Noto Serif";
      };

      # Inter has no Nerd Font icons, so sans-serif falls back to Lilex for them
      sansSerif = {
        package = pkgs.inter;
        name = "Inter";
      };

      monospace = {
        package = pkgs.nerd-fonts.lilex;
        name = "Lilex Nerd Font Mono";
      };

      emoji = {
        package = appleColorEmojiPackage;
        name = "Apple Color Emoji";
      };
    };

    base16Scheme = {
      # Zed rejects the generated theme without it: "unspecified" is not a valid appearance
      variant = "dark";
      base00 = "000000";
      base01 = "0d0d0d";
      base02 = "1c1c1c";
      base03 = "686868";
      base04 = "999999";
      base05 = "d4d4d4";
      base06 = "ededed";
      base07 = "ffffff";
      base08 = "e06c75";
      base09 = "d19a66";
      base0A = "e5c07b";
      base0B = "98c379";
      base0C = "56b6c2";
      base0D = "61afef";
      base0E = "c678dd";
      base0F = "d884b8";
    };
  };
}
