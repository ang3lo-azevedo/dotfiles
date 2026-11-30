{
  config,
  lib,
  pkgs,
  ...
}: let
  vmDir = "${config.home.homeDirectory}/vms";

  mkVmConf = name: extra: ''
    #!${pkgs.quickemu}/bin/quickemu --vm
    disk_img="${vmDir}/${name}/disk.qcow2"
    ${extra}
  '';

  vms = {};
in {
  home.packages = [pkgs.quickemu];

  home.file =
    lib.mapAttrs' (
      name: extra:
        lib.nameValuePair "vms/${name}.conf" {
          text = mkVmConf name extra;
          executable = true;
        }
    )
    vms;
}
