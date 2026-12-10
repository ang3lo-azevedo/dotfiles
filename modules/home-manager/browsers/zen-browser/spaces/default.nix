{lib}: let
  sortWithIndex = items: let
    indexed = lib.imap1 (idx: item: {inherit idx item;}) items;
    sorted =
      builtins.sort (
        a: b:
          if (a.item.order or 1000) == (b.item.order or 1000)
          then a.idx < b.idx
          else (a.item.order or 1000) < (b.item.order or 1000)
      )
      indexed;
  in
    map (x: x.item) sorted;

  assignPositions = startPos: items:
    lib.listToAttrs (
      lib.imap1 (i: item: {
        inherit (item) name;
        value =
          removeAttrs item [
            "name"
            "order"
          ]
          // {
            position = startPos + i;
          };
      }) (sortWithIndex items)
    );

  readPinsDir = dir: let
    entries = builtins.readDir dir;
    directPins = lib.imap1 (i: p: {order = i;} // p) (
      if entries ? "pins.nix"
      then (import (dir + "/pins.nix")).pins or []
      else []
    );
    subDirs = lib.attrNames (lib.filterAttrs (_: type: type == "directory") entries);
    folderPins =
      map (
        sub: let
          subDir = dir + "/${sub}";
          subEntries = builtins.readDir subDir;
          folderList =
            if subEntries ? "default.nix"
            then (import (subDir + "/default.nix")).pins or []
            else [];
          folder =
            if folderList != []
            then builtins.head folderList
            else {
              name = sub;
              isGroup = true;
            };
          childPins = readPinsDir subDir;
        in
          folder // {isGroup = true;} // lib.optionalAttrs (childPins != {}) {pins = childPins;}
      )
      subDirs;
  in
    assignPositions 100 (directPins ++ folderPins);

  rootEntries = builtins.readDir ./.;
  spaceDirs = lib.attrNames (lib.filterAttrs (_: type: type == "directory") rootEntries);

  spacesList =
    map (
      sub: let
        subDir = ./. + "/${sub}";
        spaceItem = builtins.head (import (subDir + "/default.nix")).spaces;
        spacePins = readPinsDir subDir;
      in
        spaceItem // lib.optionalAttrs (spacePins != {}) {pins = spacePins;}
    )
    spaceDirs;

  essentials = (import ./essentials.nix).pins or [];
  containers = (import ./containers.nix).containers or [];

  processContainers = items:
    lib.listToAttrs (
      map (item: {
        inherit (item) name;
        value = removeAttrs item ["name"];
      })
      items
    );
in {
  pinsForce = false;
  spacesForce = true;
  containersForce = true;
  pins = assignPositions 100 essentials;
  spaces = assignPositions 1000 spacesList;
  containers = processContainers containers;
}
