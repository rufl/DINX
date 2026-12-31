# DINX Dock

Qt6/LayerShellQt launcher dock for RediWM. The compositor retains its native taskbar; the optional dock supplies shortcuts for the terminal, files and browser.

`~/.config/dinx/appearance.json` selects `"dock": "none"|"top"|"bottom"|"left"|"right"`, `"dock_auto_hide": true|false` and `"dock_reserve_space": true|false`. The default is disabled, auto-hide enabled and no reserved space. Top/bottom use a horizontal dock, left/right a vertical dock. Auto-hide contracts to a hoverable four-pixel strip; reserve-space retains the full exclusive zone even while hidden. Run `dinx-dockctl apply` in the active Wayland session to apply a hand-edited appearance file. `dinx-dockctl set-edge`, `set-auto-hide` and `set-reserve-space` update the same file and apply it immediately; the first-run wizard and subsequent RediWM logins invoke `apply` automatically.
