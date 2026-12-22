# shellcheck shell=bash disable=SC2154 # $out comes from the Nix builder

rm -f "$out/bin/zeditor"
makeWrapper "$ZEDITOR" "$out/bin/zeditor" \
	--run ". $KEY_LOADER" \
	--set-default LLAMA_CPP_API_KEY local
