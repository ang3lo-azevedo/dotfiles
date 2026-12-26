{
  lib,
  pkgs,
  ...
}: let
  pname = "misterdownloadmanager";
  version = "0.6.1";
  src = pkgs.fetchurl {
    url = "https://github.com/anefzaoui/misterdownloadmanager/releases/download/v${version}/MisterDownloadManager-${version}-linux-x86_64.AppImage";
    sha256 = "de1aa619385bd95423840f064e4bf47f2b764f06dd844fe9525a087c3591cbdb";
  };
  appimageContents = pkgs.appimageTools.extract {inherit pname version src;};
  misterdownloadmanager = pkgs.appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      mkdir -p $out/share/applications
      for f in ${appimageContents}/*.desktop ${appimageContents}/usr/share/applications/*.desktop; do
        [ -f "$f" ] || continue
        sed -E 's|^Exec=[^ ]+|Exec=misterdownloadmanager|' "$f" > "$out/share/applications/$(basename "$f")"
      done
      if [ -d ${appimageContents}/usr/share/icons ]; then
        cp -r ${appimageContents}/usr/share/icons $out/share/
      fi
    '';

    meta = {
      description = "Open-source multi-connection download manager with TorBox support";
      homepage = "https://github.com/anefzaoui/misterdownloadmanager";
      license = lib.licenses.gpl3Only;
      mainProgram = "misterdownloadmanager";
      platforms = ["x86_64-linux"];
    };
  };
  misterdownloadmanagerNmhost = pkgs.stdenv.mkDerivation {
    pname = "misterdownloadmanager-nmhost";
    inherit version;
    dontUnpack = true;
    nativeBuildInputs = [pkgs.autoPatchelfHook];
    buildInputs = [pkgs.stdenv.cc.cc.lib];
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin" "$out/lib/mozilla/native-messaging-hosts" "$out/etc/chromium/native-messaging-hosts"
      install -m755 "${appimageContents}/usr/bin/misterdownloadmanager-nmhost" "$out/bin/misterdownloadmanager-nmhost"
      cat > "$out/lib/mozilla/native-messaging-hosts/com.misterdownloadmanager.host.json" <<EOF
      {
        "allowed_extensions": [
          "integration@misterdownloadmanager.com"
        ],
        "description": "Mister Download Manager",
        "name": "com.misterdownloadmanager.host",
        "path": "$out/bin/misterdownloadmanager-nmhost",
        "type": "stdio"
      }
      EOF
      cat > "$out/etc/chromium/native-messaging-hosts/com.misterdownloadmanager.host.json" <<EOF
      {
        "allowed_origins": [
          "chrome-extension://oogbclbbninliongijffeeggalppliok/",
          "chrome-extension://ejoleppdfgjdndddcjoehopknmlglojp/",
          "chrome-extension://hboeebimpjfagammfmiepdadlgmoddag/"
        ],
        "description": "Mister Download Manager",
        "name": "com.misterdownloadmanager.host",
        "path": "$out/bin/misterdownloadmanager-nmhost",
        "type": "stdio"
      }
      EOF
      runHook postInstall
    '';
  };
in {
  home.packages = [
    misterdownloadmanager
  ];

  programs.zen-browser.nativeMessagingHosts = [
    misterdownloadmanagerNmhost
  ];

  home.file = {
    ".config/chromium/NativeMessagingHosts/com.misterdownloadmanager.host.json".source = "${misterdownloadmanagerNmhost}/etc/chromium/native-messaging-hosts/com.misterdownloadmanager.host.json";
    ".config/google-chrome/NativeMessagingHosts/com.misterdownloadmanager.host.json".source = "${misterdownloadmanagerNmhost}/etc/chromium/native-messaging-hosts/com.misterdownloadmanager.host.json";
  };
}
