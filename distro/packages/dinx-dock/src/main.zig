const std = @import("std");
const qt6 = @import("libqt6zig");
const KwmIpc = @import("kwm_ipc.zig");

const QApplication = qt6.QApplication;
const QWidget = qt6.QWidget;
const QHBoxLayout = qt6.QHBoxLayout;
const QPushButton = qt6.QPushButton;
const QIcon = qt6.QIcon;
const QProcess = qt6.QProcess;
const QTimer = qt6.QTimer;
const QMenu = qt6.QMenu;
const LayerShell = qt6.LayerShellQt__Shell;
const LayerWindow = qt6.LayerShellQt__Window;
const layer_enums = qt6.window_enums;

const desktop_ids = [_][]const u8{
    "org.dinx.Deetty.desktop",
    "pcmanfm-qt.desktop",
    "firefox.desktop",
    "zenkai.desktop",
};
const max_window_buttons = 64;
const custom_context_menu: i32 = 3;

var process_allocator: std.mem.Allocator = undefined;
var desktop_paths: [desktop_ids.len]?[]const u8 = .{ null, null, null, null };
var desktop_icons: [desktop_ids.len]?[]const u8 = .{ null, null, null, null };
var kwm_socket_path: ?[:0]const u8 = null;
var window_buttons: [max_window_buttons]?QPushButton = std.mem.zeroes([max_window_buttons]?QPushButton);
var window_ids: [max_window_buttons]u64 = undefined;
var window_count: usize = 0;
var session_id: u64 = 0;
var context_window_index: usize = 0;
var launcher_buttons: [4]?QPushButton = std.mem.zeroes([4]?QPushButton);
var dock_window: ?QWidget = null;
var dock_layer: ?LayerWindow = null;
var hide_timer: ?QTimer = null;
var dock_expanded: bool = true;
var auto_hide: bool = true;
var dock_top: bool = false;
var icon_size_px: c_int = 32;

pub fn main(init: std.process.Init) !void {
    process_allocator = init.arena.allocator();
    resolveDesktopEntries(init);
    resolveKwmSocket(init);
    LayerShell.useLayerShell();

    const argv = try qt6.init(init.gpa, init.minimal.args);
    defer qt6.deinit(init.gpa, argv);
    var argc: i32 = @intCast(argv.len);
    const qapp: QApplication = .new(init.arena.allocator(), &argc, argv);
    defer qapp.delete();

    const window = QWidget.new2();
    defer window.delete();

    dock_window = window;
    window.onEnterEvent(onDockEnter);
    window.onLeaveEvent(onDockLeave);
    window.setContextMenuPolicy(custom_context_menu);
    window.onCustomContextMenuRequested(onDockContextMenu);

    const layout = QHBoxLayout.new(window);
    layout.setContentsMargins(14, 6, 14, 6);
    layout.setSpacing(6);
    window.setLayout(layout);
    window.setFixedHeight(62);
    window.setStyleSheet(
        "QWidget { background: rgba(20, 34, 40, 228); border: 1px solid rgba(105, 207, 193, 70); border-radius: 16px; }" ++
        "QPushButton { color: #f1f7f5; background: rgba(35, 53, 59, 180); border: 1px solid rgba(58, 83, 87, 160); border-radius: 12px; padding: 6px; min-width: 46px; min-height: 46px; }" ++
        "QPushButton:hover { background: rgba(49, 94, 96, 220); border: 1px solid #69cfc1; }" ++
        "QPushButton:pressed { background: #176964; }",
    );
    addLauncherButtons(window, layout);
    const separator = QWidget.new(window);
    separator.setFixedSize2(2, 32);
    separator.setStyleSheet("background: rgba(105, 207, 193, 90); border-radius: 1px;");
    layout.addWidget(separator);
    addWindowButtons(window, layout);

    const poll_timer = QTimer.new2(window);
    poll_timer.onTimeout(onKwmPoll);
    poll_timer.start(2000);

    const collapse_timer = QTimer.new2(window);
    collapse_timer.setSingleShot(true);
    collapse_timer.onTimeout(onHideTimer);
    hide_timer = collapse_timer;

    window.show();
    const layer_window = LayerWindow.get(window.windowHandle());
    dock_layer = layer_window;
    layer_window.setAnchors(layer_enums.Anchor.AnchorBottom);
    layer_window.setMargins(qt6.QMargins.new4(0, 0, 0, 8));
    layer_window.setLayer(layer_enums.Layer.LayerTop);
    layer_window.setExclusiveZone(70);
    layer_window.setScope("dinx-dock");
    layer_window.setKeyboardInteractivity(layer_enums.KeyboardInteractivity.KeyboardInteractivityOnDemand);

    _ = QApplication.exec();
}

