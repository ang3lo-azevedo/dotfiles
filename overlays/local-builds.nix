# Keep pure binary extractions, autoPatchelf, and lightweight wrappers
# on the local machine instead of sending large archives to remote builders.
final: prev: let
  pinLocal = pkg:
    pkg.overrideAttrs (old: {
      preferLocalBuild = true;
      requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
    });

  pinLocalOverridable = pkg:
    (pinLocal pkg)
    // {
      override = args: pinLocal (pkg.override args);
    };

  localStdenv =
    prev.stdenv
    // {
      mkDerivation = args:
        (prev.stdenv.mkDerivation args).overrideAttrs (old: {
          preferLocalBuild = true;
          requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
        });
    };

  wrapFirefoxLocal = fn: browser: let
    orig = fn browser;
  in
    final.lib.makeOverridable (
      final.lib.setFunctionArgs (cfg: pinLocal (orig cfg)) (final.lib.functionArgs orig)
    );
in {
  wrapFirefox =
    (final.lib.setFunctionArgs (wrapFirefoxLocal prev.wrapFirefox) (
      final.lib.functionArgs prev.wrapFirefox
    ))
    // {
      override = args: wrapFirefoxLocal (prev.wrapFirefox.override args);
    };

  vscode-utils = prev.vscode-utils.override {
    stdenv = localStdenv;
  };

  spotify = pinLocalOverridable prev.spotify;
  spotifywm = pinLocalOverridable prev.spotifywm;
  vscodium = pinLocalOverridable prev.vscodium;

  google-antigravity-cli = pinLocal prev.google-antigravity-cli;
  google-antigravity-ide-no-fhs = pinLocal prev.google-antigravity-ide-no-fhs;
  binaryninja-personal = pinLocal prev.binaryninja-personal;
  betterbird = pinLocal prev.betterbird;
  gdsdecomp = pinLocal prev.gdsdecomp;
  harbor = pinLocal prev.harbor;
  archi = pinLocal prev.archi;
  aiostreams-desktop = pinLocal prev.aiostreams-desktop;
  sunbird = pinLocal prev.sunbird;
  VIctory-fxceless = pinLocal prev.VIctory-fxceless;
  kytyps5 = pinLocal prev.kytyps5;
  anyps5 = pinLocal prev.anyps5;
  cura-appimage = pinLocal prev.cura-appimage;
}
