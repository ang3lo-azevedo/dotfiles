# Mesa git from chaotic-nyx for RDNA4 (RX 9060 XT) RADV fixes
{inputs, ...}: {
  imports = [
    inputs.chaotic.nixosModules.nyx-overlay
    inputs.chaotic.nixosModules.mesa-git
  ];

  chaotic.mesa-git.enable = true;
}
