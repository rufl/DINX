// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");

// Gio owns desktop-file resolution and launching. These narrow declarations avoid
// binding the backend to any particular widget toolkit or generated C headers.
const GList = extern struct {
    data: ?*anyopaque,
    next: ?*GList,
    prev: ?*GList,
};
extern "gio-2.0" fn g_app_info_get_all() ?*GList;
extern "gio-2.0" fn g_app_info_get_id(?*anyopaque) ?[*:0]const u8;
extern "gio-2.0" fn g_app_info_get_name(?*anyopaque) [*:0]const u8;
extern "gio-2.0" fn g_app_info_get_description(?*anyopaque) ?[*:0]const u8;
extern "gio-2.0" fn g_app_info_get_icon(?*anyopaque) ?*anyopaque;
extern "gio-2.0" fn g_app_info_should_show(?*anyopaque) c_int;
extern "gio-2.0" fn g_app_info_launch(?*anyopaque, ?*GList, ?*anyopaque, ?*?*anyopaque) c_int;
extern "gio-2.0" fn g_desktop_app_info_get_string(?*anyopaque, [*:0]const u8) ?[*:0]const u8;
extern "gio-2.0" fn g_desktop_app_info_get_boolean(?*anyopaque, [*:0]const u8) c_int;
extern "glib-2.0" fn g_shell_parse_argv([*:0]const u8, *c_int, *anyopaque, *?*anyopaque) c_int;
extern "glib-2.0" fn g_strfreev([*][*:0]u8) void;
extern "c" fn getenv([*:0]const u8) ?[*:0]const u8;
extern "gio-2.0" fn g_app_info_launch_default_for_uri([*:0]const u8, ?*anyopaque, ?*?*anyopaque) c_int;
extern "gio-2.0" fn g_desktop_app_info_get_categories(?*anyopaque) ?[*:0]const u8;
extern "gio-2.0" fn g_desktop_app_info_new([*:0]const u8) ?*anyopaque;
extern "gio-2.0" fn g_icon_to_string(?*anyopaque) ?[*:0]u8;
extern "glib-2.0" fn g_list_free(?*GList) void;
extern "gobject-2.0" fn g_object_unref(?*anyopaque) void;
extern "glib-2.0" fn g_free(?*anyopaque) void;
extern "glib-2.0" fn g_error_free(?*anyopaque) void;
extern "glib-2.0" fn g_filename_to_uri([*:0]const u8, ?[*:0]const u8, ?*?*anyopaque) ?[*:0]u8;
extern "glib-2.0" fn g_spawn_async(?[*:0]const u8, [*:null]const ?[*:0]const u8, ?*anyopaque, c_uint, ?*anyopaque, ?*anyopaque, ?*c_int, ?*?*anyopaque) c_int;
extern "glib-2.0" fn g_spawn_sync(?[*:0]const u8, [*:null]const ?[*:0]const u8, ?*anyopaque, c_uint, ?*anyopaque, ?*anyopaque, ?*?[*:0]u8, ?*?[*:0]u8, ?*c_int, ?*?*anyopaque) c_int;
extern "glib-2.0" fn g_mkdir_with_parents([*:0]const u8, c_int) c_int;
extern "glib-2.0" fn g_file_set_contents([*:0]const u8, [*]const u8, isize, ?*?*anyopaque) c_int;
extern "glib-2.0" fn g_file_test([*:0]const u8, c_int) c_int;
extern "glib-2.0" fn g_dir_open([*:0]const u8, c_uint, ?*?*anyopaque) ?*anyopaque;
extern "glib-2.0" fn g_dir_read_name(?*anyopaque) ?[*:0]const u8;
extern "glib-2.0" fn g_dir_close(?*anyopaque) void;
extern "glib-2.0" fn g_date_time_new_now_local() ?*anyopaque;
extern "glib-2.0" fn g_date_time_format(?*anyopaque, [*:0]const u8) ?[*:0]u8;
extern "glib-2.0" fn g_date_time_unref(?*anyopaque) void;
extern "c" fn write(c_int, [*]const u8, usize) isize;
extern "c" fn open([*:0]const u8, c_int) c_int;
extern "c" fn dup(c_int) c_int;
extern "c" fn dup2(c_int, c_int) c_int;
extern "c" fn close(c_int) c_int;

