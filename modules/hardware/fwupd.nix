_: {
  # Firmware updater (LVFS): Thunderbolt retimers, docks, SSDs, UEFI.
  services.fwupd = {
    enable = true;
    # it polls the Arctis receiver every 20s for the headset, detaching its HID
    # interface each time
    daemonSettings.DisabledPlugins = ["steelseries"];
  };
}