fn addLauncherButtons(window: QWidget, layout: QHBoxLayout) void {
    const labels = [_][:0]const u8{ "Terminal", "Files", "Browser", "Apps" };
    const terminal = QPushButton.new5("", window);
    const files = QPushButton.new5("", window);
    const browser = QPushButton.new5("", window);
    const apps = QPushButton.new5("", window);
    const buttons = [_]QPushButton{ terminal, files, browser, apps };

    for (buttons, 0..) |button, index| {
        launcher_buttons[index] = button;
        button.setIconSize(qt6.QSize.new4(32, 32));
        button.setToolTip(labels[index]);
        button.setContextMenuPolicy(custom_context_menu);
        button.onCustomContextMenuRequested(onLauncherContextMenu);
        if (index < desktop_icons.len) {
            if (desktop_icons[index]) |icon_name| {
                button.setIcon(QIcon.fromTheme(icon_name));
            } else {
                button.setText(labels[index]);
            }
        } else {
            button.setText(labels[index]);
        }
    }
    terminal.onClicked(onTerminalClicked);
    files.onClicked(onFilesClicked);
    browser.onClicked(onBrowserClicked);
    apps.onClicked(onAppsClicked);

    layout.addWidget(terminal);
    layout.addWidget(files);
    layout.addWidget(browser);
    layout.addWidget(apps);
}

fn onDockEnter(_: QWidget, _: qt6.QEnterEvent) callconv(.c) void {
    dock_expanded = true;
    if (hide_timer) |timer| timer.stop();
    if (dock_window) |window| window.setFixedHeight(62);
    if (dock_layer) |layer| layer.setExclusiveZone(70);
    for (launcher_buttons) |maybe_button| {
        if (maybe_button) |button| {
            button.setIconSize(qt6.QSize.new4(icon_size_px + 6, icon_size_px + 6));
            button.setVisible(true);
        }
    }
    for (0..window_count) |index| {
        if (window_buttons[index]) |button| {
            button.setIconSize(qt6.QSize.new4(icon_size_px + 2, icon_size_px + 2));
            button.setVisible(true);
        }
    }
}

fn onDockLeave(_: QWidget, _: qt6.QEvent) callconv(.c) void {
    for (launcher_buttons) |maybe_button| {
        if (maybe_button) |button| button.setIconSize(qt6.QSize.new4(icon_size_px, icon_size_px));
    }
    for (0..window_count) |index| {
        if (window_buttons[index]) |button| button.setIconSize(qt6.QSize.new4(icon_size_px - 4, icon_size_px - 4));
    }
    if (!auto_hide) return;
    if (hide_timer) |timer| timer.start(500);
}

var context_launcher_index: usize = 0;

fn onLauncherContextMenu(button: QPushButton, position: qt6.QPoint) callconv(.c) void {
    for (launcher_buttons, 0..) |maybe_btn, index| {
        const candidate = maybe_btn orelse continue;
        if (candidate.ptr != button.ptr) continue;
        context_launcher_index = index;
        const menu = QMenu.new(button);
        const launch_action = menu.addAction2("Launch");
        launch_action.onTriggered(onLaunchContextAction);
        const hide_label: [:0]const u8 = if (auto_hide) "Disable auto-hide" else "Enable auto-hide";
        const toggle_action = menu.addAction2(hide_label);
        toggle_action.onTriggered(onToggleAutoHide);
        menu.popup(button.mapToGlobal2(position));
        return;
    }
}

fn onLaunchContextAction(_: qt6.QAction) callconv(.c) void {
    const labels = [_][]const u8{ "Terminal", "Files", "Browser", "Apps" };
    if (context_launcher_index < labels.len) {
        launch(labels[context_launcher_index], context_launcher_index);
    }
}

fn onDockContextMenu(window: QWidget, position: qt6.QPoint) callconv(.c) void {
    const menu = QMenu.new(window);
    const label: [:0]const u8 = if (auto_hide) "Disable auto-hide" else "Enable auto-hide";
    const toggle_action = menu.addAction2(label);
    toggle_action.onTriggered(onToggleAutoHide);
    const pos_label: [:0]const u8 = if (dock_top) "Move to bottom" else "Move to top";
    const pos_action = menu.addAction2(pos_label);
    pos_action.onTriggered(onTogglePosition);
    const size_action = menu.addAction2("Cycle icon size (24 / 32 / 40px)");
    size_action.onTriggered(onCycleIconSize);
    if (window_count > 0) {
        const close_all_action = menu.addAction2("Close all windows");
        close_all_action.onTriggered(onCloseAllWindows);
    }
    const quit_action = menu.addAction2("Quit dock");
    quit_action.onTriggered(onQuitDock);
    menu.popup(window.mapToGlobal2(position));
}

