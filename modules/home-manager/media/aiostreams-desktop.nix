{
  lib,
  pkgs,
  ...
}: let
  version = "0.33.0";

  # The NUR package is behind upstream. This stops applying by itself once the
  # NUR reaches this version, and can then be dropped.
  aiostreams-desktop =
    if lib.versionAtLeast pkgs.aiostreams-desktop.version version
    then pkgs.aiostreams-desktop
    else
      pkgs.aiostreams-desktop.overrideAttrs {
        inherit version;
        src = pkgs.fetchurl {
          url = "https://github.com/Viren070/AIOStreams/releases/download/desktop-v${version}/aiostreams-desktop-linux-x64.flatpak";
          hash = "sha256-g9ugY4RlsQcBHMStvaUbYO0HWvor06n7fwRji81bF5o=";
        };
      };
in {
  home.packages = [
    aiostreams-desktop
  ];

  # Options for the built-in player, matching the picture and cache settings of
  # the mpv config. The app sets the video output, languages and controls itself.
  xdg.configFile."AIOStreams Desktop/mpv/mpv.conf" = {
    # The app writes a commented-out template here on its first start
    force = true;
    text = ''
      profile=high-quality

      cache=yes
      cache-secs=300
      demuxer-readahead-secs=60
      demuxer-max-bytes=1GiB
      demuxer-max-back-bytes=128MiB
      stream-buffer-size=16MiB
      network-timeout=30

      scale=spline36
      cscale=lanczos
      dscale=mitchell
      scale-antiring=0.7
      cscale-antiring=0.7
      dscale-antiring=0.7
      sigmoid-upscaling=yes
      linear-downscaling=no
      correct-downscaling=yes

      deband=yes
      deband-iterations=2
      deband-threshold=35
      deband-range=16
      deband-grain=0

      dither=fruit
      dither-depth=8
      temporal-dither=yes
    '';
  };
}
