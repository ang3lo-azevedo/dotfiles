{pkgs, ...}: {
  # skip the multi-tens-of-minutes doctest suite whenever a python dep changes
  home.packages = [
    (pkgs.sage.override {requireSageTests = false;})
  ];
}
