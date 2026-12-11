import os
import sys

from gi.repository import Gio, GLib

NAUTILUS = sys.argv[1]

INTROSPECTION = """
<node>
  <interface name="org.freedesktop.FileManager1">
    <method name="ShowFolders">
      <arg type="as" direction="in"/><arg type="s" direction="in"/>
    </method>
    <method name="ShowItems">
      <arg type="as" direction="in"/><arg type="s" direction="in"/>
    </method>
    <method name="ShowItemProperties">
      <arg type="as" direction="in"/><arg type="s" direction="in"/>
    </method>
  </interface>
</node>
"""


def on_call(_conn, _sender, _path, _iface, method, params, invocation):
    uris, startup_id = params.unpack()
    # reply before Nautilus starts: the caller is usually xdg-desktop-portal,
    # which blocks until the reply while Nautilus waits on the portal at startup
    invocation.return_value(None)
    if not uris:
        return
    mode = "--new-window" if method == "ShowFolders" else "--select"
    env = dict(os.environ)
    if startup_id:
        env["XDG_ACTIVATION_TOKEN"] = startup_id
    GLib.spawn_async(
        [NAUTILUS, mode, *uris],
        [f"{k}={v}" for k, v in env.items()],
        flags=GLib.SpawnFlags.DEFAULT,
    )


def on_bus(conn, _name):
    node = Gio.DBusNodeInfo.new_for_xml(INTROSPECTION)
    conn.register_object("/org/freedesktop/FileManager1", node.interfaces[0], on_call)


Gio.bus_own_name(
    Gio.BusType.SESSION,
    "org.freedesktop.FileManager1",
    Gio.BusNameOwnerFlags.ALLOW_REPLACEMENT,
    on_bus,
    None,
    lambda *_: loop.quit(),
)
loop = GLib.MainLoop()
loop.run()
