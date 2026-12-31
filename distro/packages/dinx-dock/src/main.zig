const std = @import("std");
const qt6 = @import("libqt6zig");

// DINXPanel signals dock clients after changing application shortcuts.
extern "c" fn signal(c_int, *const fn (c_int) callconv(.c) void) ?*const fn (c_int) callconv(.c) void;

var refresh_requested: std.atomic.Value(bool) = .init(false);
fn onRefreshSignal(_: c_int) callconv(.c) void {
    refresh_requested.store(true, .monotonic);
}

const QApplication = qt6.QApplication;
const QWidget = qt6.QWidget;
const QPushButton = qt6.QPushButton;
const QIcon = qt6.QIcon;
const QProcess = qt6.QProcess;
const QTimer = qt6.QTimer;
const QMenu = qt6.QMenu;
const LayerShell = qt6.LayerShellQt__Shell;
const LayerWindow = qt6.LayerShellQt__Window;
const layer_enums = qt6.window_enums;

const desktop_ids = [_][]const u8{
    "rediwm-terminal.desktop",
    "rediwm-files.desktop",
    "librewolf.desktop",
};
const labels = [_][:0]const u8{ "Terminal", "Files", "Browser" };
const custom_context_menu: i32 = 3;
const dock_thickness: c_int = 62;

const Edge = enum { top, bottom, left, right };
var allocator: std.mem.Allocator = undefined;
var process_init: std.process.Init = undefined;
var edge: Edge = .bottom;
var auto_hide: bool = true;
var reserve_space: bool = false;
var expanded: bool = true;
var desktop_paths: [desktop_ids.len]?[]const u8 = std.mem.zeroes([desktop_ids.len]?[]const u8);
var buttons: [desktop_ids.len]?QPushButton = std.mem.zeroes([desktop_ids.len]?QPushButton);
var dock_window: ?QWidget = null;
var dock_layer: ?LayerWindow = null;
var hide_timer: ?QTimer = null;
var context_index: usize = 0;

pub fn main(init: std.process.Init) !void {
    allocator = init.arena.allocator();
    process_init = init;
    const env = init.environ_map;
    const configured_edge = env.get("DINX_DOCK_EDGE") orelse "bottom";
    edge = std.meta.stringToEnum(Edge, configured_edge) orelse .bottom;
    auto_hide = std.mem.eql(u8, env.get("DINX_DOCK_AUTO_HIDE") orelse "true", "true");
    reserve_space = std.mem.eql(u8, env.get("DINX_DOCK_RESERVE_SPACE") orelse "false", "true");
    resolveDesktopEntries(init);
    _ = signal(1, onRefreshSignal);
    LayerShell.useLayerShell();

    const argv = try qt6.init(init.gpa, init.minimal.args);
    defer qt6.deinit(init.gpa, argv);
    var argc: i32 = @intCast(argv.len);
    const app: QApplication = .new(init.arena.allocator(), &argc, argv);
    defer app.delete();
    const window = QWidget.new2();
    defer window.delete();
    dock_window = window;
    window.onEnterEvent(onDockEnter);
    window.onLeaveEvent(onDockLeave);
    window.setContextMenuPolicy(custom_context_menu);
    window.onCustomContextMenuRequested(onDockContextMenu);
    window.setStyleSheet(
        "QWidget { background: rgba(20, 34, 40, 228); border: 1px solid rgba(105, 207, 193, 70); border-radius: 16px; }" ++
        "QPushButton { color: #f1f7f5; background: rgba(35, 53, 59, 180); border: 1px solid rgba(58, 83, 87, 160); border-radius: 12px; padding: 6px; min-width: 46px; min-height: 46px; qproperty-iconSize: 32px 32px; }" ++
        "QPushButton:hover { background: rgba(49, 94, 96, 220); border: 1px solid #69cfc1; }" ++
        "QPushButton:pressed { background: #176964; }",
    );
    switch (edge) {
        .top, .bottom => {
            const layout = qt6.QHBoxLayout.new(window);
            layout.setSpacing(6);
            window.setLayout(layout);
            addLaunchers(init, window, layout);
            window.setFixedHeight(dock_thickness);
        },
        .left, .right => {
            const layout = qt6.QVBoxLayout.new(window);
            layout.setSpacing(6);
            window.setLayout(layout);
            addLaunchers(init, window, layout);
            window.setFixedWidth(dock_thickness);
        },
    }

    const timer = QTimer.new2(window);
    timer.setSingleShot(true);
    timer.onTimeout(onHideTimer);
    hide_timer = timer;
    const refresh_timer = QTimer.new2(window);
    refresh_timer.onTimeout(onRefreshTimer);
    refresh_timer.start(1000);

    window.show();
    const layer = LayerWindow.get(window.windowHandle());
    dock_layer = layer;
    layer.setAnchors(switch (edge) {
        .top => layer_enums.Anchor.AnchorTop,
        .bottom => layer_enums.Anchor.AnchorBottom,
        .left => layer_enums.Anchor.AnchorLeft,
        .right => layer_enums.Anchor.AnchorRight,
    });
    layer.setLayer(layer_enums.Layer.LayerTop);
    layer.setScope("dinx-dock");
    layer.setKeyboardInteractivity(layer_enums.KeyboardInteractivity.KeyboardInteractivityOnDemand);
    updateExclusiveZone();
    if (auto_hide) timer.start(1400);
    _ = QApplication.exec();
}

fn addLaunchers(init: std.process.Init, window: QWidget, layout: anytype) void {
    for (labels, 0..) |label, index| {
        const button = QPushButton.new5("", window);
        buttons[index] = button;
        button.setToolTip(label);
        if (desktop_paths[index]) |path| {
            if (readDesktopIcon(init, path)) |icon_name| {
                button.setIcon(QIcon.fromTheme(icon_name));
            } else {
                button.setText(label);
            }
        } else {
            button.setText(label);
        }
        button.onClicked(onLauncherClicked);
        button.setContextMenuPolicy(custom_context_menu);
        button.onCustomContextMenuRequested(onLauncherContextMenu);
        layout.addWidget(button);
    }
}

