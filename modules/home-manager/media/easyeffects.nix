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
in {
  services.easyeffects = {
    enable = true;
    # GalaxyBook speaker and headphone EQ presets from the MAX98390 speaker fix.
    # The daemon loads none until one is set under Presets, Autoload in the GUI.
    extraPresets = lib.listToAttrs (map toPreset jsonFiles);
  };
}
