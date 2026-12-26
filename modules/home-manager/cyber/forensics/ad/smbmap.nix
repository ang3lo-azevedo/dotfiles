{pkgs, ...}: {
  # FIXME: drop once nixpkgs updates smbmap's upstream metadata (1.10.8 vs 1.10.7)
  home.packages = [
    (pkgs.unstable.smbmap.overridePythonAttrs {
      dontCheckPythonMetadata = true;
    })
  ];
}
