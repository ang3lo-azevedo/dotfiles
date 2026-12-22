#!/usr/bin/env bash
# shellcheck disable=SC2154 # $out comes from the Nix builder
unpack() {
	mkdir -p "$2"
	tar -xzf "$1" --strip-components=1 -C "$2"
}
unpack "$SHADERC" "$out"
unpack "$GLSLANG" "$out/third_party/glslang"
unpack "$SPIRV_TOOLS" "$out/third_party/spirv-tools"
unpack "$SPIRV_HEADERS" "$out/third_party/spirv-headers"
