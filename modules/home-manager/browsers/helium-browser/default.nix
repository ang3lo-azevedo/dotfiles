{
  pkgs,
  lib,
  inputs,
  config,
  ...
}: {
  imports = [
    inputs.helium-browser.homeModules.default
  ];

  programs.helium = {
    enable = true;

    package =
      inputs.helium-browser.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs
      (old: {
        preferLocalBuild = true;
        requiredSystemFeatures = (old.requiredSystemFeatures or []) ++ ["local"];
        # Replace bundled unpatched libvulkan.so.1 (searches FHS /usr/share instead of
        # /run/opengl-driver/share) and expose libpci.so.3 so Chromium identifies the
        # GPU PCI IDs instead of falling back to 0x0000 and blocking WebGPU interop.
        postInstall =
          (old.postInstall or "")
          + ''
            ln -sf ${lib.getLib pkgs.vulkan-loader}/lib/libvulkan.so.1 $out/opt/helium/libvulkan.so.1
            patchelf --add-rpath ${lib.getLib pkgs.pciutils}/lib $out/opt/helium/helium
          '';
        preFixup =
          (old.preFixup or "")
          + ''
            gappsWrapperArgs+=(
              --prefix LD_LIBRARY_PATH : "${lib.getLib pkgs.pciutils}/lib"
            )
          '';
      });

    flags = import ../chromium-flags.nix {
      inherit pkgs config lib;
      excludeIds = ["cjpalhdlnbpafiamejdnhcphjbkeiagm"];
    };
  };
}
