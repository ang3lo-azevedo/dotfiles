{
  networking = {
    wireless = {
      # wpa_supplicant and iwd conflict: both manage the same wireless interfaces
      enable = false;
      iwd = {
        enable = true;
        settings.Scan.RandomizeMAC = true;
      };
    };

    networkmanager.wifi.backend = "iwd";
  };
}
