#!/usr/bin/env bash
set -euo pipefail

sunbird_dir="$1"
theme_css="$2"
themes_json="$3"
desktop_themes_json="$4"
jq_bin="$5"

themes_dir="$sunbird_dir/themes"
storage_dir="$sunbird_dir/storage"
mkdir -p "$themes_dir" "$storage_dir"

cp -f "$theme_css" "$themes_dir/.stylix.theme.css.tmp"
chmod 644 "$themes_dir/.stylix.theme.css.tmp"
mv -f "$themes_dir/.stylix.theme.css.tmp" "$themes_dir/stylix.theme.css"

cp -f "$themes_json" "$sunbird_dir/.themes.json.tmp"
chmod 644 "$sunbird_dir/.themes.json.tmp"
mv -f "$sunbird_dir/.themes.json.tmp" "$sunbird_dir/themes.json"

cp -f "$desktop_themes_json" "$storage_dir/.desktop-themes.json.tmp"
chmod 644 "$storage_dir/.desktop-themes.json.tmp"
mv -f "$storage_dir/.desktop-themes.json.tmp" "$storage_dir/desktop-themes.json"

plugins_json="$sunbird_dir/plugins.json"
if [ -f "$plugins_json" ]; then
	"$jq_bin" \
		'.enabled = ((.enabled // []) + ["desktop-themes"] | unique) | .disabled = ((.disabled // []) - ["desktop-themes"]) | .settings["desktop-themes"].theme = "file:stylix.theme.css"' \
		"$plugins_json" >"$sunbird_dir/.plugins.json.tmp"
	chmod 644 "$sunbird_dir/.plugins.json.tmp"
	mv -f "$sunbird_dir/.plugins.json.tmp" "$plugins_json"
else
	cat >"$plugins_json" <<EOF
{"disabled":[],"enabled":["desktop-themes"],"settings":{"desktop-themes":{"theme":"file:stylix.theme.css"}},"staff":false,"remote_shell":true}
EOF
fi
