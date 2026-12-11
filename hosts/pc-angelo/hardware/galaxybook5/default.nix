{
  config,
  lib,
  inputs,
  modulesPath,
  ...
}: {
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    "${inputs.self}/modules/hardware/bluetooth.nix"
    "${inputs.self}/modules/hardware/amdgpu.nix"
    "${inputs.self}/modules/hardware/egpu-rebar.nix"
    "${inputs.self}/modules/hardware/intelgpu.nix"
    "${inputs.self}/modules/hardware/thunderbolt.nix"
    "${inputs.self}/modules/hardware/fwupd.nix"
    "${inputs.self}/modules/hardware/samsung-galaxy-book"
  ];

  boot = {
    initrd = {
      availableKernelModules = [
        "vmd"
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "usbhid"
        "usb_storage"
        "sd_mod"
        "i8042"
        "atkbd"
        "intel_lpss_pci"
        "i2c_designware_core"
        "i2c_designware_platform"
        "i2c_hid_acpi"
        "virtio_pci"
        "virtio_blk"
        "virtio_scsi"
        "ata_piix"
        "uhci_hcd"
      ];

      kernelModules = ["xe"];

      supportedFilesystems = ["btrfs" "ntfs3" "ntfs"];
    };

    kernelParams = ["xe.force_probe=*" "quiet" "loglevel=3" "systemd.show_status=auto" "rd.udev.log_level=3"];
    consoleLogLevel = 0;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  networking.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
