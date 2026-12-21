// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");
const config = @import("config");
const theme = @import("ui").theme;

// Embedded from the ISO skeleton by PKGBUILD, not a second hand-maintained config.
const shipped = @embedFile("dinx-config.toml");

test "DINX config loads desktop icons and survives first-run and Settings saves" {
    const a = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    try tmp.dir.writeFile(io, .{ .sub_path = "config.toml", .data = shipped });
    const path = try tmp.dir.realPathFileAlloc(io, "config.toml", a);
    defer a.free(path);

    {
        var loaded = try config.loader.load(path, a, io, .empty);
        defer loaded.deinit();
        try std.testing.expectEqualStrings(path, loaded.path);
        try std.testing.expect(config.loader.desktopEnabled(&loaded));
        try std.testing.expect(loaded.desktop.show_home and loaded.desktop.show_trash);
        try std.testing.expectEqual(@as(f32, 0), loaded.theme.window_border_width);
        try std.testing.expectEqualStrings("rediwm-files.desktop", loaded.compositor.default_file_manager);
        try std.testing.expectEqualStrings("rediwm-terminal.desktop", loaded.compositor.default_terminal);
    }

    inline for (.{ .classic, .canvas, .tiling }) |mode| {
        try config.setting_save.saveCompositor(a, io, path, "desktop_mode", @as(config.loader.DesktopMode, mode));
        var loaded = try config.loader.load(path, a, io, .empty);
        defer loaded.deinit();
        try std.testing.expectEqual(mode, loaded.compositor.desktop_mode);
        try std.testing.expect(config.loader.desktopEnabled(&loaded));
    }
    try config.setting_save.saveCompositor(a, io, path, "default_terminal", "custom-terminal.desktop");
    try config.setting_save.saveInput(a, io, path, "natural_scroll", true);
    try config.setting_save.saveRegion(a, io, path, "language", "en_US.UTF-8");
    try config.setting_save.saveDesktop(a, io, path, "show_home", false);
    {
        var loaded = try config.loader.load(path, a, io, .empty);
        defer loaded.deinit();
        try std.testing.expectEqualStrings("custom-terminal.desktop", loaded.compositor.default_terminal);
        try std.testing.expect(loaded.input.natural_scroll);
        try std.testing.expectEqualStrings("en_US.UTF-8", loaded.region.language);
        try std.testing.expect(config.loader.desktopEnabled(&loaded));
        try std.testing.expect(!loaded.desktop.show_home and loaded.desktop.show_trash);
        try std.testing.expectEqual(@as(f32, 0), loaded.theme.window_border_width);
    }
    try config.setting_save.saveInput(a, io, path, "natural_scroll", false);
    var reloaded = try config.loader.load(path, a, io, .empty);
    defer reloaded.deinit();
    try std.testing.expect(!reloaded.input.natural_scroll);
}

test "borderless themes are valid without weakening the remaining border bounds" {
    var values: theme.Theme = .{};
    try theme.applyKey(std.testing.allocator, &values, "window_border_width", "0");
    try std.testing.expectEqual(@as(f32, 0), values.window_border_width);
    try theme.applyKey(std.testing.allocator, &values, "window_border_width", "1");
    try std.testing.expectEqual(@as(f32, 1), values.window_border_width);
    try std.testing.expectError(error.InvalidSize, theme.applyKey(std.testing.allocator, &values, "window_border_width", "-1"));
    try std.testing.expectError(error.InvalidSize, theme.applyKey(std.testing.allocator, &values, "window_border_width", "17"));
}
