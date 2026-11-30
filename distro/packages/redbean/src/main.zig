// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0

const std = @import("std");
const c = @import("c");

const allocator = std.heap.c_allocator;

fn dupSentinel(value: []const u8) ![:0]u8 {
    return std.fmt.allocPrintSentinel(allocator, "{s}", .{value}, 0);
}

const log = std.log.scoped(.redbean);

const app_id = "com.dinx.Redbean";
const app_name = "Redbean";
const lock_name = "redbean.lock";
const config_limit: usize = 16 * 1024;
const panel_height: c_int = 56;

const css =
    \\window.redbean-panel {
    \\ background-color: transparent;
    \\}
    \\window.redbean-menu {
    \\ background-color: transparent;
    \\}
    \\.redbean-surface {
    \\ background-color: alpha(@window_bg_color, 0.98);
    \\ color: @theme_fg_color;
    \\ border: 1px solid @borders;
    \\ border-radius: 14px;
    \\ padding: 14px;
    \\}
    \\.redbean-panel-surface {
    \\ background-color: alpha(@window_bg_color, 0.95);
    \\}
    \\.redbean-menu-surface {
    \\ background-color: alpha(@window_bg_color, 0.97);
    \\}
    \\.redbean-button {
    \\ background-color: @selected_bg_color;
    \\ color: @selected_fg_color;
    \\ border: none;
    \\ border-radius: 8px;
    \\ padding: 8px 16px;
    \\ margin: 4px;
    \\ font-weight: bold;
    \\}
    \\.redbean-button:hover {
    \\ background-color: @selected_bg_color;
    \\ opacity: 0.85;
    \\}
    \\.redbean-runner {
    \\ background-color: alpha(@window_bg_color, 0.98);
    \\ color: @theme_fg_color;
    \\ border: 1px solid @borders;
    \\ border-radius: 14px;
    \\ padding: 10px;
    \\}
    \\.redbean-search-entry {
    \\ background-color: alpha(@base_color, 0.9);
    \\ color: @theme_fg_color;
    \\ border: 1px solid @borders;
    \\ border-radius: 8px;
    \\ padding: 8px 12px;
    \\ margin: 4px 0;
    \\}
    \\.redbean-category-button {
    \\ background-color: transparent;
    \\ color: @theme_fg_color;
    \\ border: none;
    \\ border-radius: 6px;
    \\ padding: 6px 12px;
    \\ margin: 2px;
    \\ text-align: left;
    \\}
    \\.redbean-category-button:selected {
    \\ background-color: @accent_color;
    \\ color: white;
    \\}
    \\.redbean-app-item {
    \\ background-color: alpha(@window_bg_color, 0.95);
    \\ color: @theme_fg_color;
    \\ border: 1px solid @borders;
    \\ border-radius: 8px;
    \\ padding: 8px 12px;
    \\ margin: 4px;
    \\ font-size: 13px;
    \\}
    \\#redbean-close {
    \\ qproperty-icon: window-close;
    \\}
    \\#redbean-search {
    \\ qproperty-icon: edit-find;
    \\}
    ;

const panel_width: c_int = 420;
const quick_menu_width: c_int = 520;
const panel_position_top: c_int = 0;

pub const Mode = enum {
    flow,
    windows,
    unknown,
};

fn eql(a: []const u8, b: []const u8) bool {
    return std.mem.eql(u8, a, b);
}

fn cStringOr(value: [*c]const u8, fallback: [*:0]const u8) [*:0]const u8 {
    return if (value) |pointer| @ptrCast(pointer) else fallback;
}

const Appearance = struct {
    bar: []const u8 = "",
    variant: []const u8 = "dark",
    corners: []const u8 = "rounded",
};

fn loadAppearance(io: std.Io, mode_path: []const u8, arena: std.mem.Allocator) Appearance {
    const directory = std.fs.path.dirname(mode_path) orelse return .{};
    const path = std.fmt.allocPrint(arena, "{s}/appearance.json", .{directory}) catch return .{};
    const text = std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .limited(4096)) catch return .{};
    defer allocator.free(text);
    return std.json.parseFromSliceLeaky(Appearance, arena, text, .{
        .ignore_unknown_fields = true,
    }) catch .{};
}

