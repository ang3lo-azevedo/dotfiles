{pkgs, ...}: {
  home.packages =
    [
      pkgs._7zz
    ]
    ++ (with pkgs; [
      cachix
      jq
      nvfetcher
      pre-commit
      bitwarden-desktop
    ]);

  imports = [
    ./default-apps.nix
    ./sqlitebrowser.nix
    ./hyprfm.nix
    ./keyring
    ./zsh
    ./ghostty.nix
    ./popsicle.nix
    ./discord
    #./pear-desktop.nix
    ./wlr-randr.nix
    ./wlr-layout-ui.nix
    ./brightnessctl.nix
    ./fastfetch.nix
    ./pavucontrol.nix
    ./qpwgraph.nix
    ./nautilus
    ./network-manager-applet.nix
    #./trakt-scrobbler.nix TODO: Fix Trakt Scrobbler
    ./yazi.nix
    ./ncdu.nix
    ./universal-android-debloater.nix
    ./scrcpy.nix
    ./kdeconnect.nix
    ./syncthing.nix
    ./openvpn.nix
    #./linoffice.nix
    ./bottles.nix

    #./affinity.nix

    ./xournalapp.nix
    ./libreoffice.nix
    ./bambu-studio.nix
    ./orca-slicer.nix
    #./freecad.nix
    #./autodesk-fusion.nix

    ./flare-signal.nix
    #./zapzap.nix
    ./zapfast.nix
    ./ayugram.nix
    ./betterbird.nix
    ./zoom.nix
    ./restic-browser.nix
    ./ventoy.nix
    ./calendar.nix
    ./downloads.nix
    ./auteticacaogovpt.nix
    ./session.nix
    ./openlogi.nix
    ./btop-override.nix
    ./ssh.nix
  ];
}
