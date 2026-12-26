_: {
  services.udev.extraRules = ''
    # Deauthorize the empty MXTronics card reader in the Nintendo CRD-001 hub to stop 10s usb-storage reset loops and port timeouts
    ACTION=="add|change", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="aaaa", ATTR{idProduct}=="8816", ATTR{authorized}=="1", ATTR{authorized}="0"
  '';
}
