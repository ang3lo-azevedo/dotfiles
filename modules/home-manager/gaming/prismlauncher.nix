{
  config,
  lib,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [prismlauncher];

  # Keep prismlauncher.cfg writable so Prism can still save UI changes.
  home.activation.prismGamemode = lib.hm.dag.entryAfter ["writeBoundary"] ''
    conf="${config.xdg.dataHome}/PrismLauncher/prismlauncher.cfg"
    run mkdir -p "$(dirname "$conf")"
    if [ ! -e "$conf" ]; then
      printf '[General]\nEnableFeralGamemode=true\n' > "$conf"
    elif ${pkgs.gnugrep}/bin/grep -q '^EnableFeralGamemode=' "$conf"; then
      ${pkgs.gnused}/bin/sed -i 's/^EnableFeralGamemode=.*/EnableFeralGamemode=true/' "$conf"
    elif ${pkgs.gnugrep}/bin/grep -q '^\[General\]' "$conf"; then
      ${pkgs.gnused}/bin/sed -i '/^\[General\]/a EnableFeralGamemode=true' "$conf"
    else
      printf '\n[General]\nEnableFeralGamemode=true\n' >> "$conf"
    fi
  '';
}