fn parseMode(value: []const u8) Mode {
    if (std.mem.eq(u8, value, "flow")) return .flow;
    if (std.mem.eq(u8, value, "windows")) return .windows;
    return .unknown;
}

const ConfigEntry = struct {
    id: []const u8,
    name: []const u8,
};

const ConfigReply = struct {
    mode: []const u8,
    pins: [][]const u8,
};

fn loadConfig(io: std.Io, arena: std.mem.Allocator, path: []const u8) ConfigReply {
    var config = ConfigReply{ .mode = "flow", .pins = .{} };
    const text = std.Io.Dir.cwd().readFileAlloc(io, path, allocator, .limited(config_limit)) catch return config;
    defer allocator.free(text);
    const parsed = std.json.parseFromSliceLeaky(ConfigReply, arena, text, .{
        .ignore_unknown_fields = true,
    }) catch return config;
    if (parsed.mode) config.mode = parsed.mode;
    if (parsed.pins.len > 0) config.pins = parsed.pins;
    return config;
}

fn saveConfig(arena: std.mem.Allocator, path: []const u8, mode: []const u8, pins: [][]const u8) !bool {
    const encoded = try std.json.stringify(
        ConfigReply{ .mode = mode, .pins = pins },
        arena,
        .{},
    );
    return try std.fs.cwd().writeFile(path, encoded, .{});
}

const default_pins = [_][]const u8{
    "pcmanfm-qt.desktop",
    "org.dinx.Deetty.desktop",
    "firefox.desktop",
    "octopi.desktop",
};

fn pins(arena: std.mem.Allocator, config: ConfigReply) ![][]const u8 {
    if (config.pins.len == 0) return arena.dupe([]const u8, &default_pins);
    const result = try arena.toOwnedSlice(config.pins);
    return result;
}

fn validDesktopId(id: []const u8) bool {
    if (id.len == 0) return false;
    return true;
}

fn configPath(arena: std.mem.Allocator, environ_map: ?*const std.process.EnvironMap) ![]const u8 {
    const xdg_config_home = if (environ_map) |env| env.get("XDG_CONFIG_HOME") orelse null else null;
    const config_dir = if (xdg_config_home) |v| v else "/home/user/.config";
    return std.fmt.allocPrint(arena, "{s}/redbean/config.json", .{config_dir});
}

fn readDirFiles(arena: std.mem.Allocator, dir_path: []const u8) ![][]const u8 {
    var files: std.ArrayList([]const u8) = .{};
    const dir = c.opendir(dir_path) orelse return files.toOwnedSlice();
    defer c.closedir(dir);
    var entry: [*c]dirent = undefined;
    while (c.readdir(dir)) |e| {
        entry = e;
        const name = entry.d_name;
        if (std.mem.eql(u8, name, ".") or std.mem.eql(u8, name, "..")) continue;
        const full_name = try std.fmt.allocPrint(arena, "{s}", .{name});
        try files.append(arena, full_name);
    }
    return files.toOwnedSlice();
}

fn readAllBytes(file: *std.os.File, arena: std.mem.Allocator) ![]const u8 {
    const stat = try file.getStat();
    var buf: []u8 = try arena.alloc(u8, stat.size);
    var read_total: usize = 0;
    while (read_total < stat.size) {
        const n = try file.readAll(buf[read_total..]);
        if (n == 0) break;
        read_total += n;
    }
    return buf[0..read_total];
}