fn onCloseAllWindows(_: qt6.QAction) callconv(.c) void {
    const path = kwm_socket_path orelse return;
    for (0..window_count) |index| {
        KwmIpc.closeWindow(path, session_id, window_ids[index]) catch {};
    }
}

fn onQuitDock(_: qt6.QAction) callconv(.c) void {
    QApplication.quit();
}

fn onCycleIconSize(_: qt6.QAction) callconv(.c) void {
    icon_size_px = if (icon_size_px == 32) 40 else if (icon_size_px == 40) 24 else 32;
    const dock_h: c_int = icon_size_px + 30;
    for (launcher_buttons) |maybe_btn| {
        if (maybe_btn) |btn| btn.setIconSize(qt6.QSize.new4(icon_size_px, icon_size_px));
    }
    for (0..window_count) |index| {
        if (window_buttons[index]) |btn| btn.setIconSize(qt6.QSize.new4(icon_size_px - 4, icon_size_px - 4));
    }
    if (dock_expanded) {
        if (dock_window) |window| window.setFixedHeight(dock_h);
        if (dock_layer) |layer| layer.setExclusiveZone(dock_h + 8);
    }
}

fn onTogglePosition(_: qt6.QAction) callconv(.c) void {
    dock_top = !dock_top;
    if (dock_layer) |layer| {
        if (dock_top) {
            layer.setAnchors(layer_enums.Anchor.AnchorTop);
            layer.setMargins(qt6.QMargins.new4(0, 8, 0, 0));
        } else {
            layer.setAnchors(layer_enums.Anchor.AnchorBottom);
            layer.setMargins(qt6.QMargins.new4(0, 0, 0, 8));
        }
    }
}

fn onToggleAutoHide(_: qt6.QAction) callconv(.c) void {
    auto_hide = !auto_hide;
    if (!auto_hide) {
        if (hide_timer) |timer| timer.stop();
        onDockEnter(dock_window.?, undefined);
    } else if (hide_timer) |timer| {
        timer.start(500);
    }
}

fn onHideTimer(_: QTimer) callconv(.c) void {
    dock_expanded = false;
    for (launcher_buttons) |maybe_button| {
        if (maybe_button) |button| button.setVisible(false);
    }
    for (window_buttons) |maybe_button| {
        if (maybe_button) |button| button.setVisible(false);
    }
    if (dock_window) |window| window.setFixedHeight(4);
    if (dock_layer) |layer| layer.setExclusiveZone(4);
}
fn addWindowButtons(window: QWidget, layout: QHBoxLayout) void {
    for (0..max_window_buttons) |index| {
        const button = QPushButton.new5("", window);
        button.setIconSize(qt6.QSize.new4(28, 28));
        button.setMinimumSize2(72, 38);
        button.setVisible(false);
        button.onClicked(onWindowClicked);
        button.setContextMenuPolicy(custom_context_menu);
        button.onCustomContextMenuRequested(onWindowContextMenu);
        layout.addWidget(button);
        window_buttons[index] = button;
    }
}

fn resolveKwmSocket(init: std.process.Init) void {
    const runtime_dir = init.environ_map.get("XDG_RUNTIME_DIR") orelse return;
    kwm_socket_path = std.fmt.allocPrintSentinel(process_allocator, "{s}/dinx-kwm.sock", .{runtime_dir}, 0) catch null;
}

fn resolveDesktopEntries(init: std.process.Init) void {
    const home = init.environ_map.get("HOME") orelse return;
    const data_home = init.environ_map.get("XDG_DATA_HOME") orelse "";
    const user_data = if (data_home.len != 0) data_home else std.fmt.allocPrint(process_allocator, "{s}/.local/share", .{home}) catch return;
    const bases = [_][]const u8{ user_data, "/usr/local/share", "/usr/share" };
    for (desktop_ids, 0..) |desktop_id, index| {
        for (bases) |base| {
            const path = std.fmt.allocPrint(process_allocator, "{s}/applications/{s}", .{ base, desktop_id }) catch continue;
            if (std.Io.Dir.access(.cwd(), init.io, path, .{})) |_| {
                desktop_paths[index] = path;
                desktop_icons[index] = readDesktopIcon(init, path);
                break;
            } else |_| {}
        }
    }
}

fn readDesktopIcon(init: std.process.Init, path: []const u8) ?[]const u8 {
    const contents = std.Io.Dir.cwd().readFileAlloc(init.io, path, process_allocator, .limited(16 * 1024)) catch return null;
    var lines = std.mem.splitScalar(u8, contents, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "Icon=") and line.len > 5) {
            return process_allocator.dupe(u8, line[5..]) catch null;
        }
    }
    return null;
}

