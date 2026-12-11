{
  lib,
  pkgs,
  config,
  ...
}: let
  sharedExtensions = import ../shared-extensions.nix;

  marketplace = pkgs.nix-vscode-extensions.vscode-marketplace;
  openvsx = pkgs.nix-vscode-extensions.open-vsx;

  # nixpkgs first, then the marketplace, then open-vsx
  extensionIdToPackage = extId: let
    parts = pkgs.lib.splitString "." extId;
    publisher = builtins.head parts;
    name = pkgs.lib.concatStringsSep "." (builtins.tail parts);

    inPkgs = (pkgs.vscode-extensions ? ${publisher}) && (pkgs.vscode-extensions.${publisher} ? ${name});
    inMarketplace = (marketplace ? ${publisher}) && (marketplace.${publisher} ? ${name});
  in
    if inPkgs
    then pkgs.vscode-extensions.${publisher}.${name}
    else if inMarketplace
    then marketplace.${publisher}.${name}
    else openvsx.${publisher}.${name};
in {
  # symlinked from the store: the antigravity-ide CLI drops install requests while
  # the IDE is running and mishandles --user-data-dir
  home.activation.installAntigravityExtensions = lib.hm.dag.entryAfter ["writeBoundary"] ''
        echo "Installing Antigravity extensions..."
        EXT_DIR="${config.home.homeDirectory}/.antigravity-ide/extensions"
        $DRY_RUN_CMD mkdir -p "$EXT_DIR"

        $DRY_RUN_CMD find "$EXT_DIR" -maxdepth 1 -type l -lname '/nix/store/*' -delete || true

        $DRY_RUN_CMD rm -f "$EXT_DIR/.obsolete"

        ${pkgs.lib.concatMapStringsSep "\n" (
      extId: let
        extPkg = extensionIdToPackage extId;
      in ''
        for extPath in "${extPkg}/share/vscode/extensions/"*; do
          if [ -d "$extPath" ]; then
            extName=$(basename "$extPath")
            extVersion=$(${pkgs.jq}/bin/jq -r .version "$extPath/package.json" 2>/dev/null || echo "1.0.0")
            $DRY_RUN_CMD ln -sfn "$extPath" "$EXT_DIR/$extName"
            $DRY_RUN_CMD ln -sfn "$extPath" "$EXT_DIR/$extName-$extVersion"
          fi
        done
      ''
    ) (sharedExtensions.extensionIds ++ ["crsx.ag-usage"])}

        # without a manifest the IDE only discovers a subset of the extensions
        if [[ -z $DRY_RUN_CMD ]]; then
          echo "[" > "$EXT_DIR/extensions.json.tmp"
          first=1
          for extLink in "$EXT_DIR"/*/; do
            extPath=$(readlink -f "$extLink")
            [[ -d "$extPath" ]] || continue
            extName=$(basename "$extLink")
            # skip the versioned duplicate symlinks
            if [[ ! "$extName" =~ -[0-9]+\.[0-9]+\.[0-9]+(-.*)?$ ]]; then
              extId=$(${pkgs.jq}/bin/jq -r '.publisher + "." + .name | ascii_downcase' "$extPath/package.json" 2>/dev/null) || continue
              extVersion=$(${pkgs.jq}/bin/jq -r '.version' "$extPath/package.json" 2>/dev/null || echo "1.0.0")
              versionedName="''${extId}-''${extVersion}"
              if [[ $first -eq 0 ]]; then echo "," >> "$EXT_DIR/extensions.json.tmp"; fi
              first=0
              cat >> "$EXT_DIR/extensions.json.tmp" <<JSON
        {
          "identifier": { "id": "$extId" },
          "version": "$extVersion",
          "location": { "\$mid": 1, "path": "$EXT_DIR/$versionedName", "scheme": "file" },
          "relativeLocation": "$versionedName"
        }
    JSON
            fi
          done
          echo "]" >> "$EXT_DIR/extensions.json.tmp"
          mv -f "$EXT_DIR/extensions.json.tmp" "$EXT_DIR/extensions.json"
          echo "Registered $(${pkgs.jq}/bin/jq 'length' "$EXT_DIR/extensions.json") extensions."
        fi
  '';
}
