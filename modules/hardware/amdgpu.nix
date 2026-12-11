{
  config,
  lib,
  options,
  pkgs,
  ...
}:
lib.mkMerge [
  {
    boot.initrd.kernelModules = ["amdgpu"];
    services.xserver.videoDrivers = ["amdgpu"];

    hardware.amdgpu.opencl.enable = true;

    environment.systemPackages = with pkgs; [
      clinfo
      rocmPackages.rocminfo
    ];

    # the BIOS sizes the Thunderbolt bridge windows too small for the eGPU's
    # 16GB BAR, so the assignment fails on some boots without this
    boot.kernelParams = [
      "pci=realloc=on"

      # FIXME: remove once the eGPU unplug freeze is traced. CachyOS ships pstore
      # off and lockups don't panic, so otherwise nothing is left in /sys/fs/pstore
      "efi_pstore.pstore_disable=0"
      "nmi_watchdog=panic"
      "softlockup_panic=1"
    ];

    /*
       # Handle eGPU hot-unplug gracefully
    boot.kernelParams = [
      # Allow ACPI hotplug to work properly
      "pci=pcie_bus_safe"
      # Enable runtime PM for PCIe devices (helps with eGPU hot-unplug)
      "amd_iommu=on"
    ];

    # Enable PCIe hotplug support
    boot.kernelModules = [ "pcie_hp" "acpihp" ];
    */
  }
  (lib.optionalAttrs (options ? chaotic) (
    lib.mkIf config.hardware.amdgpu.opencl.enable {
      chaotic.mesa-git.extraPackages = with pkgs; [
        rocmPackages.clr
        rocmPackages.clr.icd
      ];
    }
  ))
]