fn onRefreshTimer(_: QTimer) callconv(.c) void {
    if (!refresh_requested.swap(false, .acq_rel)) return;
    resolveDesktopEntries(process_init);
    for (buttons, 0..) |maybe_button, index| {
        const button = maybe_button orelse continue;
        const path = desktop_paths[index] orelse {
            button.setText(labels[index]);
            continue;
        };
        if (readDesktopIcon(process_init, path)) |icon_name| {
            button.setText("");
            button.setIcon(QIcon.fromTheme(icon_name));
        } else {
            button.setText(labels[index]);
        }
    }
}

fn updateExclusiveZone() void {
    if (dock_layer) |layer| layer.setExclusiveZone(if (reserve_space) dock_thickness + 8 else 0);
}

fn onDockEnter(_: QWidget, _: qt6.QEnterEvent) callconv(.c) void {
    if (hide_timer) |timer| timer.stop();
    if (expanded) return;
    expanded = true;
    if (dock_window) |window| switch (edge) {
        .top, .bottom => window.setFixedHeight(dock_thickness),
        .left, .right => window.setFixedWidth(dock_thickness),
    };
    for (buttons) |maybe_button| {
        if (maybe_button) |button| button.setVisible(true);
    }
    updateExclusiveZone();
}

fn onDockLeave(_: QWidget, _: qt6.QEvent) callconv(.c) void {
    if (auto_hide) {
        if (hide_timer) |timer| timer.start(500);
    }
}

fn onHideTimer(_: QTimer) callconv(.c) void {
    if (!auto_hide) return;
    expanded = false;
    for (buttons) |maybe_button| {
        if (maybe_button) |button| button.setVisible(false);
    }
    if (dock_window) |window| switch (edge) {
        .top, .bottom => window.setFixedHeight(4),
        .left, .right => window.setFixedWidth(4),
    };
    // Reserving space is independent of auto-hide, even while collapsed.
    updateExclusiveZone();
}

fn onLauncherClicked(button: QPushButton) callconv(.c) void {
    for (buttons, 0..) |candidate, index| {
        if (candidate) |existing| {
            if (existing.ptr == button.ptr) {
                launch(index);
                return;
            }
        }
    }
}

fn onLauncherContextMenu(button: QPushButton, position: qt6.QPoint) callconv(.c) void {
    for (buttons, 0..) |candidate, index| {
        if (candidate) |existing| {
            if (existing.ptr == button.ptr) {
                context_index = index;
                const menu = QMenu.new(button);
                const launch_action = menu.addAction2("Launch");
                launch_action.onTriggered(onLaunchContextAction);
                menu.popup(button.mapToGlobal2(position));
                return;
            }
        }
    }
}

fn onLaunchContextAction(_: qt6.QAction) callconv(.c) void {
    launch(context_index);
}

fn onDockContextMenu(window: QWidget, position: qt6.QPoint) callconv(.c) void {
    const menu = QMenu.new(window);
    const toggle = menu.addAction2(if (auto_hide) "Disable auto-hide" else "Enable auto-hide");
    toggle.onTriggered(onToggleAutoHide);
    const quit = menu.addAction2("Disable dock");
    quit.onTriggered(onDisableDock);
    menu.popup(window.mapToGlobal2(position));
}

fn onToggleAutoHide(_: qt6.QAction) callconv(.c) void {
    const args: []const []const u8 = &.{ "set-auto-hide", if (auto_hide) "false" else "true" };
    _ = QProcess.startDetached22(allocator, "dinx-dockctl", args);
}

fn onDisableDock(_: qt6.QAction) callconv(.c) void {
    const args: []const []const u8 = &.{ "set-edge", "none" };
    _ = QProcess.startDetached22(allocator, "dinx-dockctl", args);
}

fn launch(index: usize) void {
    const path = desktop_paths[index] orelse return;
    const args: []const []const u8 = &.{ "launch", path };
    _ = QProcess.startDetached22(allocator, "gio", args);
}

fn resolveDesktopEntries(init: std.process.Init) void {
    const home = init.environ_map.get("HOME") orelse return;
    const data_home = init.environ_map.get("XDG_DATA_HOME") orelse "";
    const user_data = if (data_home.len != 0) data_home else std.fmt.allocPrint(allocator, "{s}/.local/share", .{home}) catch return;
    const bases = [_][]const u8{ user_data, "/usr/local/share", "/usr/share" };
    for (desktop_ids, 0..) |desktop_id, index| {
        if (desktop_paths[index]) |previous| {
            if (std.Io.Dir.access(.cwd(), init.io, previous, .{})) |_| continue else |_| {
                desktop_paths[index] = null;
            }
        }
        for (bases) |base| {
            const path = std.fmt.allocPrint(allocator, "{s}/applications/{s}", .{ base, desktop_id }) catch continue;
            if (std.Io.Dir.access(.cwd(), init.io, path, .{})) |_| {
                desktop_paths[index] = path;
                break;
            } else |_| {}
        }
    }
}

fn readDesktopIcon(init: std.process.Init, path: []const u8) ?[]const u8 {
    const file = std.Io.Dir.cwd().readFileAlloc(init.io, path, init.gpa, .limited(16 * 1024)) catch return null;
    defer init.gpa.free(file);
    var lines = std.mem.splitScalar(u8, file, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "Icon=") and line.len > 5) return allocator.dupe(u8, line[5..]) catch null;
    }
    return null;
}