fn onKwmPoll(_: QTimer) callconv(.c) void {
    const path = kwm_socket_path orelse return;
    const snapshot = KwmIpc.query(path) catch return;
    session_id = snapshot.session_id;
    window_count = @min(snapshot.count, max_window_buttons);
    // Update running indicator on pinned launchers (Terminal, Files, Browser) only on state change.
    const S = struct {
        var last_state: [3]u8 = .{ 255, 255, 255 };
    };
    const launcher_app_ids = [_][]const u8{ "deetty", "pcmanfm-qt", "firefox" };
    for (launcher_app_ids, 0..) |target_id, l_idx| {
        const l_btn = launcher_buttons[l_idx] orelse continue;
        var running = false;
        var focused = false;
        for (0..window_count) |w_idx| {
            const app_id = snapshot.windows[w_idx].appId();
            if (std.ascii.eqlIgnoreCase(app_id, target_id)) {
                running = true;
                if (snapshot.windows[w_idx].focused) focused = true;
            }
        }
        const state: u8 = if (focused) 2 else if (running) 1 else 0;
        if (S.last_state[l_idx] == state) continue;
        S.last_state[l_idx] = state;
        l_btn.setStyleSheet(if (focused)
            "QPushButton { border-bottom: 3px solid #69cfc1; background: rgba(23, 105, 100, 200); }"
        else if (running)
            "QPushButton { border-bottom: 3px solid #69cfc1; }"
        else
            "");
    }

    for (0..max_window_buttons) |index| {
        const button = window_buttons[index] orelse continue;
        if (index >= window_count) {
            button.setVisible(false);
            continue;
        }
        const item = snapshot.windows[index];
        window_ids[index] = item.id;
        var label: [512]u8 = undefined;
        const text = std.fmt.bufPrint(&label, "{s}{s}", .{
            if (item.focused) "● " else "",
            if (item.titleText().len != 0) item.titleText() else if (item.appId().len != 0) item.appId() else "Window",
        }) catch "Window";
        button.setToolTip(text);
        if (item.appId().len != 0) {
            button.setText("");
            button.setIcon(QIcon.fromTheme(item.appId()));
        } else {
            button.setText(text);
        }
        button.setStyleSheet(if (item.focused)
            "QPushButton { border: 2px solid #69cfc1; background: rgba(23, 105, 100, 210); }"
        else
            "");
        button.setVisible(dock_expanded);
    }
}

fn onWindowClicked(button: QPushButton) callconv(.c) void {
    const path = kwm_socket_path orelse return;
    for (0..window_count) |index| {
        const candidate = window_buttons[index] orelse continue;
        if (candidate.ptr == button.ptr) {
            KwmIpc.focus(path, session_id, window_ids[index]) catch {};
            return;
        }
    }
}

fn onWindowContextMenu(button: QPushButton, position: qt6.QPoint) callconv(.c) void {
    for (0..window_count) |index| {
        const candidate = window_buttons[index] orelse continue;
        if (candidate.ptr != button.ptr) continue;
        context_window_index = index;
        const menu = QMenu.new(button);
        const focus_action = menu.addAction2("Focus window");
        focus_action.onTriggered(onFocusWindowAction);
        const close_action = menu.addAction2("Close window");
        close_action.onTriggered(onCloseWindowAction);
        menu.popup(button.mapToGlobal2(position));
        return;
    }
}

fn onFocusWindowAction(_: qt6.QAction) callconv(.c) void {
    const path = kwm_socket_path orelse return;
    if (context_window_index < window_count) {
        KwmIpc.focus(path, session_id, window_ids[context_window_index]) catch {};
    }
}

fn onCloseWindowAction(_: qt6.QAction) callconv(.c) void {
    const path = kwm_socket_path orelse return;
    if (context_window_index < window_count) {
        KwmIpc.closeWindow(path, session_id, window_ids[context_window_index]) catch {};
    }
}

fn launch(label: []const u8, index: usize) void {
    const path = desktop_paths[index] orelse {
        std.debug.print("desktop entry missing for {s}\n", .{label});
        return;
    };
    const args: []const []const u8 = &.{ "launch", path };
    if (QProcess.startDetached22(process_allocator, "gio", args)) std.debug.print("launched {s}\n", .{label}) else std.debug.print("failed to launch {s}\n", .{label});
}

fn onTerminalClicked(_: QPushButton) callconv(.c) void { launch("Terminal", 0); }
fn onFilesClicked(_: QPushButton) callconv(.c) void { launch("Files", 1); }
fn onBrowserClicked(_: QPushButton) callconv(.c) void { launch("Browser", 2); }
fn onAppsClicked(_: QPushButton) callconv(.c) void {
    const args: []const []const u8 = &.{};
    if (!QProcess.startDetached22(process_allocator, "/usr/bin/zenkai", args)) {
        launch("Apps", 3);
    }
}
