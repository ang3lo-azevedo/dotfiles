{pkgs, ...}: {
  # FIXME: drop once nixpkgs fixes gnustep-base for Clang 23 (reuse overlaid unar)
  home.packages = [
    (pkgs.unstable.unblob.override {
      inherit (pkgs) unar;
    })
  ];
}
