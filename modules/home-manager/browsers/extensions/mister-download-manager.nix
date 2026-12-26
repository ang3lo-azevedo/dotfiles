{pkgs, ...}: {
  my.browsers.extensions.mister-download-manager = {
    firefoxPackage = pkgs.firefoxAddons.mister-download-manager;
    chromeId = "ejoleppdfgjdndddcjoehopknmlglojp";
    chromiumUrl = "https://github.com/anefzaoui/misterdownloadmanager/releases/download/v0.6.1/MisterDownloadManager-0.6.1-extension-chromium.zip";
    chromiumHash = "bcfe6b7298a58201a6c532f060a37c77be7cc39c44021b019360bac9b44a4347";
  };
}
