{pkgs, ...}: let
  sharedExtensions = import ../shared-extensions.nix;
in {
  home.activation.installCursorExtensions = ''
    if command -v cursor >/dev/null 2>&1; then
      echo "Installing Cursor extensions..."
      ${pkgs.lib.concatMapStringsSep "\n" (extId: ''
        cursor --install-extension "${extId}" || true
      '')
      sharedExtensions.extensionIds}
    else
      echo "Cursor not found, skipping extension installation"
    fi
  '';
}
