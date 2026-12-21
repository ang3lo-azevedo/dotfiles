{
  config,
  pkgs,
  ...
}: let
  pulseCorkFilter = pkgs.stdenv.mkDerivation {
    pname = "pulse-cork-filter";
    version = "0.1.0";
    src = ./soundshare;

    buildInputs = [pkgs.libpulseaudio.dev];

    buildPhase = ''
      $CC -O2 -Wall -Wextra -Werror -fPIC -shared \
        -Wl,--version-script=pulse-cork-filter.map \
        -o libpulse-cork-filter.so \
        pulse-cork-filter.c -ldl -lpthread
    '';

    installPhase = ''
      install -Dm755 libpulse-cork-filter.so "$out/lib/libpulse-cork-filter.so"
    '';
  };

  # nixcord builds Phoenix but installPackage is off, so wrap its final package
  # here for env it gives no option to set.
  phoenix = config.programs.nixcord.finalPackage.phoenix;
in {
  home.packages = [
    (pkgs.symlinkJoin {
      name = "discord-phoenix-wrapped";
      paths = [phoenix];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        if [ -L "$out/bin" ]; then
          rm "$out/bin"
          mkdir -p "$out/bin"
          ln -s "${phoenix}/bin/"* "$out/bin/"
        fi
        rm -f "$out/bin/discord-phoenix"
        # Lunar Lake's iHD H.264 encode corrupts screen shares to green, so deny
        # VA-API and let it software-encode. Loses hardware decode too, cheap here.
        makeWrapper "${phoenix}/bin/discord-phoenix" "$out/bin/discord-phoenix" \
          --prefix LD_PRELOAD : "${pulseCorkFilter}/lib/libpulse-cork-filter.so" \
          --set LIBVA_DRIVER_NAME disabled
      '';
      meta = phoenix.meta or {};
    })
  ];
}
