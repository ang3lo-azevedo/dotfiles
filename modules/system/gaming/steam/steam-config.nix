{
  pkgs,
  inputs,
  ...
}: {
  programs.steam = {
    enable = true;

    gamescopeSession.enable = true;

    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;

    protontricks.enable = true;

    platformOptimizations.enable = true;
  };

  programs.steam.extraCompatPackages = with pkgs; [
    # x86_64-v3 needs AVX2
    inputs.chaotic.packages.${pkgs.stdenv.hostPlatform.system}.proton-cachyos-bin_x86_64_v3
    # syscall/CPUID spoofing for anti-cheat
    proton-linuwux
    proton-ge-bin
    steamtinkerlaunch
  ];

  # the compat tool entry doesn't provide the CLI and settings GUI
  environment.systemPackages = [pkgs.steamtinkerlaunch];
}
