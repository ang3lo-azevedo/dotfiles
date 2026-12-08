{
  # Syncthing: syncs ~/Books and ~/Papers with the Boox (and phone).
  # Web UI: http://127.0.0.1:8384  (folders/devices are configured there)
  services.syncthing = {
    enable = true;
    tray.enable = false;
  };
}
