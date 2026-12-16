# Layout of the DMG installer window, read by dmgbuild (https://github.com/dmgbuild/dmgbuild).
# scripts/package.sh passes the paths with -D app=… -D background=… -D icon=….
# Icon centres must match the arrow in scripts/make_dmg_background.swift.
import os.path

app = defines["app"]                      # noqa: F821 — provided by dmgbuild
app_name = os.path.basename(app)

format = "UDZO"
filesystem = "HFS+"
files = [app]
symlinks = {"Applications": "/Applications"}

# The disk's own icon in Finder and on the desktop.
icon = defines.get("icon")                # noqa: F821

background = defines["background"]        # noqa: F821
window_rect = ((200, 140), (660, 400))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False

icon_size = 128
text_size = 13
arrange_by = None
icon_locations = {
    app_name: (170, 186),
    "Applications": (490, 186),
}
