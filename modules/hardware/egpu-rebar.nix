# Give the eGPU a larger VRAM BAR. The firmware leaves it at 256 MB and has no
# ReBAR toggle. amdgpu only ever asks for a BAR as large as all of VRAM (16 GB)
# and falls back to 256 MB when that doesn't fit where the card sits.
#
# A BAR can only be resized while no driver holds the device, and the eGPU
# attaches after login, when niri may already drive monitors from it. So
# pci-stub claims the card first, the service resizes it while nothing uses it,
# then hands it to amdgpu.
{
  config,
  pkgs,
  ...
}: let
  vendor = "1002";
  device = "7590"; # RX 9060 XT (Navi 44)

  resize = pkgs.writeShellScript "egpu-rebar" ''
    set -u
    bdf=$1
    dev=/sys/bus/pci/devices/$bdf
    [ -e "$dev" ] || exit 0

    bar_mb() {
      local start end _
      read -r start end _ < "$dev/resource"
      echo $(( (end - start + 1) >> 20 ))
    }

    removed=()
    restore_ports() {
      [ "''${#removed[@]}" -gt 0 ] || return
      # A global rescan only adds what is missing and assigns what is
      # unassigned, so it leaves the card's new BAR where it is
      echo 1 > /sys/bus/pci/rescan
      echo "restored ''${removed[*]}"
    }

    bind_amdgpu() {
      [ -L "$dev/driver" ] && return
      modprobe amdgpu
      echo "$bdf" > /sys/bus/pci/drivers/amdgpu/bind
      echo "handed $bdf to amdgpu with a $(bar_mb) MB BAR"
    }

    # Started on "add" too, so wait for the probe that may still be running.
    for _ in $(seq 50); do [ -L "$dev/driver" ] && break; sleep 0.1; done
    drv=""
    [ -L "$dev/driver" ] && drv=$(basename "$(readlink "$dev/driver")")
    case "$drv" in
      pci-stub) echo "$bdf" > /sys/bus/pci/drivers/pci-stub/unbind ;;
      "") ;;
      *) echo "$bdf is already driven by $drv, leaving it"; exit 0 ;;
    esac

    # From here on the card must end up with amdgpu, whatever fails.
    trap 'restore_ports; bind_amdgpu' EXIT

    # A BAR must be aligned to its own size. The enclosure's empty Thunderbolt
    # downstream port gets about half of the Thunderbolt address window,
    # reserved for daisy-chained devices, and that half holds the only slot
    # where a 16 GB BAR can be aligned. So empty bridges beside the card's
    # branch, below the root port, are removed for the resize and rescanned
    # afterwards into whatever space is left.
    chain=()
    for comp in $(readlink -f "$dev" | tr '/' ' '); do
      case "$comp" in ????:??:??.?) chain+=("$comp") ;; esac
    done
    # chain[0] is the root port, whose siblings are the laptop's own ports,
    # and the last entry is the card itself.
    for (( i = 2; i < ''${#chain[@]} - 1; i++ )); do
      for sib in "/sys/bus/pci/devices/''${chain[i-1]}"/????:??:??.?; do
        [ -e "$sib" ] || continue
        name=$(basename "$sib")
        [ "$name" = "''${chain[i]}" ] && continue
        case "$(cat "$sib/class")" in 0x0604*) ;; *) continue ;; esac
        # Not compgen: the non-interactive bash systemd runs does not have it
        kids=("$sib"/????:??:??.?)
        [ -e "''${kids[0]}" ] && continue
        if echo 1 > "$sib/remove"; then removed+=("$name"); fi
      done
    done
    [ "''${#removed[@]}" -eq 0 ] || echo "freed the address space of empty ports ''${removed[*]}"

    echo "BAR0 is $(bar_mb) MB"
    cap=$(( 0x$(cat "$dev/resource0_resize") ))
    # Bit n of the capability mask means 2^n MB is supported.
    for bit in 14 13 12 11 10 9; do
      (( (cap >> bit) & 1 )) || continue
      if echo "$bit" > "$dev/resource0_resize" 2>/dev/null; then
        echo "resized BAR0 to $(( 1 << bit )) MB"
        break
      fi
      echo "a $(( 1 << bit )) MB BAR does not fit"
    done
  '';
in {
  boot = {
    initrd.kernelModules = ["pci_stub"];
    # pci-stub must register before amdgpu so it is first in line to claim the
    # card whenever it appears. The initrd module list is sorted, which would
    # put amdgpu first, so order them with a softdep instead.
    extraModprobeConfig = ''
      softdep amdgpu pre: pci_stub
    '';
    kernelParams = [
      "pci_stub.ids=${vendor}:${device}"
      # Keep the BAR the service set, instead of releasing it to retry 16 GB.
      "amdgpu.rebar=0"
    ];
  };

  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="pci", ATTR{vendor}=="0x${vendor}", ATTR{device}=="0x${device}", RUN+="${config.systemd.package}/bin/systemctl --no-block start egpu-rebar@%k.service"
  '';

  systemd.services."egpu-rebar@" = {
    description = "Resize the eGPU VRAM BAR and hand it to amdgpu (%I)";
    path = [pkgs.coreutils pkgs.kmod];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${resize} %I";
    };
  };
}
