_: {
  programs.btop = {
    enable = true;
    # keep the system cap_perfmon wrapper (/run/wrappers/bin/btop) as the only binary
    package = null;
    settings = {
      theme_background = false;
      # only the eGPU is detected (Intel iGPU fails engine discovery), and listing
      # a missing gpu1 makes btop reject shown_boxes and hide gpu0 too
      shown_boxes = "cpu mem net proc gpu0";
      show_gpu_info = "On";
      # rocm-smi cannot dlopen libdrm_amdgpu.so in nixpkgs, so rsmi_dev_name_get returns blank
      custom_gpu_name0 = "RX 9060 XT";
      update_ms = 1000;
      use_fstab = true;
      disks_filter = "exclude=/nix /persist";
    };
  };

  xdg.desktopEntries.btop = {
    name = "btop++";
    genericName = "System Monitor";
    exec = "ghostty --class=btop --title=btop -e btop";
    terminal = false;
    icon = "btop";
    categories = ["System" "Monitor"];
  };
}
