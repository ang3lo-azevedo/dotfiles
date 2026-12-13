{
  pkgs,
  lib,
  ...
}: let
  pkg = pkgs.autenticacao-gov-pt-bin;
  pkcs11Lib = "${pkg}/app/lib/libpteidpkcs11.so";
in {
  home = {
    packages = [pkg];

    # The bundled Qt can't load the session qt5ct theme, so it uses Qt's slow
    # built-in file dialog. Forcing the xdg portal theme routes file picks
    # through termfilechooser (yazi) instead. home.file, not xdg.desktopEntries,
    # because xdg.enable is off here.
    file.".local/share/applications/autenticacao-gov-pt-bin.desktop".text = ''
      [Desktop Entry]
      Categories=Office
      Comment=Middleware for Electronic Identification in Portugal
      Exec=env QT_QPA_PLATFORMTHEME=xdgdesktopportal autenticacao-gov-pt-bin
      GenericName=Portuguese eID Data
      Icon=pt.gov.autenticacao
      Name=Autenticação.gov
      StartupNotify=true
      Terminal=false
      Type=Application
      Version=1.5
    '';

    activation.autenticacaoPkcs11 = lib.hm.dag.entryAfter ["writeBoundary"] ''
      profile="$HOME/.config/zen/ang3lo"
      if [ -d "$profile" ]; then
        ${pkgs.nssTools}/bin/modutil -dbdir "sql:$profile" \
          -add "Autenticacao.Gov PT" \
          -libfile "${pkcs11Lib}" \
          -force 2>/dev/null || true
      fi
    '';
  };
}
