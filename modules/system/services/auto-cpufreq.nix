{
  services.power-profiles-daemon.enable = false;

  services.auto-cpufreq = {
    enable = true;
    settings = {
      battery = {
        governor = "powersave";
        turbo = "auto";
        energy_perf_bias = "balance_power";
      };

      charger = {
        governor = "performance";
        turbo = "auto";
        energy_perf_bias = "performance";
        # Samsung firmware stays on "balanced" otherwise, which caps the
        # package power at 34 W even with the performance governor
        platform_profile = "performance";
      };
    };
  };
}
