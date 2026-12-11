{
  lib,
  pkgs,
  ...
}: {
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
      vhostUserPackages = with pkgs; [virtiofsd];
    };
  };

  # socket activated on first connection and gone after 120s idle (--timeout),
  # instead of starting at boot. libvirt-guests follows it so guests are still
  # shut down cleanly with the host
  systemd.services = {
    libvirtd.wantedBy = lib.mkForce [];
    libvirt-guests.wantedBy = lib.mkForce ["libvirtd.service"];
  };

  programs.virt-manager.enable = true;

  virtualisation.spiceUSBRedirection.enable = true;

  users.users.ang3lo.extraGroups = ["libvirtd" "kvm"];

  environment.systemPackages = with pkgs; [
    dnsmasq
    pciutils
  ];
}
