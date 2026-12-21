{
  pkgs,
  lib,
  ...
}: let
  pyEnv = pkgs.python3.withPackages (ps: [ps.evdev]);

  # Zed and other GPUI/Wayland apps never bind wl_touch, so the compositor drops
  # every tap. While a listed app is focused this reads the touchscreen and gives
  # it phone-style touch: a tap clicks, a one-finger drag scrolls, and selecting
  # text needs a long-press first and then a drag. Two fingers also scroll.
  # Touch-native apps are untouched because emulation stays off for them.
  bridge = pkgs.writeScript "touch-to-pointer.py" ''
    #!${pyEnv.interpreter}
    import json
    import os
    import select
    import subprocess
    import threading
    import time
    from math import hypot

    from evdev import AbsInfo, InputDevice, UInput, ecodes as e

    NIRI = "${pkgs.niri}/bin/niri"
    NO_TOUCH = set(a for a in os.environ.get("TOUCH_EMU_APPS", "dev.zed.Zed").split(",") if a)
    ABS_MAX = 65535
    SCROLL_DIR = 1        # flip to -1 for traditional (non-natural) scrolling
    HR_PER_PX = 3.0       # high-res wheel units per logical pixel of finger travel
    LONGPRESS_S = 0.45    # hold this long without moving to start selecting text
    MOVE_PX = 12.0        # finger travel that commits a one-finger drag to scrolling

    touch = InputDevice(os.environ["TOUCH_DEV"])
    os.set_blocking(touch.fd, False)
    ax, ay = touch.absinfo(e.ABS_X), touch.absinfo(e.ABS_Y)

    pointer = UInput(
        {
            e.EV_KEY: [e.BTN_LEFT],
            e.EV_ABS: [
                (e.ABS_X, AbsInfo(0, 0, ABS_MAX, 0, 0, 0)),
                (e.ABS_Y, AbsInfo(0, 0, ABS_MAX, 0, 0, 0)),
            ],
        },
        name="touch-to-pointer",
    )
    # Wheel axes live on their own relative device so libinput reads a plain
    # pointer, rather than an absolute device carrying REL events.
    scroll = UInput(
        {
            e.EV_KEY: [e.BTN_LEFT],
            e.EV_REL: [
                e.REL_X, e.REL_Y,
                e.REL_WHEEL, e.REL_WHEEL_HI_RES,
                e.REL_HWHEEL, e.REL_HWHEEL_HI_RES,
            ],
        },
        name="touch-to-scroll",
    )

    state = {"emulate": False}

    def focus_watcher():
        while True:
            try:
                proc = subprocess.Popen(
                    [NIRI, "msg", "-j", "event-stream"],
                    stdout=subprocess.PIPE, text=True,
                )
                windows, focused = {}, None
                for line in proc.stdout:
                    try:
                        ev = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    if "WindowsChanged" in ev:
                        ws = ev["WindowsChanged"]["windows"]
                        windows = {w["id"]: w.get("app_id") for w in ws}
                        focused = next((w["id"] for w in ws if w.get("is_focused")), focused)
                    elif "WindowOpenedOrChanged" in ev:
                        w = ev["WindowOpenedOrChanged"]["window"]
                        windows[w["id"]] = w.get("app_id")
                        if w.get("is_focused"):
                            focused = w["id"]
                    elif "WindowFocusChanged" in ev:
                        focused = ev["WindowFocusChanged"].get("id")
                    elif "WindowClosed" in ev:
                        windows.pop(ev["WindowClosed"]["id"], None)
                    else:
                        continue
                    state["emulate"] = windows.get(focused) in NO_TOUCH
            except Exception:
                pass
            state["emulate"] = False
            time.sleep(1)

    def geometry():
        # eDP panel rect and the full output bounding box, in niri logical pixels
        out = json.loads(subprocess.check_output([NIRI, "msg", "-j", "outputs"], text=True))
        rects = [o["logical"] for o in out.values() if o.get("logical")]
        edp = next(
            (o["logical"] for n, o in out.items() if n.startswith("eDP") and o.get("logical")),
            None,
        )
        if edp is None or not rects:
            return None
        min_x = min(r["x"] for r in rects)
        min_y = min(r["y"] for r in rects)
        max_x = max(r["x"] + r["width"] for r in rects)
        max_y = max(r["y"] + r["height"] for r in rects)
        return edp, min_x, min_y, max_x, max_y

    threading.Thread(target=focus_watcher, daemon=True).start()

    slots = set()
    cur_slot = 0
    cx, cy = 0, 0
    geo = None
    mode = "idle"        # idle | undecided | scroll | select
    sx, sy = 0, 0        # finger-down position
    t0 = 0.0
    prev_fingers = 0
    sc = {"lx": 0, "ly": 0, "av": 0.0, "ah": 0.0, "dv": 0.0, "dh": 0.0}

    def to_abs(px, py):
        edp, mnx, mny, mxx, mxy = geo
        gx = edp["x"] + (px - ax.min) / (ax.max - ax.min) * edp["width"]
        gy = edp["y"] + (py - ay.min) / (ay.max - ay.min) * edp["height"]
        ux = int(max(0, min(ABS_MAX, (gx - mnx) / (mxx - mnx) * ABS_MAX)))
        uy = int(max(0, min(ABS_MAX, (gy - mny) / (mxy - mny) * ABS_MAX)))
        return ux, uy

    def move_pointer(px, py):
        ux, uy = to_abs(px, py)
        pointer.write(e.EV_ABS, e.ABS_X, ux)
        pointer.write(e.EV_ABS, e.ABS_Y, uy)
        pointer.syn()

    def click(px, py):
        move_pointer(px, py)
        pointer.write(e.EV_KEY, e.BTN_LEFT, 1)
        pointer.syn()
        pointer.write(e.EV_KEY, e.BTN_LEFT, 0)
        pointer.syn()

    def scroll_begin(px, py):
        sc.update(lx=px, ly=py, av=0.0, ah=0.0, dv=0.0, dh=0.0)

    def scroll_step():
        if geo is None:
            return
        edp = geo[0]
        sc["av"] += (cy - sc["ly"]) / (ay.max - ay.min) * edp["height"] * SCROLL_DIR * HR_PER_PX
        sc["ah"] += (cx - sc["lx"]) / (ax.max - ax.min) * edp["width"] * SCROLL_DIR * HR_PER_PX
        sc["lx"], sc["ly"] = cx, cy
        vh, hh = int(sc["av"]), int(sc["ah"])
        sc["av"] -= vh
        sc["ah"] -= hh
        if vh:
            scroll.write(e.EV_REL, e.REL_WHEEL_HI_RES, vh)
        if hh:
            scroll.write(e.EV_REL, e.REL_HWHEEL_HI_RES, hh)
        sc["dv"] += vh
        sc["dh"] += hh
        while sc["dv"] >= 120:
            scroll.write(e.EV_REL, e.REL_WHEEL, 1)
            sc["dv"] -= 120
        while sc["dv"] <= -120:
            scroll.write(e.EV_REL, e.REL_WHEEL, -1)
            sc["dv"] += 120
        while sc["dh"] >= 120:
            scroll.write(e.EV_REL, e.REL_HWHEEL, 1)
            sc["dh"] -= 120
        while sc["dh"] <= -120:
            scroll.write(e.EV_REL, e.REL_HWHEEL, -1)
            sc["dh"] += 120
        if vh or hh:
            scroll.syn()

    def release():
        pointer.write(e.EV_KEY, e.BTN_LEFT, 0)
        pointer.syn()

    while True:
        timeout = None
        if mode == "undecided":
            timeout = max(0.0, LONGPRESS_S - (time.monotonic() - t0))
        try:
            readable, _, _ = select.select([touch.fd], [], [], timeout)
        except InterruptedError:
            continue

        events = []
        if readable:
            try:
                events = list(touch.read())
            except BlockingIOError:
                events = []

        for ev in events:
            if ev.type == e.EV_ABS:
                if ev.code == e.ABS_MT_SLOT:
                    cur_slot = ev.value
                elif ev.code == e.ABS_MT_TRACKING_ID:
                    if ev.value == -1:
                        slots.discard(cur_slot)
                    else:
                        slots.add(cur_slot)
                elif ev.code == e.ABS_X:
                    cx = ev.value
                elif ev.code == e.ABS_Y:
                    cy = ev.value
            elif ev.type == e.EV_SYN and ev.code == e.SYN_REPORT:
                fingers = len(slots)
                if not state["emulate"]:
                    if mode == "select":
                        release()
                    mode = "idle"
                    geo = None
                    prev_fingers = fingers
                    continue
                if fingers != prev_fingers and mode == "scroll":
                    sc["lx"], sc["ly"] = cx, cy
                if fingers == 0:
                    if mode == "select":
                        release()
                    elif mode == "undecided" and geo:
                        click(sx, sy)
                    mode = "idle"
                    geo = None
                elif fingers == 1:
                    if mode == "idle":
                        mode = "undecided"
                        sx, sy = cx, cy
                        t0 = time.monotonic()
                        if geo is None:
                            geo = geometry()
                    elif mode == "undecided" and geo:
                        dxp = (cx - sx) / (ax.max - ax.min) * geo[0]["width"]
                        dyp = (cy - sy) / (ay.max - ay.min) * geo[0]["height"]
                        if hypot(dxp, dyp) > MOVE_PX:
                            mode = "scroll"
                            scroll_begin(sx, sy)
                    if mode == "scroll":
                        scroll_step()
                    elif mode == "select" and geo:
                        move_pointer(cx, cy)
                else:
                    if mode == "select":
                        release()
                    if geo is None:
                        geo = geometry()
                    if mode != "scroll":
                        mode = "scroll"
                        scroll_begin(cx, cy)
                    else:
                        scroll_step()
                prev_fingers = fingers

        if mode == "undecided" and (time.monotonic() - t0) >= LONGPRESS_S:
            if geo is None:
                geo = geometry()
            if geo:
                move_pointer(sx, sy)
                pointer.write(e.EV_KEY, e.BTN_LEFT, 1)
                pointer.syn()
            mode = "select"
  '';

  starter = pkgs.writeShellApplication {
    name = "touch-to-pointer";
    runtimeInputs = [pkgs.gnugrep pkgs.coreutils];
    text = ''
      event=$(grep -E 'Name=".*(Touchscreen|GXTP7936).*"' -A 4 /proc/bus/input/devices \
        | grep -o 'event[0-9]*' | head -1)
      if [ -z "$event" ]; then
        echo "touch-to-pointer: touchscreen not found" >&2
        exit 1
      fi
      export TOUCH_DEV="/dev/input/$event"
      exec ${bridge}
    '';
  };
in {
  systemd.user.services.touch-to-pointer = {
    Unit = {
      Description = "Phone-style touch (tap, drag-scroll, long-press select) for apps that ignore wl_touch";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
    };

    Service = {
      # Comma-separated app-ids that lack touch support, so taps become clicks there
      Environment = ["TOUCH_EMU_APPS=dev.zed.Zed"];
      ExecStart = lib.getExe starter;
      Restart = "always";
      RestartSec = "3";
    };

    Install.WantedBy = ["graphical-session.target"];
  };
}
