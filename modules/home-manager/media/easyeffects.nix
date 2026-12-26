{
  inputs,
  lib,
  ...
}: let
  localPath = inputs.self + "/pkgs/samsung-galaxy-book-linux-fixes";
  # Prefer the working-tree submodule over the pinned flake input, same as the
  # system speaker fix in modules/hardware/samsung-galaxy-book/audio.nix
  fixesSrc =
    if builtins.pathExists (localPath + "/speaker-fix/easyeffects-presets/GalaxyBook-Speakers-Warm.json")
    then localPath
    else inputs.samsung-galaxy-book-linux-fixes;
  presetsDir = fixesSrc + "/speaker-fix/easyeffects-presets";

  jsonFiles = lib.filter (lib.hasSuffix ".json") (builtins.attrNames (builtins.readDir presetsDir));
  # Each file is already {"output": {...}}, the exact shape extraPresets wants,
  # so hand the parsed JSON straight through keyed by its name without .json
  toPreset = file:
    lib.nameValuePair
    (lib.removeSuffix ".json" file)
    (builtins.fromJSON (builtins.readFile (presetsDir + "/${file}")));
  mkAutoload = device: device-description: device-profile: preset-name:
    lib.nameValuePair
    "easyeffects/autoload/output/${device}:${device-profile}.json"
    {
      text = builtins.toJSON {
        inherit device device-description device-profile preset-name;
      };
    };
in {
  services.easyeffects = {
    enable = true;
    # GalaxyBook speaker and headphone EQ presets from the MAX98390 speaker fix.
    # Flat clears the 120 Hz high-pass speaker preset when switching to headphones.
    extraPresets =
      (lib.listToAttrs (map toPreset jsonFiles))
      // {
        Flat = {
          output = {
            blocklist = [];
            plugins_order = [];
          };
        };
      };
  };

  # EasyEffects 8+ reads autoload rules from ~/.local/share/easyeffects/autoload/output
  xdg.dataFile = lib.listToAttrs [
    # Warm-Louder targets Book5 Pro with the optional max98390-galaxybook.bin table
    (mkAutoload
      "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink"
      "Core Ultra 200V Series Processors HD Audio Speaker"
      "[Out] Speaker"
      "GalaxyBook-Speakers-Warm-Louder")
    (mkAutoload
      "alsa_output.usb-SteelSeries_Arctis_Nova_3P_Wireless-00.analog-stereo"
      "Arctis Nova 3P Wireless Analog Stereo"
      "analog-output"
      "Flat")
  ];
}
