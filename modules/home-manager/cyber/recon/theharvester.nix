{pkgs, ...}: {
  # FIXME: drop once nixpkgs updates theharvester for flit-core 4.x
  home.packages = [
    (pkgs.unstable.theharvester.overridePythonAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          substituteInPlace pyproject.toml --replace-fail 'flit_core >=3.11,<4' 'flit_core >=3.11'
        '';
    }))
  ];
}
