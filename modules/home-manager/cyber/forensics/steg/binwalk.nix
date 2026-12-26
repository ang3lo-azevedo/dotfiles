{pkgs, ...}: {
  # FIXME: drop once nixpkgs sets dontCheckPythonMetadata on uefi-firmware-parser
  # (it overrides pname from uefi_firmware to uefi-firmware-parser)
  home.packages = [
    (pkgs.unstable.binwalk.override {
      uefi-firmware-parser = pkgs.unstable.uefi-firmware-parser.overrideAttrs {
        dontCheckPythonMetadata = true;
      };
    })
  ];
}
