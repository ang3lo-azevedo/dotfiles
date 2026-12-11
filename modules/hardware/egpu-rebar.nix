# Resize the eGPU's VRAM BAR (firmware leaves it at 256 MB, no ReBAR toggle).
# Only possible while no driver holds the card, so pci-stub grabs it first and
# the service hands it to amdgpu afterwards.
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
      # rescan doesn't move the new BAR
      echo 1 > /sys/bus/pci/rescan
      echo "restored ''${removed[*]}"
    }

    bind_amdgpu() {
      [ -L "$dev/driver" ] && return
      modprobe amdgpu
      echo "$bdf" > /sys/bus/pci/drivers/amdgpu/bind
      echo "handed $bdf to amdgpu with a $(bar_mb) MB BAR"
    }

    # probe may still be running on "add"
    for _ in $(seq 50); do [ -L "$dev/driver" ] && break; sleep 0.1; done
    drv=""
    [ -L "$dev/driver" ] && drv=$(basename "$(readlink "$dev/driver")")
    case "$drv" in
      pci-stub) echo "$bdf" > /sys/bus/pci/drivers/pci-stub/unbind ;;
      "") ;;
      *) echo "$bdf is already driven by $drv, leaving it"; exit 0 ;;
    esac

    # always end up on amdgpu
    trap 'restore_ports; bind_amdgpu' EXIT

    # the only 16 GB aligned slot is in the window reserved for the empty
    # TB downstream port, so drop empty bridges for the resize
    chain=()
    for comp in $(readlink -f "$dev" | tr '/' ' '); do
      case "$comp" in ????:??:??.?) chain+=("$comp") ;; esac
    done
    # chain[0] = root port, last = the card
    for (( i = 2; i < ''${#chain[@]} - 1; i++ )); do
      for sib in "/sys/bus/pci/devices/''${chain[i-1]}"/????:??:??.?; do
        [ -e "$sib" ] || continue
        name=$(basename "$sib")
        [ "$name" = "''${chain[i]}" ] && continue
        case "$(cat "$sib/class")" in 0x0604*) ;; *) continue ;; esac
        # no compgen in non-interactive bash
        kids=("$sib"/????:??:??.?)
        [ -e "''${kids[0]}" ] && continue
        if echo 1 > "$sib/remove"; then removed+=("$name"); fi
      done
    done
    [ "''${#removed[@]}" -eq 0 ] || echo "freed the address space of empty ports ''${removed[*]}"

    echo "BAR0 is $(bar_mb) MB"
    cap=$(( 0x$(cat "$dev/resource0_resize") ))
    # bit n = 2^n MB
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
    # pci-stub must claim the card before amdgpu (initrd list is sorted)
    extraModprobeConfig = ''
      softdep amdgpu pre: pci_stub
    '';
    kernelParams = [
      "pci_stub.ids=${vendor}:${device}"
      # keep the BAR egpu-rebar set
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
