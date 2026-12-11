{
  # Compressed swap in RAM, used before the encrypted disk swap partition
  # (priority 5 against -1). The partition stays for overflow and hibernation.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  boot.kernel.sysctl = {
    # swapping to zram is cheap, so prefer it over evicting file cache
    "vm.swappiness" = 180;
    # zram has no seek cost, read-ahead only wastes decompression
    "vm.page-cluster" = 0;
  };
}
