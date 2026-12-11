{pkgs, ...}: let
  # niri renders on the eGPU if it's there at login. Off: no fps gain in GTA VI
  # and the eGPU can then only be detached after logging out
  renderOnEgpu = false;

  egpu-disconnect = pkgs.writeShellApplication {
    name = "egpu-disconnect";
    runtimeInputs = [pkgs.psmisc pkgs.procps];
    text = ''
      # AMD devices (vendor 1002): on this laptop only the eGPU has any.
      # Deepest first, so the card goes before the bridges it sits behind
      gpu_devices() {
        local dev
        for dev in /sys/bus/pci/devices/*; do
          if [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x1002" ]; then echo "$dev"; fi
        done | sort -r
      }

      mapfile -t devices < <(gpu_devices)
      if [ "''${#devices[@]}" -eq 0 ]; then
        echo "No eGPU found." >&2
        exit 1
      fi

      # After the Thunderbolt link drops by itself the devices stay registered,
      # and the sysfs vendor file still reports what it read at probe time, but
      # the config space reads all ones. Unbinding a device in that state never
      # returns, and the process cannot be killed
      gone=()
      for dev in "''${devices[@]}"; do
        if [ "$(od -An -tx2 -N2 "$dev/config" 2>/dev/null | tr -d ' ')" = ffff ]; then
          gone+=("$(basename "$dev")")
        fi
      done
      if [ "''${#gone[@]}" -gt 0 ]; then
        echo "The eGPU is already off the bus (''${gone[*]}): the Thunderbolt link dropped." >&2
        echo "There is nothing left to disconnect safely, and unbinding it now would hang." >&2
        echo "The cable can be unplugged. Reboot to clear the stale devices from the kernel and niri." >&2
        exit 1
      fi

      if [ "$(id -u)" -ne 0 ]; then
        # niri can't drop its render device
        if [ -s "/run/user/$(id -u)/niri-egpu-render.kdl" ] && pgrep -u "$(id -u)" -x niri > /dev/null; then
          echo "niri has been rendering on the eGPU since this session started," >&2
          echo "and cannot let go of it while it runs. Do NOT unplug the cable." >&2
          echo "Log out, switch to a text console (Ctrl+Alt+F2), log in there and" >&2
          echo "run egpu-disconnect again." >&2
          exit 1
        fi

        # same path as the include in the niri config
        ignore_file="/run/user/$(id -u)/niri-egpu-ignore.kdl"

        # niri doesn't turn outputs back on by itself
        turned_off=()
        turn_back_on() {
          local output
          # let niri pick the card back up
          sleep 2
          for output in "''${turned_off[@]}"; do
            echo "Turning $output back on..."
            niri msg output "$output" on || true
          done
        }

        # The card must not be driving a screen when it is detached, and only
        # the session can tell the compositor to let go of its outputs
        if [ -n "''${NIRI_SOCKET:-}" ]; then
          for dev in "''${devices[@]}"; do
            for connector in "$dev"/drm/card*/card*-*; do
              [ "$(cat "$connector/status" 2>/dev/null)" = connected ] || continue
              output=$(basename "$connector")
              output=''${output#card*-}
              echo "Turning off $output..."
              niri msg output "$output" off
              turned_off+=("$output")
            done
          done
          sleep 2

          # niri keeps a renderer on every GPU and crashes if one vanishes,
          # so make it ignore the card first
          nodes=()
          for dev in "''${devices[@]}"; do
            for node in "$dev"/drm/card* "$dev"/drm/renderD*; do
              if [ -e "$node" ]; then nodes+=("/dev/dri/$(basename "$node")"); fi
            done
          done
          if [ "''${#nodes[@]}" -gt 0 ]; then
            {
              echo "debug {"
              for node in "''${nodes[@]}"; do
                case "$node" in
                  */renderD*) echo "    ignore-drm-device \"$node\"" ;;
                esac
              done
              echo "}"
            } > "$ignore_file"

            echo "Asking niri to release the eGPU..."
            released=false
            for _ in $(seq 50); do
              niri_holds=false
              for pid in $(fuser "''${nodes[@]}" 2>/dev/null); do
                if [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = niri ]; then niri_holds=true; fi
              done
              if ! $niri_holds; then
                released=true
                break
              fi
              sleep 0.1
            done
            if ! $released; then
              : > "$ignore_file"
              echo "niri did not let go of the eGPU, so it was not detached." >&2
              echo "Do NOT unplug the cable." >&2
              turn_back_on
              exit 1
            fi
          fi
        fi

        # wluma keeps the monitors' DDC buses open, and the driver unbind
        # waits in i2c_del_adapter until every handle on them is closed
        wluma_was_active=false
        if systemctl --user is-active --quiet wluma.service; then
          wluma_was_active=true
          echo "Stopping wluma..."
          systemctl --user stop wluma.service
        fi

        status=0
        sudo "$0" || status=$?

        # clear it even on failure so niri takes the card back
        : > "$ignore_file"
        if [ "$status" -ne 0 ]; then turn_back_on; fi

        # Restarted even on failure: it only finds the screens still connected
        if $wluma_was_active; then
          systemctl --user start wluma.service
        fi
        exit "$status"
      fi

      echo "Safely disconnecting eGPU..."

      # LACT holds the render node open for its sensors
      if systemctl is-active --quiet lactd.service; then
        echo "Stopping LACT..."
        systemctl stop lactd.service
        trap 'echo "Starting LACT again..."; systemctl start lactd.service' EXIT
      fi

      # Unbinding with a DDC bus still open blocks forever, and the cable then
      # gets pulled from a half-removed device
      held=false
      for dev in "''${devices[@]}"; do
        for bus in "$dev"/i2c-* "$dev"/drm/card*/card*-*/i2c-*; do
          [ -e "$bus" ] || continue
          node="/dev/$(basename "$bus")"
          if holders=$(fuser "$node" 2>/dev/null) && [ -n "$holders" ]; then
            for pid in $holders; do
              echo "$node is held by $pid: $(tr '\0' ' ' < "/proc/$pid/cmdline" | cut -c1-100)" >&2
            done
            held=true
          fi
        done
      done

      # anything still holding the card makes it come back as card2/DP-4
      # and breaks the monitor layout
      for dev in "''${devices[@]}"; do
        for node in "$dev"/drm/card* "$dev"/drm/renderD*; do
          [ -e "$node" ] || continue
          node="/dev/dri/$(basename "$node")"
          if holders=$(fuser "$node" 2>/dev/null) && [ -n "$holders" ]; then
            for pid in $holders; do
              echo "$node is held by $pid: $(tr '\0' ' ' < "/proc/$pid/cmdline" | cut -c1-100)" >&2
            done
            held=true
          fi
        done
      done
      if $held; then
        echo "Close those programs first: do NOT unplug the cable." >&2
        exit 1
      fi

      for dev in "''${devices[@]}"; do
        # Already gone along with a device removed before it
        [ -e "$dev" ] || continue
        name=$(basename "$dev")
        if [ -e "$dev/driver" ]; then
          echo "Unbinding device $name from driver $(basename "$(readlink -f "$dev/driver")")..."
          echo "$name" > "$dev/driver/unbind"
          if [ -e "$dev/driver" ]; then
            echo "Device $name is still bound: do NOT unplug the cable." >&2
            exit 1
          fi
        fi
        echo "Removing device $name from PCI bus..."
        echo 1 > "$dev/remove"
        if [ -e "$dev" ]; then
          echo "Device $name is still on the PCI bus: do NOT unplug the cable." >&2
          exit 1
        fi
      done

      echo "Done. It is now safe to unplug the Thunderbolt cable."
    '';
  };

  # niri only reads render-drm-device at startup, so pick it before niri starts.
  # Never fails, niri must always start
  niri-egpu-render = pkgs.writeShellScript "niri-egpu-render" ''
    out=$1
    : > "$out"

    gpu=""
    for dev in /sys/bus/pci/devices/*; do
      if [ "$(cat "$dev/vendor")" = 0x1002 ]; then
        case "$(cat "$dev/class")" in 0x03*) gpu=$dev ;; esac
      fi
    done
    [ -n "$gpu" ] || exit 0
    # stale device after the link dropped
    [ "$(od -An -tx2 -N2 "$gpu/config" 2>/dev/null | tr -d ' ')" != ffff ] || exit 0

    # egpu-rebar may still be resizing/binding it
    for _ in $(seq 60); do
      for node in "$gpu"/drm/renderD*; do
        if [ -e "$node" ]; then
          printf 'debug {\n    render-drm-device "/dev/dri/%s"\n}\n' "$(basename "$node")" > "$out"
          exit 0
        fi
      done
      sleep 0.5
    done
    exit 0
  '';
in {
  environment.systemPackages = [egpu-disconnect];

  # empty it when off, /run/user can outlive a logout
  systemd.user.services.niri.serviceConfig.ExecStartPre =
    if renderOnEgpu
    then ["-${niri-egpu-render} %t/niri-egpu-render.kdl"]
    else ["-${pkgs.coreutils}/bin/truncate -s 0 %t/niri-egpu-render.kdl"];

  # niri warns on reload if the includes are missing
  systemd.user.tmpfiles.rules = [
    "f %t/niri-egpu-ignore.kdl 0644 - - -"
    "f %t/niri-egpu-render.kdl 0644 - - -"
  ];
}