const file_is_dir = 1 << 2;
const file_is_symlink = 1 << 5;
const max_results: usize = 100;
const Config = struct {
    version: i32 = 1,
    mode: []const u8 = "windows",
    pinned: ?[]const []const u8 = null,
};
const Appearance = struct { bar: ?[]const u8 = null };
const Result = struct {
    id: []const u8,
    name: []const u8,
    description: []const u8,
    icon: []const u8,
    kind: []const u8,
    pinned: bool,
};
const Snapshot = struct {
    mode: []const u8,
    panelTop: bool,
    pins: []const []const u8,
    results: []const Result,
};
const Status = struct {
    clock: []const u8,
    workspace: []const u8,
    volume: i32,
    muted: bool,
};
const Reply = struct { ok: bool, status: []const u8 };
const Setting = struct { id: []const u8, name: []const u8, description: []const u8 };
const settings = [_]Setting{
    .{ .id = "dinxpanel.desktop", .name = "DINX Control Center", .description = "Hardware, network, audio, display, updates, and services" },
    .{ .id = "nm-connection-editor.desktop", .name = "Network connections", .description = "Manage Wi-Fi, wired, and VPN connections" },
    .{ .id = "blueman-manager.desktop", .name = "Bluetooth", .description = "Pair and manage Bluetooth devices" },
    .{ .id = "pavucontrol-qt.desktop", .name = "Audio", .description = "Manage PipeWire devices and streams" },
    .{ .id = "com.pori.app.desktop", .name = "Storage", .description = "Inspect disks and persistent mounts" },
    .{ .id = "wdisplays.desktop", .name = "Displays", .description = "Configure monitors and saved display profiles" },
    .{ .id = "octopi.desktop", .name = "Packages", .description = "Install, remove, and update packages" },
};
const defaults = [_][]const u8{ "org.dinx.Deetty.desktop", "pcmanfm-qt.desktop", "firefox.desktop" };

