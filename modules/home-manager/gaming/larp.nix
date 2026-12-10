# GTA VI through larp (github.com/gamingwithhomie/larp), next to VIctory-xmem.
# larp.exe is a Windows program that runs under Proton (umu-run). Its build
# needs a Rust toolchain for the Windows MSVC target and Microsoft's SDK, which
# nixpkgs cannot provide, so `gta6-larp` cross-builds it in the victory-xmem
# box, which already has both. The checkout, its build and larp's data (Proton
# prefix, shader caches, saves) live on the games drive, next to the game.
# The first `gta6-larp` clones, builds and sets everything up by itself.
{
  config,
  pkgs,
  ...
}: let
  box = "victory-xmem";
  gamesUuid = "5c0f37e8-7132-40a6-aa5b-e83c35ba83aa";
  gtaDir = "/run/media/${config.home.username}/${gamesUuid}/games/gtavii";
  repo = "${gtaDir}/larp";
  exe = "${repo}/target/x86_64-pc-windows-msvc/release/larp.exe";

  # nixpkgs' proton-ge-bin stops at 11-15, and larp needs 11-16 or newer on
  # AMD: older ones crash RADV once ray tracing starts and mistranslate some of
  # the game's shaders. Switch to proton-ge-bin.steamcompattool once it is there
  proton = pkgs.fetchzip {
    url = "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton11-17/GE-Proton11-17-x86_64.tar.gz";
    hash = "sha256-dZQ1aV2tC5OD0Z/6HrctckTeWTXYP1h3fPy2Hhj1IzE=";
  };

  # AMD's signed FidelityFX DLLs, for FSR 4 and its frame generation. The
  # hashes are the ones larp's linux/setup.sh pins
  fsrDll = name: hash:
    pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/signedbin/amd_fidelityfx_${name}_dx12.dll";
      inherit hash;
    };
  fsr = pkgs.runCommand "amd-fidelityfx-dx12-2.4.0" {} ''
    mkdir $out
    cp ${fsrDll "loader" "sha256-4hkdPAgovkXriv/U4+wDePIpOtw0W3cqcXDtzzsCHss="} $out/amd_fidelityfx_loader_dx12.dll
    cp ${fsrDll "upscaler" "sha256-qtT8zMspCEplX5pPn2E70iyMA/tKD4hAFIzGVDtMys4="} $out/amd_fidelityfx_upscaler_dx12.dll
    cp ${fsrDll "framegeneration" "sha256-5oQyUvWLA0Gg2A9qILwNhAZD7pW8SMIsrAh0U0RXe7Y="} $out/amd_fidelityfx_framegeneration_dx12.dll
  '';

  # The same cross-build settings as VIctory-xmem's build.sh, reusing its sysroot
  build = pkgs.writeShellScript "larp-build" ''
    set -euo pipefail
    sdk=$HOME/VIctory-xmem/deps/msvc
    cd ${repo}
    export CARGO_BUILD_TARGET=x86_64-pc-windows-msvc
    export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_LINKER=lld-link
    export CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="-C target-cpu=x86-64-v3 -Clink-arg=/winsysroot:$sdk"
    export CC_x86_64_pc_windows_msvc=clang-cl CXX_x86_64_pc_windows_msvc=clang-cl AR_x86_64_pc_windows_msvc=llvm-lib
    export CFLAGS_x86_64_pc_windows_msvc="--target=x86_64-pc-windows-msvc -Wno-unused-command-line-argument -fuse-ld=lld-link -winsysroot $sdk"
    export CXXFLAGS_x86_64_pc_windows_msvc="$CFLAGS_x86_64_pc_windows_msvc"
    export DXC=/usr/sbin/dxc
    # The checkout pins its toolchain (rust-toolchain.toml)
    rustup show active-toolchain > /dev/null 2>&1 || rustup toolchain install
    cargo build --release -p larp
  '';

  gta6-larp = pkgs.writeShellApplication {
    name = "gta6-larp";
    runtimeInputs = [
      config.programs.distrobox.package
      pkgs.git
      pkgs.udisks
      pkgs.util-linux
      pkgs.procps
      # Without it larp's scripts fall back to `nix develop` on their own flake
      pkgs.umu-launcher
    ];
    text = ''
      games="/run/media/$USER/${gamesUuid}"

      if pgrep -f 'larp\.exe' > /dev/null || pgrep -f 'victory\.exe run' > /dev/null; then
        echo "GTA VI is already running." >&2
        exit 1
      fi

      # Right after the drive appears udisks may not know it yet
      for _ in $(seq 10); do
        mountpoint -q "$games" && break
        udisksctl mount -b /dev/disk/by-uuid/${gamesUuid} || sleep 1
      done

      update=false
      if [ "''${1:-}" = --update ]; then
        update=true
        shift
      fi

      if [ ! -d ${repo} ]; then
        git clone https://github.com/gamingwithhomie/larp.git ${repo}
        update=true
      fi

      if $update || [ ! -f ${exe} ]; then
        git -C ${repo} fetch --tags origin
        # main lacks the Linux fixes; the releases for Linux are tagged *-linux
        tag=$(git -C ${repo} tag --list 'v*-linux*' --sort=-v:refname | head -n 1)
        echo "Building larp $tag..."
        git -C ${repo} checkout --quiet "$tag"
        # A drive mounted after the box started stays invisible inside it
        # until the box restarts
        if ! distrobox enter ${box} -- test -d ${gtaDir}; then
          distrobox stop --yes ${box}
        fi
        distrobox enter ${box} -- ${build}
      fi

      # larp only renders on the AMD card here (linux.env filters for it)
      amd=false
      for card in /sys/class/drm/card*/device/vendor; do
        if [ "$(cat "$card" 2>/dev/null)" = 0x1002 ]; then amd=true; fi
      done
      if ! $amd; then
        echo "The eGPU is not connected." >&2
        exit 1
      fi

      # Without the native d3dcompiler ray tracing stays off, which this CPU
      # cannot afford anyway. FSR comes from the Nix store (linux.env)
      if [ ! -d ${gtaDir}/larp-data/pfx ]; then
        ${repo}/linux/setup.sh --skip-d3dcompiler --skip-fsr
      fi

      # Series S: this laptop's CPU is the limit, and the smaller console
      # profile ran faster under VIctory-xmem too
      # Everything after -- goes to larp.exe; run.sh would take --console's
      # value for the game's path
      exec ${repo}/linux/run.sh "$@" -- --console series-s
    '';
  };
in {
  home.packages = [gta6-larp];

  # Read by larp's linux/*.sh
  xdg.configFile."larp/linux.env".text = ''
    # Everything larp writes lives on the games drive, next to the game
    LARP_HOME="${gtaDir}/larp-data"
    LARP_GAME_EXE="${gtaDir}/GTA6.Xbox.v1.0.2.1-CYBERLEEK/game_scarlett_master.exe"
    PROTONPATH="${proton}"
    LARP_LINUX_FSR_DIR="${fsr}"
    LARP_LINUX_GPU="amd"
    # The Intel iGPU is visible too: render on the eGPU
    VKD3D_FILTER_DEVICE_NAME="AMD"
    DXVK_FILTER_DEVICE_NAME="AMD"
  '';

  xdg.desktopEntries.gta6-larp = {
    name = "GTA VI (larp)";
    exec = "${gta6-larp}/bin/gta6-larp";
    icon = "applications-games";
    categories = ["Game"];
    comment = "GTA VI (Xbox Series build) through larp under Proton on the eGPU";
  };
}
