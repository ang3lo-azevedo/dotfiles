{
  # sched_ext scheduler on top of the BORE kernel; stopping scx_loader falls back
  # to BORE without a reboot
  services.scx-loader = {
    enable = true;
    config.default_sched = "scx_lavd";
  };
}
