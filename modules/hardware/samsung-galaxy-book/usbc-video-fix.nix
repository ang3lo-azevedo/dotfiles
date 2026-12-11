_: {
  services.udev.extraRules = ''
    # the USB-C video adapter takes seat master and crashes Wayland with a DRM access error
    ATTRS{idVendor}=="25a4", ATTRS{idProduct}=="9311", TAG-="master-of-seat"
  '';
}
