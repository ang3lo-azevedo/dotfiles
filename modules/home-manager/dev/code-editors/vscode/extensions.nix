{pkgs, ...}: let
  sharedExtensions = import ../shared-extensions.nix;

  marketplace = pkgs.nix-vscode-extensions.vscode-marketplace;

  extensionIdToPackage = extId: let
    parts = pkgs.lib.splitString "." extId;
    publisher = builtins.head parts;
    name = pkgs.lib.concatStringsSep "." (builtins.tail parts);
    publisherAttr = builtins.getAttr publisher marketplace;
  in
    builtins.getAttr name publisherAttr;
in {
  programs.vscode.profiles.default.extensions =
    map extensionIdToPackage sharedExtensions.extensionIds;
}
