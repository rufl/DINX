# Redbean

Redbean is a Zig backend (`redbeanctl`) with a Qt6/Quickshell panel and launcher (`redbean`). It is the default DINX River/KWM session shell; PCManFM-Qt owns the desktop and Zenkai provides an additional launcher.

Build in this directory with `zig build -Doptimize=ReleaseSafe`. Install with `makepkg -si` on a system providing Quickshell, Qt6 Wayland, and GLib/GIO. Launch `redbean` inside a River Wayland session. The launcher loads `/usr/share/redbean/shell.qml`; for development, run `quickshell -p qml/shell.qml` with `redbeanctl` on `PATH` or installed at `/usr/bin/redbeanctl`.

`redbeanctl snapshot [query] [category] [limit]` returns application, settings and file results as JSON; `status` returns clock, workspace and audio state. `action <id> [argument]`, `mode windows|flow`, and `pin <desktop-id>` perform bounded actions. Mode and pinned desktop IDs persist in `$XDG_CONFIG_HOME/dinx/redbean.json` (default `~/.config/dinx/redbean.json`). Panel placement follows `bar` in the adjacent `appearance.json` (`top` or `bottom`). Desktop entry launching uses GIO, not a shell command.

This package has no GTK4 dependency or GTK UI. Other DINX applications, including the first-run wizard, still use GTK4.
