# Keep pure binary extractions, autoPatchelf, and lightweight wrappers
# on the local machine instead of sending large archives to remote builders.
final: prev: let
  pinLocal = pkg:
    pkg.overrideAttrs (old: {
      preferLocalBuild = true;
      requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
    });

  wrapFirefoxLocal = fn: browser: let
    orig = fn browser;
  in
    final.lib.makeOverridable (
      final.lib.setFunctionArgs (cfg: pinLocal (orig cfg)) (final.lib.functionArgs orig)
    );
in {
  wrapFirefox =
    if prev ? wrapFirefox
    then
      (final.lib.setFunctionArgs (wrapFirefoxLocal prev.wrapFirefox) (
        final.lib.functionArgs prev.wrapFirefox
      ))
      // {
        override = args: wrapFirefoxLocal (prev.wrapFirefox.override args);
      }
    else prev.wrapFirefox;

  google-antigravity-cli =
    if prev ? google-antigravity-cli
    then pinLocal prev.google-antigravity-cli
    else prev.google-antigravity-cli;

  google-antigravity-ide-no-fhs =
    if prev ? google-antigravity-ide-no-fhs
    then pinLocal prev.google-antigravity-ide-no-fhs
    else prev.google-antigravity-ide-no-fhs;

  binaryninja-personal =
    if prev ? binaryninja-personal
    then pinLocal prev.binaryninja-personal
    else prev.binaryninja-personal;

  betterbird =
    if prev ? betterbird
    then pinLocal prev.betterbird
    else prev.betterbird;

  gdsdecomp =
    if prev ? gdsdecomp
    then pinLocal prev.gdsdecomp
    else prev.gdsdecomp;

  harbor =
    if prev ? harbor
    then pinLocal prev.harbor
    else prev.harbor;

  archi =
    if prev ? archi
    then pinLocal prev.archi
    else prev.archi;

  aiostreams-desktop =
    if prev ? aiostreams-desktop
    then pinLocal prev.aiostreams-desktop
    else prev.aiostreams-desktop;

  sunbird =
    if prev ? sunbird
    then pinLocal prev.sunbird
    else prev.sunbird;

  VIctory-fxceless =
    if prev ? VIctory-fxceless
    then pinLocal prev.VIctory-fxceless
    else prev.VIctory-fxceless;

  kytyps5 =
    if prev ? kytyps5
    then pinLocal prev.kytyps5
    else prev.kytyps5;

  anyps5 =
    if prev ? anyps5
    then pinLocal prev.anyps5
    else prev.anyps5;

  cura-appimage =
    if prev ? cura-appimage
    then pinLocal prev.cura-appimage
    else prev.cura-appimage;
}
