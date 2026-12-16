{
  inputs,
  lib,
  pkgs,
  ...
}: let
  localPath = inputs.self + "/pkgs/samsung-galaxy-book-linux-fixes";
  # Same working-tree-over-pinned-input choice as the speaker and webcam fixes
  fixesSrc =
    if builtins.pathExists (localPath + "/docs/gen_icc.py")
    then localPath
    else inputs.samsung-galaxy-book-linux-fixes;

  # This panel is the SDC4188 the generator was characterized against, so the
  # factory default set needs no EDID and builds purely. natural carries the
  # panel's native primaries, the profile an app's own color management wants.
  sdc4188-icc = pkgs.runCommandLocal "sdc4188-icc" {nativeBuildInputs = [pkgs.python3];} ''
    mkdir -p "$out"
    LD_LIBRARY_PATH=${lib.makeLibraryPath [pkgs.lcms2]} python3 -I ${fixesSrc + "/docs/gen_icc.py"} "$out"
  '';
in {
  # niri has no color management, so the desktop stays native gamut. These profiles
  # let individual color-managed apps map to the panel themselves. Pick natural as
  # the monitor profile in GIMP and the like. Not wired into Zen: Firefox applies one
  # global profile to every window, which would miscolor the external monitors.
  xdg.dataFile = {
    "icc/sdc4188-vivid.icc".source = "${sdc4188-icc}/sdc4188-vivid.icc";
    "icc/sdc4188-natural.icc".source = "${sdc4188-icc}/sdc4188-natural.icc";
    "icc/sdc4188-p3.icc".source = "${sdc4188-icc}/sdc4188-p3.icc";
    "icc/sdc4188-adobergb.icc".source = "${sdc4188-icc}/sdc4188-adobergb.icc";
  };
}