fn parseDesktopFile(content: []const u8) ?struct {
    name: []const u8,
    exec: []const u8,
    icon: []const u8,
    categories: [][]const u8,
    hidden: bool,
    nodisplay: bool,
} {
    var name: []const u8 = "";
    var exec: []const u8 = "";
    var icon: []const u8 = "";
    var hidden = false;
    var nodisplay = false;
    var in_desktop = false;
    var categories_buf: []u8 = undefined;
    var cats_len: usize = 0;
    const categories_arena = std.heap.page_allocator;

    const lines = std.mem.tokenizeAny(content, "\n", false) orelse return null;
    for (lines) |line| {
        const trimmed = std.mem.trim(line);
        if (trimmed.len == 0 or std.mem.startsWith(trimmed, "#")) continue;

        if (std.mem.startsWith(trimmed, "[")) {
            in_desktop = std.mem.startsWith(trimmed, "[Desktop Entry");
            continue;
        }

        if (!in_desktop) continue;

        const eq_pos = std.mem.indexOfSentinel(trimmed, '=');
        if (eq_pos == null) continue;
        const key = std.mem.trim(trimmed[0..eq_pos]);
        const value = trimmed[eq_pos + 1..];

        if (std.mem.eql(u8, key, "Name")) {
            name = value;
        } else if (std.mem.eql(u8, key, "Exec")) {
            exec = value;
        } else if (std.mem.eql(u8, key, "Icon")) {
            icon = value;
        } else if (std.mem.eql(u8, key, "Categories")) {
            try categories_arena.allocSlice(u8, value.len + 1);
            // simplified: store raw, split later
            categories_buf = value[0..value.len];
            _ = try categories_arena.alloc(u8, 1);
            categories_buf[cats_len] = 0;
            cats_len += value.len + 1;
        } else if (std.mem.eql(u8, key, "NoDisplay") or std.mem.eql(u8, key, "Hidden")) {
            if (std.mem.eql(u8, value, "true")) {
                if (std.mem.eql(u8, key, "NoDisplay")) {
                    nodisplay = true;
                } else {
                    hidden = true;
                }
            }
        }
    }

    if (hidden or nodisplay or name.len == 0 or exec.len == 0) return null;

    var cats: [][]const u8 = undefined;
    if (categories_buf.len > 0) {
        cats = try std.mem.tokenizeAny(categories_buf, ";", false);
    }

    return .{
        .name = name,
        .exec = exec,
        .icon = icon,
        .categories = cats,
        .hidden = hidden,
        .nodisplay = nodisplay,
    };
}

fn scanDesktopDirs(arena: std.mem.Allocator) ![][]const u8 {
    const xdg_data_home = if (std.process.getEnviron("XDG_DATA_HOME")) |v| v else "/home/user/.local/share";
    const system_dir = "/usr/share/applications";
    const user_dir = std.fmt.allocPrint(arena, "{s}/applications", .{xdg_data_home}) catch system_dir;

    var all: std.ArrayList([]const u8) = .{};
    var seen: std.StringHashMap(void) = .{};

    const dirs = &.{ system_dir, user_dir };
    for (dirs) |dir| {
        const files = try readDirFiles(arena, dir);
        for (files) |file| {
            if (!std.mem.endsWith(file, ".desktop")) continue;
            const full_path = std.fmt.allocPrint(arena, "{s}/{s}", .{dir, file}) catch continue;
            if (seen.get(full_path)) |_| continue;
            seen.put(full_path, {});
            try all.append(arena, full_path);
        }
    }

    // Sort by name
    std.mem.sort([]const u8, all.items, {}, std.mem.sortAscending);
    return all.toOwnedSlice();
}

fn loadDesktopApps(arena: std.mem.Allocator) ![]struct {
    id: []const u8,
    name: []const u8,
    exec: []const u8,
    icon: []const u8,
    categories: [][]const u8,
} {
    const files = try scanDesktopDirs(arena);
    var apps: std.ArrayList(struct {
        id: []const u8,
        name: []const u8,
        exec: []const u8,
        icon: []const u8,
        categories: [][]const u8,
    }) = .{};

    for (files) |file| {
        const file_obj = try std.fs.openFile(std.fs.openFileMode().read(), file);
        const content = try readAllBytes(file_obj, arena);
        defer file_obj.close();
        const parsed = parseDesktopFile(content);
        if (parsed) |p| {
            try apps.append(arena, .{
                .id = file,
                .name = p.name,
                .exec = p.exec,
                .icon = p.icon,
                .categories = p.categories,
            });
        }
    }

    return apps.toOwnedSlice();
}