fn z(arena: std.mem.Allocator, value: []const u8) ![:0]const u8 {
    return arena.dupeSentinel(u8, value, 0);
}
fn text(ptr: ?[*:0]const u8) []const u8 {
    return if (ptr) |p| std.mem.span(p) else "";
}
fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}
fn validDesktopId(id: []const u8) bool {
    if (id.len < 9 or id.len > 256 or !std.mem.endsWith(u8, id, ".desktop")) return false;
    for (id) |byte| {
        if (!std.ascii.isAlphanumeric(byte) and byte != '.' and byte != '_' and byte != '-') return false;
    }
    return true;
}
fn absoluteEnv(env: *const std.process.Environ.Map, key: []const u8) ?[]const u8 {
    const value = env.get(key) orelse return null;
    return if (value.len != 0 and value[0] == '/') value else null;
}
fn configPath(arena: std.mem.Allocator, env: *const std.process.Environ.Map) ![]const u8 {
    const base = absoluteEnv(env, "XDG_CONFIG_HOME") orelse
        try std.fmt.allocPrint(arena, "{s}/.config", .{absoluteEnv(env, "HOME") orelse return ""});
    return std.fmt.allocPrint(arena, "{s}/dinx/redbean.json", .{base});
}
fn loadConfig(io: std.Io, arena: std.mem.Allocator, path: []const u8) Config {
    if (path.len == 0) return .{};
    const source = std.Io.Dir.cwd().readFileAlloc(io, path, arena, .limited(16 * 1024)) catch return .{};
    return std.json.parseFromSliceLeaky(Config, arena, source, .{ .ignore_unknown_fields = true }) catch .{};
}
fn panelTop(io: std.Io, arena: std.mem.Allocator, path: []const u8) bool {
    if (path.len == 0) return true;
    const dir = std.fs.path.dirname(path) orelse return true;
    const appearance_path = std.fmt.allocPrint(arena, "{s}/appearance.json", .{dir}) catch return true;
    const source = std.Io.Dir.cwd().readFileAlloc(io, appearance_path, arena, .limited(4096)) catch return true;
    const appearance = std.json.parseFromSliceLeaky(Appearance, arena, source, .{ .ignore_unknown_fields = true }) catch return true;
    return !eql(appearance.bar orelse "top", "bottom");
}
fn pins(arena: std.mem.Allocator, config: Config) ![]const []const u8 {
    const configured = config.pinned orelse &defaults;
    var selected: std.ArrayList([]const u8) = .empty;
    for (configured) |id| {
        if (!validDesktopId(id) or contains(selected.items, id) or selected.items.len == 32) continue;
        try selected.append(arena, id);
    }
    return selected.items;
}
fn contains(haystack: []const []const u8, needle: []const u8) bool {
    for (haystack) |entry| if (eql(entry, needle)) return true;
    return false;
}
fn saveConfig(arena: std.mem.Allocator, path: []const u8, mode: []const u8, selected: []const []const u8) !bool {
    if (path.len == 0) return false;
    const directory = std.fs.path.dirname(path) orelse return false;
    if (g_mkdir_with_parents((try z(arena, directory)).ptr, 0o700) != 0) return false;
    const content = try std.json.Stringify.valueAlloc(arena, Config{ .mode = mode, .pinned = selected }, .{});
    return g_file_set_contents((try z(arena, path)).ptr, content.ptr, @intCast(content.len), null) != 0;
}
fn matches(needle: []const u8, haystack: []const u8) bool {
    if (needle.len == 0) return true;
    // GLib desktop metadata is UTF-8; ASCII matching also works on UTF-8
    // without requiring a per-field temporary allocation.
    if (haystack.len < needle.len) return false;
    for (0..haystack.len - needle.len + 1) |start| {
        if (std.ascii.eqlIgnoreCase(haystack[start .. start + needle.len], needle)) return true;
    }
    return false;
}
fn appendSettings(arena: std.mem.Allocator, results: *std.ArrayList(Result), query: []const u8, limit: usize) !void {
    for (settings) |item| {
        if (results.items.len >= limit) break;
        if (!matches(query, item.name) and !matches(query, item.description) and !matches(query, item.id)) continue;
        try results.append(arena, .{
            .id = item.id, .name = item.name, .description = item.description,
            .icon = "preferences-system", .kind = "settings", .pinned = false,
        });
    }
}
fn searchFiles(arena: std.mem.Allocator, results: *std.ArrayList(Result), root: []const u8, query: []const u8, depth: usize, limit: usize) !void {
    if (query.len == 0 or results.items.len >= limit or depth > 3) return;
    const dir = g_dir_open((try z(arena, root)).ptr, 0, null) orelse return;
    defer g_dir_close(dir);
    while (g_dir_read_name(dir)) |name_ptr| {
        if (results.items.len >= limit) break;
        const name = std.mem.span(name_ptr);
        if (name.len == 0 or name[0] == '.') continue;
        const path_z = try std.fmt.allocPrintSentinel(std.heap.c_allocator, "{s}/{s}", .{ root, name }, 0);
        defer std.heap.c_allocator.free(path_z);
        const path = path_z[0..path_z.len];
        if (g_file_test(path_z.ptr, file_is_symlink) != 0) continue;
        if (matches(query, name) and std.unicode.utf8ValidateSlice(path)) {
            const result_path = try arena.dupe(u8, path);
            try results.append(arena, .{
                .id = result_path, .name = try arena.dupe(u8, name),
                .description = result_path,
                .icon = if (g_file_test(path_z.ptr, file_is_dir) != 0) "folder" else "text-x-generic",
                .kind = "file", .pinned = false,
            });
        }
        if (g_file_test(path_z.ptr, file_is_dir) != 0) try searchFiles(arena, results, path, query, depth + 1, limit);
    }
}
fn categoryToken(label: []const u8) ?[]const u8 {
    if (eql(label, "All apps") or label.len == 0) return null;
    if (eql(label, "Internet")) return "Network";
    if (eql(label, "Office")) return "Office";
    if (eql(label, "Graphics")) return "Graphics";
    if (eql(label, "Media")) return "AudioVideo";
    if (eql(label, "System")) return "System";
    if (eql(label, "Utilities")) return "Utility";
    return null;
}
fn inCategory(categories: []const u8, desired: []const u8) bool {
    var tokens = std.mem.splitScalar(u8, categories, ';');
    while (tokens.next()) |token| if (eql(token, desired)) return true;
    return false;
}
fn searchApps(arena: std.mem.Allocator, results: *std.ArrayList(Result), selected: []const []const u8, query: []const u8, category: []const u8, limit: usize) !void {
    const list = g_app_info_get_all();
    defer g_list_free(list);
    var node = list;
    while (node) |current| : (node = current.next) {
        const app = current.data orelse continue;
        defer g_object_unref(app);
        // g_app_info_get_all returns desktop entries on Linux; ids are checked
        // before either launching or serializing them.
        const id_ptr = g_app_info_get_id(app) orelse continue;
        const id = std.mem.span(id_ptr);
        if (g_app_info_should_show(app) == 0 or !validDesktopId(id) or results.items.len >= limit) continue;
        const desktop = g_desktop_app_info_new(id_ptr) orelse continue;
        defer g_object_unref(desktop);
        const categories = text(g_desktop_app_info_get_categories(desktop));
        if (categoryToken(category)) |wanted| {
            if (!inCategory(categories, wanted)) continue;
        }
        const name = std.mem.span(g_app_info_get_name(app));
        const description = text(g_app_info_get_description(app));
        if (!matches(query, name) and !matches(query, description) and
            !matches(query, id) and !matches(query, categories)) continue;
        const raw_icon = if (g_app_info_get_icon(app)) |value| g_icon_to_string(value) else null;
        defer if (raw_icon) |value| g_free(@ptrCast(value));
        const icon = if (raw_icon) |value| std.mem.span(value) else "application-x-executable";
        try results.append(arena, .{
            .id = try arena.dupe(u8, id),
            .name = try arena.dupe(u8, name),
            .description = try arena.dupe(u8, description),
            .icon = try arena.dupe(u8, icon),
            .kind = "app",
            .pinned = contains(selected, id),
        });
    }
}
fn snapshot(arena: std.mem.Allocator, env: *const std.process.Environ.Map, io: std.Io, path: []const u8, config: Config, args: []const []const u8) !Snapshot {
    const query = if (args.len > 2) args[2] else "";
    const category = if (args.len > 3) args[3] else "All apps";
    const fallback: usize = if (eql(config.mode, "flow")) 24 else 18;
    const limit = if (args.len > 4) @min(std.fmt.parseInt(usize, args[4], 10) catch fallback, max_results) else fallback;
    const selected = try pins(arena, config);
    var results: std.ArrayList(Result) = .empty;
    if (std.mem.startsWith(u8, query, "file:")) {
        if (absoluteEnv(env, "HOME")) |home| try searchFiles(arena, &results, home, query[5..], 0, limit);
    } else if (std.mem.startsWith(u8, query, "settings:")) {
        try appendSettings(arena, &results, query[9..], limit);
    } else {
        try searchApps(arena, &results, selected, query, category, limit);
        if (query.len != 0 and (category.len == 0 or eql(category, "All apps"))) {
            try appendSettings(arena, &results, query, limit);
        }
    }
    return .{
        .mode = if (eql(config.mode, "flow")) "flow" else "windows",
        .panelTop = panelTop(io, arena, path),
        .pins = selected,
        .results = results.items,
    };
}
fn spawn(argv: []const [*:0]const u8) bool {
    var args: [8:null]?[*:0]const u8 = @splat(null);
    if (argv.len == 0 or argv.len > 8) return false;
    for (argv, 0..) |arg, i| args[i] = arg;
    var err: ?*anyopaque = null;
    // A launched program must never write into this CLI's JSON output pipe.
    const ok = g_spawn_async(null, @ptrCast(&args), null, (1 << 3) | (1 << 4), null, null, null, &err) != 0;
    if (err) |e| g_error_free(e);
    return ok;
}
// Gio launches desktop-file processes itself, so prevent their output from
// contaminating the JSON response just as we do for direct spawns.
fn silenceLaunch() ?c_int {
    const saved = dup(1);
    if (saved < 0) return null;
    const sink = open("/dev/null", 1);
    if (sink < 0) {
        _ = close(saved);
        return null;
    }
    const redirected = dup2(sink, 1) >= 0;
    _ = close(sink);
    if (!redirected) {
        _ = close(saved);
        return null;
    }
    return saved;
}
fn restoreLaunch(saved: ?c_int) void {
    if (saved) |fd| {
        _ = dup2(fd, 1);
        _ = close(fd);
    }
}
fn launchTerminal(arena: std.mem.Allocator, app: *anyopaque) !bool {
    const exec_value = g_desktop_app_info_get_string(app, "Exec") orelse return false;
    var argc: c_int = 0;
    var parsed: ?*anyopaque = null;
    var err: ?*anyopaque = null;
    if (g_shell_parse_argv(exec_value, &argc, @ptrCast(&parsed), &err) == 0) {
        if (err) |e| g_error_free(e);
        return false;
    }
    const argv: [*][*:0]u8 = @ptrCast(@alignCast(parsed.?));
    defer g_strfreev(argv);
    var args: std.ArrayList([*:0]const u8) = .empty;
    var i: usize = 0;
    const count: usize = @intCast(argc);
    while (i < count) : (i += 1) {
        const token: [*:0]const u8 = argv[i];
        const token_text = std.mem.span(token);
        // Drop Exec field codes (%u, %f, ...); this launcher passes no files.
        if (token_text.len == 0 or std.mem.findScalar(u8, token_text, '%') != null) continue;
        try args.append(arena, token);
    }
    if (args.items.len == 0 or args.items.len > 6) return false;
    const env_terminal = getenv("TERMINAL");
    const candidates = [_]?[*:0]const u8{ if (env_terminal) |t| if (std.mem.span(t).len > 0) t else null else null, "qterminal" };
    for (candidates) |candidate| {
        const terminal = candidate orelse continue;
        var full: std.ArrayList([*:0]const u8) = .empty;
        try full.append(arena, terminal);
        try full.append(arena, "-e");
        try full.appendSlice(arena, args.items);
        if (spawn(full.items)) return true;
    }
    return false;
}
fn launchDesktop(arena: std.mem.Allocator, id: []const u8) !bool {
    if (!validDesktopId(id)) return false;
    const app = g_desktop_app_info_new((try z(arena, id)).ptr) orelse return false;
    defer g_object_unref(app);
    if (g_desktop_app_info_get_boolean(app, "Terminal") != 0 and try launchTerminal(arena, app)) {
        return true;
    }
    const output = silenceLaunch();
    defer restoreLaunch(output);
    var err: ?*anyopaque = null;
    const ok = g_app_info_launch(app, null, null, &err) != 0;
    if (err) |e| g_error_free(e);
    return ok;
}
fn openFile(arena: std.mem.Allocator, path: []const u8) !bool {
    if (path.len == 0 or path[0] != '/') return false;
    const uri = g_filename_to_uri((try z(arena, path)).ptr, null, null) orelse return false;
    defer g_free(@ptrCast(uri));
    const output = silenceLaunch();
    defer restoreLaunch(output);
    var err: ?*anyopaque = null;
    const ok = g_app_info_launch_default_for_uri(uri, null, &err) != 0;
    if (err) |e| g_error_free(e);
    return ok;
}
fn audioState() struct { volume: i32, muted: bool } {
    const argv = [_:null]?[*:0]const u8{ "/usr/bin/wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" };
    var output: ?[*:0]u8 = null;
    var err: ?*anyopaque = null;
    const ok = g_spawn_sync(null, &argv, null, 1 << 4, null, null, &output, null, null, &err) != 0;
    defer if (output) |data| g_free(@ptrCast(data));
    if (err) |e| g_error_free(e);
    if (!ok or output == null) return .{ .volume = -1, .muted = false };
    const line = std.mem.span(output.?);
    const prefix = "Volume: ";
    if (!std.mem.startsWith(u8, line, prefix)) return .{ .volume = -1, .muted = false };
    var tokens = std.mem.tokenizeAny(u8, line[prefix.len..], " \t\n");
    const number = tokens.next() orelse return .{ .volume = -1, .muted = false };
    const value = std.fmt.parseFloat(f64, number) catch return .{ .volume = -1, .muted = false };
    return .{ .volume = @intFromFloat(@round(@max(0, @min(1.5, value)) * 100)), .muted = std.mem.indexOf(u8, line, "[MUTED]") != null };
}
fn currentStatus(arena: std.mem.Allocator) !Status {
    const now = g_date_time_new_now_local();
    const clock_raw = if (now) |date| g_date_time_format(date, "%a %H:%M") else null;
    defer if (clock_raw) |value| g_free(@ptrCast(value));
    defer if (now) |date| g_date_time_unref(date);
    const audio = audioState();
    return .{
        .clock = try arena.dupe(u8, if (clock_raw) |value| std.mem.span(value) else "--:--"),
        .workspace = "WS unavailable",
        .volume = audio.volume,
        .muted = audio.muted,
    };
}
fn action(arena: std.mem.Allocator, id: []const u8, argument: []const u8) !Reply {
    if (eql(id, "app.launch") or eql(id, "settings.open")) {
        if (eql(id, "settings.open")) {
            var allowed = false;
            for (settings) |setting| if (eql(setting.id, argument)) {
                allowed = true;
                break;
            };
            if (!allowed) return .{ .ok = false, .status = "Unknown setting" };
        }
        const ok = try launchDesktop(arena, argument);
        return .{ .ok = ok, .status = if (ok) "Application launched" else "Application unavailable" };
    }
    if (eql(id, "file.open")) {
        const ok = try openFile(arena, argument);
        return .{ .ok = ok, .status = if (ok) "File opened" else "File open failed" };
    }
    if (eql(id, "launcher.files")) {
        const ok = try launchDesktop(arena, "pcmanfm-qt.desktop");
        return .{ .ok = ok, .status = if (ok) "Files opened" else "Files unavailable" };
    }
    if (eql(id, "launcher.zenkai")) {
        const ok = spawn(&.{"/usr/bin/zenkai"});
        return .{ .ok = ok, .status = if (ok) "Zenkai opened" else "Zenkai unavailable" };
    }
    const spec: ?struct { argv: []const [*:0]const u8, label: []const u8 } =
        if (eql(id, "session.lock")) .{ .argv = &.{"/usr/local/libexec/dinx-lock"}, .label = "Locking" }
        else if (eql(id, "session.logout")) .{ .argv = &.{"/usr/local/libexec/dinx-logout"}, .label = "Logging out" }
        else if (eql(id, "session.shutdown")) .{ .argv = &.{ "/usr/bin/loginctl", "poweroff" }, .label = "Shutting down" }
        else if (eql(id, "session.restart")) .{ .argv = &.{ "/usr/bin/loginctl", "reboot" }, .label = "Restarting" }
        else if (eql(id, "audio.volume_up")) .{ .argv = &.{ "/usr/bin/wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", "5%+" }, .label = "Volume up" }
        else if (eql(id, "audio.volume_down")) .{ .argv = &.{ "/usr/bin/wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-" }, .label = "Volume down" }
        else if (eql(id, "audio.toggle_mute")) .{ .argv = &.{ "/usr/bin/wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle" }, .label = "Mute toggled" }
        else if (eql(id, "display.brightness_up")) .{ .argv = &.{ "/usr/bin/brightnessctl", "set", "5%+" }, .label = "Brightness up" }
        else if (eql(id, "display.brightness_down")) .{ .argv = &.{ "/usr/bin/brightnessctl", "set", "5%-" }, .label = "Brightness down" }
        else if (eql(id, "system.network")) .{ .argv = &.{"/usr/bin/nm-connection-editor"}, .label = "Network settings" }
        else if (eql(id, "system.bluetooth")) .{ .argv = &.{"/usr/bin/blueman-manager"}, .label = "Bluetooth settings" }
        else if (eql(id, "system.audio")) .{ .argv = &.{"/usr/bin/pavucontrol-qt"}, .label = "Audio settings" }
        else if (eql(id, "system.packages")) .{ .argv = &.{"/usr/bin/octopi"}, .label = "Package manager" }
        else if (eql(id, "system.controls")) .{ .argv = &.{"/usr/bin/dinxpanel"}, .label = "Control center" }
        else null;
    if (spec) |command| {
        const ok = spawn(command.argv);
        return .{ .ok = ok, .status = if (ok) command.label else "Action unavailable" };
    }
    return .{ .ok = false, .status = "Unknown action" };
}
fn emit(arena: std.mem.Allocator, value: anytype) !void {
    const json = try std.json.Stringify.valueAlloc(arena, value, .{});
    var offset: usize = 0;
    while (offset < json.len) {
        const count = write(1, json[offset..].ptr, json.len - offset);
        if (count <= 0) return error.WriteFailed;
        offset += @intCast(count);
    }
    _ = write(1, "\n", 1);
}
extern "c" fn read(fd: c_int, buf: [*]u8, count: usize) isize;
fn serveLoop(init: std.process.Init, path: []const u8) !void {
    var buf: [4096]u8 = undefined;
    var len: usize = 0;
    while (true) {
        if (len >= buf.len) len = 0;
        const n = read(0, buf[len..].ptr, buf.len - len);
        if (n <= 0) break;
        len += @intCast(n);
        while (std.mem.indexOfScalar(u8, buf[0..len], '\n')) |nl| {
            const line = std.mem.trim(u8, buf[0..nl], " \t\r");
            if (line.len > 0) {
                var req_arena_state = std.heap.ArenaAllocator.init(std.heap.c_allocator);
                defer req_arena_state.deinit();
                const req_arena = req_arena_state.allocator();
                if (eql(line, "status")) {
                    emit(req_arena, try currentStatus(req_arena)) catch {};
                } else if (eql(line, "ping")) {
                    emit(req_arena, Reply{ .ok = true, .status = "pong" }) catch {};
                } else {
                    _ = init;
                    _ = path;
                    emit(req_arena, Reply{ .ok = false, .status = "Unknown command" }) catch {};
                }
            }
            const rest = len - (nl + 1);
            if (rest > 0) std.mem.copyForwards(u8, buf[0..rest], buf[nl + 1 .. len]);
            len = rest;
        }
    }
}
pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const path = try configPath(arena, init.environ_map);
    const config = loadConfig(init.io, arena, path);
    const command = if (args.len > 1) args[1] else "snapshot";
    if (eql(command, "serve")) return serveLoop(init, path);
    if (eql(command, "snapshot")) return emit(arena, try snapshot(arena, init.environ_map, init.io, path, config, args));
    if (eql(command, "status")) return emit(arena, try currentStatus(arena));
    if (eql(command, "action")) {
        return emit(arena, if (args.len > 2) try action(arena, args[2], if (args.len > 3) args[3] else "") else Reply{ .ok = false, .status = "Missing action" });
    }
    if (eql(command, "mode")) {
        if (args.len < 3 or (!eql(args[2], "flow") and !eql(args[2], "windows")))
            return emit(arena, Reply{ .ok = false, .status = "Expected windows or flow" });
        const ok = try saveConfig(arena, path, args[2], try pins(arena, config));
        return emit(arena, Reply{ .ok = ok, .status = if (ok) "Mode updated" else "Config unavailable" });
    }
    if (eql(command, "pin")) {
        if (args.len < 3 or !validDesktopId(args[2])) return emit(arena, Reply{ .ok = false, .status = "Invalid desktop ID" });
        var selected: std.ArrayList([]const u8) = .empty;
        try selected.appendSlice(arena, try pins(arena, config));
        var index: usize = 0;
        while (index < selected.items.len and !eql(selected.items[index], args[2])) : (index += 1) {}
        const removed = index < selected.items.len;
        if (removed) {
            _ = selected.orderedRemove(index);
        } else {
            if (selected.items.len == 32) return emit(arena, Reply{ .ok = false, .status = "Too many pins" });
            try selected.append(arena, args[2]);
        }
        const ok = try saveConfig(arena, path, if (eql(config.mode, "flow")) "flow" else "windows", selected.items);
        return emit(arena, Reply{ .ok = ok, .status = if (!ok) "Config unavailable" else if (removed) "Unpinned" else "Pinned" });
    }
    return emit(arena, Reply{ .ok = false, .status = "Unknown command" });
}
