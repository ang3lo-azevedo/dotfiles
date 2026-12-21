# Keep the Thunderbolt dock's Titan Ridge USB controller and hubs out of runtime
# PM, and set PCIe ASPM to performance to prevent USB audio dropouts under eGPU load.
_: {
  boot.kernelParams = ["pcie_aspm.policy=performance"];

  services.udev.extraRules = ''
    # Intel JHL7440 Thunderbolt 3 USB Controller [Titan Ridge DD 2018]
    ACTION=="add|change", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{device}=="0x15f0", ATTR{power/control}="on"

    # USB hubs attached to the dock (avoid autosuspend while gaming)
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="05e3", ATTR{idProduct}=="0610", ATTR{power/control}="on"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="057e", ATTR{idProduct}=="200c", ATTR{power/control}="on"
    ACTION=="add|change", SUBSYSTEM=="usb", ATTR{idVendor}=="2148", ATTR{idProduct}=="7022", ATTR{power/control}="on"
  '';
}