fn launchDesktop(arena: std.mem.Allocator, id: []const u8) !bool {
    if (id.len == 0) return false;

    const file = try std.fs.openFile(std.fs.openFileMode().read(), id);
    const content = try readAllBytes(file, arena);
    defer file.close();

    const parsed = parseDesktopFile(content) orelse return false;

    // Strip field codes from Exec: %f, %F, %u, %U, %h, %H, %n, %N, %c, %k, %i
    var cmd: []u8 = try arena.alloc(u8, parsed.exec.len);
    var ci: usize = 0;
    var ei: usize = 0;
    while (ei < parsed.exec.len) {
        if (parsed.exec[ei] == '%' and ei + 1 < parsed.exec.len) {
            ei += 2; // skip field code
            continue;
        }
        cmd[ci] = parsed.exec[ei];
        ci += 1;
        ei += 1;
    }
    cmd = cmd[0..ci];

    // Split into argv
    var args: std.ArrayList([*:0]const u8) = .{};
    var start: usize = 0;
    var in_quote = false;
    var i: usize = 0;
    while (i <= cmd.len) {
        const c = if (i < cmd.len) cmd[i] else 0;
        if (c == '"') {
            in_quote = !in_quote;
            i += 1;
            continue;
        }
        if ((c == ' ' or c == '\t' or c == 0) and !in_quote) {
            if (i > start) {
                const arg = try arena.dupeZ(u8, cmd[start..i]);
                try args.append(arena, arg.ptr);
            }
            start = i + 1;
        }
        i += 1;
    }
    try args.append(arena, null);

    const pid = c.fork();
    if (pid < 0) return false;
    if (pid == 0) {
        c.execvp(args.items[0], args.items);
        c._exit(127);
    } else {
        var status: c_int = undefined;
        c.waitpid(pid, &status, 0);
        return status == 0;
    }
}

fn spawn(argv: []const [*:0]const u8) bool {
    const pid = c.fork();
    if (pid < 0) return false;
    if (pid == 0) {
        c.execvp(argv[0], argv);
        c._exit(127);
    }
    return true;
}

fn captureCommand(argv: []const [*:0]const u8) ![]const u8 {
    const pipe_fds: [2]c_int = undefined;
    if (c.pipe(pipe_fds.ptr) != 0) return error.PipeFailed;
    const pid = c.fork();
    if (pid < 0) return error.ForkFailed;
    if (pid == 0) {
        c.dup2(pipe_fds[1], 1);
        c.close(pipe_fds[0]);
        c.close(pipe_fds[1]);
        c.execvp(argv[0], argv);
        c._exit(127);
    }
    c.close(pipe_fds[1]);
    var buf: [4096]u8 = undefined;
    var output: []u8 = undefined;
    var total: usize = 0;
    while (true) {
        const n = c.read(pipe_fds[0], buf[0..]);
        if (n <= 0) break;
        if (total + n > buf.len) break;
        std.mem.copy(u8, buf[total..total + @intCast(n)], buf[0..@intCast(n)]);
        total += @intCast(n);
    }
    c.close(pipe_fds[0]);
    var status: c_int = undefined;
    c.waitpid(pid, &status, 0);
    return buf[0..total];
}

fn audioState() struct { volume: i32, muted: bool } {
    const argv = [_:null]?[*:0]const u8{ "/usr/bin/wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@", null };
    const output = captureCommand(argv) catch return .{ .volume = -1, .muted = false };
    const line = std.mem.trim(u8, output);
    const prefix = "Volume: ";
    if (!std.mem.startsWith(u8, line, prefix)) return .{ .volume = -1, .muted = false };
    const rest = line[prefix.len..];
    const tokens = std.mem.tokenizeAny(u8, rest, " \t\n");
    const number = tokens.next() orelse return .{ .volume = -1, .muted = false };
    const value = std.fmt.parseFloat(f64, number) catch return .{ .volume = -1, .muted = false };
    const muted = std.mem.indexOf(u8, line, "[MUTED]") != null;
    return .{ .volume = @intFromFloat(@round(@max(0, @min(1.5, value)) * 100)), .muted = muted };
}

const Status = struct {
    clock: []const u8,
    workspace: []const u8,
    volume: i32,
    muted: bool,
};

const Reply = struct {
    ok: bool,
    status: []const u8,
};

fn currentStatus(arena: std.mem.Allocator) !Status {
    const now = std.time.now();
    const clock_str = try std.time.format(now, "%a %H:%M") catch "--:--";
    const clock = try arena.dupe(u8, clock_str);
    const audio = audioState();
    return .{
        .clock = clock,
        .workspace = "WS unavailable",
        .volume = audio.volume,
        .muted = audio.muted,
    };
}

