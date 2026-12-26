# Temporary build fixes for nixpkgs packages until they land upstream
_: prev: {
  # FIXME: drop once nixpkgs updates platformio-core or fixes its marshmallow 3.26.1 pin.
  # nixpkgs bumped flit-core to 4.2.0 while marshmallow 3.26.1 requires flit_core<4.
  # platformio-core replaces packageOverrides internally, so wrap its python3.override.
  platformio-core = prev.platformio-core.override {
    python3 =
      prev.python3
      // {
        override = args:
          prev.python3.override (
            args
            // {
              packageOverrides =
                prev.lib.composeExtensions
                (args.packageOverrides or (_: _: {}))
                (_pyFinal: pyPrev: {
                  marshmallow = pyPrev.marshmallow.overridePythonAttrs (old: {
                    postPatch =
                      (old.postPatch or "")
                      + ''
                        substituteInPlace pyproject.toml --replace-fail 'flit_core<4' 'flit_core'
                      '';
                  });
                });
            }
          );
      };
  };

  # FIXME: drop once nixpkgs updates ladybird for Cargo's run/root-output build-script layout
  ladybird = prev.ladybird.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace Meta/CMake/sync_rust_ffi_header.cmake \
          --replace-fail \
          'file(GLOB root_output_files "''${CARGO_BUILD_SCRIPT_DIR}/''${CRATE_NAME}-*/root-output")' \
          'file(GLOB root_output_files "''${CARGO_BUILD_SCRIPT_DIR}/''${CRATE_NAME}-*/root-output" "''${CARGO_BUILD_SCRIPT_DIR}/''${CRATE_NAME}/*/run/root-output" "''${CARGO_BUILD_SCRIPT_DIR}/''${CRATE_NAME}-*/run/root-output")'
      '';
  });

  # FIXME: drop once nixpkgs passes GGML_VULKAN_SHADERC_SOURCE_DIR to llama-cpp 1.2.0.
  # whisper-cpp-vulkan calls llama-cpp.override internally, so wrap override to keep the flag.
  whisper-cpp-vulkan = let
    shadercArchives = prev.lib.mapAttrs (_: prev.fetchurl) {
      shaderc = {
        url = "https://codeload.github.com/google/shaderc/tar.gz/b64fd42c4a2a9d501c47aca5d3571f7673a5e9cc";
        sha256 = "b0f73c2f50df5f24e78fae6d04f1e95131c65ea3ea13fd8998a317a5d632a51f";
      };
      glslang = {
        url = "https://codeload.github.com/KhronosGroup/glslang/tar.gz/e1b562a8bed273a02f30b59b66a5d499793cede5";
        sha256 = "907174a24713c6202c146f164bf81783f1fbc79c8cb821a30f18f159eb980312";
      };
      spirv-tools = {
        url = "https://codeload.github.com/KhronosGroup/SPIRV-Tools/tar.gz/ef96ed763b43b59b33b31b362f09a02b729fa1c9";
        sha256 = "82c62146083fd558735a3171cf97cfc47903ca7d368482e87f94bd44883c0f00";
      };
      spirv-headers = {
        url = "https://codeload.github.com/KhronosGroup/SPIRV-Headers/tar.gz/04fd3caa1e8267e4d95c806cad901181728e1006";
        sha256 = "392f4801409aad9c4f1b77745f179952fd6264e4c8bd0fc1bc45dfa6807bf6d0";
      };
    };
    shadercSources = prev.runCommand "ggml-vulkan-shaderc-sources" {
      SHADERC = shadercArchives.shaderc;
      GLSLANG = shadercArchives.glslang;
      SPIRV_TOOLS = shadercArchives.spirv-tools;
      SPIRV_HEADERS = shadercArchives.spirv-headers;
    } (builtins.readFile ../modules/system/services/llama-cpp/scripts/shaderc-sources.sh);
    llamaCppVulkan = prev.llama-cpp-vulkan.overrideAttrs (old: {
      cmakeFlags = old.cmakeFlags ++ [(prev.lib.cmakeFeature "GGML_VULKAN_SHADERC_SOURCE_DIR" "${shadercSources}")];
    });
  in
    prev.whisper-cpp-vulkan.override {
      llama-cpp = llamaCppVulkan // {override = _: llamaCppVulkan;};
    };

  # FIXME: drop once nixpkgs updates gnustep-base for Clang 23's stricter
  # -fconstant-string-class probe and __block-on-ivar error
  gnustep-base = prev.gnustep-base.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace Headers/Foundation/NSBackgroundActivityScheduler.h \
          --replace-fail 'BLOCK_SCOPE GSScheduledBlock _block;' 'GSScheduledBlock _block;'
      '';
    env =
      (old.env or {})
      // {
        NIX_CFLAGS_COMPILE = "${old.env.NIX_CFLAGS_COMPILE or ""} -Wno-error=incompatible-pointer-types";
      };
  });
}
