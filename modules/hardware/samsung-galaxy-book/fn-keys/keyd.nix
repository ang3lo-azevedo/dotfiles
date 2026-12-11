{pkgs, ...}: let
  kbdillumtoggle-pkg = pkgs.writeShellApplication {
    name = "cycle-kbd-backlight";
    runtimeInputs = [pkgs.brightnessctl];
    text = builtins.readFile ./scripts/kbdillumtoggle.sh;
  };
in {
  environment.systemPackages = [
    kbdillumtoggle-pkg
    pkgs.keyd
  ];

  services.keyd = {
    enable = true;
    keyboards = {
      "samsung-galaxybook" = {
        ids = ["0001:0001" "0000:0000"];
        settings = {
          main = {
            # the F1 '?' key emits 'help'
            "help" = "f1";
            # F9 is the backlight key by default, swap it with Fn+F9
            "kbdillumtoggle" = "f9";
            "f9" = "command(cycle-kbd-backlight)";
            # Copilot sends a momentary meta+shift+f23 and can't be held, so it
            # works as a one-shot leader instead
            "f23" = "oneshot(copilot)";
          };
          # niri binds by keysym and these come out as XF86 names, not F13..:
          # f13 -> XF86Tools, f14 -> XF86Launch5, f15 -> XF86Launch6
          copilot = {
            "u" = "f13";
            "n" = "f14";
          };
        };
      };
    };
  };

  # lets niri's touchpad-toggle.sh write the inhibit file without root
  services.udev.extraRules = ''
    SUBSYSTEM=="input", ATTRS{name}=="ZNT0001:00 14E5:E760 Touchpad", ACTION=="add", RUN+="${pkgs.coreutils}/bin/chmod g+w /sys%p/inhibited"
  '';

  # palm rejection with keyd's virtual keyboard
  # https://github.com/rvaiya/keyd/issues/723
  environment.etc."libinput/local-overrides.quirks".text = ''
    [Serial Keyboards]
    MatchUdevType=keyboard
    MatchName=keyd virtual keyboard
    AttrKeyboardIntegration=internal
  '';
}