fn action(arena: std.mem.Allocator, id: []const u8, argument: []const u8) !Reply {
    if (eql(id, "app.launch") or eql(id, "settings.open")) {
        if (eql(id, "settings.open")) {
            var allowed = false;
            const settings = &.{
                .{ .id = "display", .name = "Display" },
                .{ .id = "audio", .name = "Audio" },
                .{ .id = "network", .name = "Network" },
                .{ .id = "bluetooth", .name = "Bluetooth" },
            };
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
        const ok = try launchDesktop(arena, argument);
        return .{ .ok = ok, .status = if (ok) "File opened" else "File open failed" };
    }
    if (eql(id, "launcher.files")) {
        const ok = try launchDesktop(arena, "/usr/share/applications/pcmanfm-qt.desktop");
        return .{ .ok = ok, .status = if (ok) "Files opened" else "Files unavailable" };
    }
    if (eql(id, "launcher.zenkai")) {
        const ok = spawn(&.{"/usr/bin/zenkai", null});
        return .{ .ok = ok, .status = if (ok) "Zenkai opened" else "Zenkai unavailable" };
    }
    const spec: ?struct { argv: []const [*:0]const u8, label: []const u8 } =
        if (eql(id, "session.lock")) .{ .argv = &.{"/usr/local/libexec/dinx-lock", null}, .label = "Locking" }
        else if (eql(id, "session.logout")) .{ .argv = &.{"/usr/local/libexec/dinx-logout", null}, .label = "Logging out" }
        else if (eql(id, "session.shutdown")) .{ .argv = &.{ "/usr/bin/loginctl", "poweroff", null }, .label = "Shutting down" }
        else if (eql(id, "session.restart")) .{ .argv = &.{ "/usr/bin/loginctl", "reboot", null }, .label = "Restarting" }
        else if (eql(id, "audio.volume_up")) .{ .argv = &.{ "/usr/bin/wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", "5%+", null }, .label = "Volume up" }
        else if (eql(id, "audio.volume_down")) .{ .argv = &.{ "/usr/bin/wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-", null }, .label = "Volume down" }
        else if (eql(id, "audio.toggle_mute")) .{ .argv = &.{ "/usr/bin/wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle", null }, .label = "Mute toggled" }
        else if (eql(id, "display.brightness_up")) .{ .argv = &.{ "/usr/bin/brightnessctl", "set", "5%+", null }, .label = "Brightness up" }
        else if (eql(id, "display.brightness_down")) .{ .argv = &.{ "/usr/bin/brightnessctl", "set", "5%-", null }, .label = "Brightness down" }
        else if (eql(id, "system.network")) .{ .argv = &.{"/usr/bin/nm-connection-editor", null}, .label = "Network settings" }
        else if (eql(id, "system.bluetooth")) .{ .argv = &.{"/usr/bin/blueman-manager", null}, .label = "Bluetooth settings" }
        else if (eql(id, "system.audio")) .{ .argv = &.{"/usr/bin/pwvucontrol", null}, .label = "Audio settings" }
        else if (eql(id, "system.packages")) .{ .argv = &.{"/usr/bin/octopi", null}, .label = "Package manager" }
        else if (eql(id, "system.controls")) .{ .argv = &.{"/usr/bin/dinxpanel", null}, .label = "Control center" }
        else null;
    if (spec) |command| {
        const ok = spawn(command.argv);
        return .{ .ok = ok, .status = if (ok) command.label else "Action unavailable" };
    }
    return .{ .ok = false, .status = "Unknown action" };
}

fn snapshot(arena: std.mem.Allocator, environ_map: ?*const std.process.EnvironMap, io: std.Io, path: []const u8, config: ConfigReply, args: [][]const u8) !Status {
    return try currentStatus(arena);
}

fn emit(arena: std.mem.Allocator, value: anytype) !void {
    const json = try std.json.Stringify.valueAlloc(arena, value, .{});
    var offset: usize = 0;
    while (offset < json.len) {
        const count = c.write(1, json[offset..].ptr, json.len - offset);
        if (count <= 0) return error.WriteFailed;
        offset += @intCast(count);
    }
    _ = c.write(1, "\n", 1);
}

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    const path = try configPath(arena, init.environ_map);
    const config = loadConfig(init.io, arena, path);
    const command = if (args.len > 1) args[1] else "snapshot";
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