{
  config,
  lib,
  pkgs,
  ...
}: {
  home.packages = with pkgs; [
    lutris
  ];

  # Keep system.yml writable so Lutris can still save UI changes.
  home.activation.lutrisGamemode = lib.hm.dag.entryAfter ["writeBoundary"] ''
    conf="${config.xdg.configHome}/lutris/system.yml"
    run mkdir -p "$(dirname "$conf")"
    if [ ! -e "$conf" ]; then
      printf 'system:\n  gamemode: true\n' > "$conf"
    elif ${pkgs.gnugrep}/bin/grep -q '^  gamemode:' "$conf"; then
      ${pkgs.gnused}/bin/sed -i 's/^  gamemode:.*/  gamemode: true/' "$conf"
    elif ${pkgs.gnugrep}/bin/grep -q '^system:' "$conf"; then
      ${pkgs.gnused}/bin/sed -i '/^system:/a\  gamemode: true' "$conf"
    else
      printf '\nsystem:\n  gamemode: true\n' >> "$conf"
    fi
  '';
}
