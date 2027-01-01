// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");
const c = @import("c");

const allocator = std.heap.c_allocator;

const version_string = "0.2.0";
const app_id = "com.dinx.FirstRun";
const window_title = "DINX | Configuração inicial / Initial setup";


const Language = enum {
    en_us,
    pt_br,
    fr,
    de,
    nl,
    da,
    pt_pt,
    es,
    it,
    en_gb,
    uk,
    ja,
    zh_cn,
    zh_tw,
};
// Country, time zone and locale choices come from the same system databases
// Calamares reads (tzdata's iso3166.tab/zone.tab and glibc's SUPPORTED list).
// Languages stay restricted to the EuroOffice lean set above, so locales are
// only offered for those languages. A built-in table keeps the wizard usable
// when the databases are missing from a stripped image.
const Country = struct { code: [2]u8, name: [:0]const u8 };
const Zone = struct { code: [2]u8, tz: [:0]const u8 };

var countries: []Country = &.{};
var zones: []Zone = &.{};
var supported_locales: []const [:0]const u8 = &.{};
var data_loaded = false;

const fallback_zones = [_]Zone{
    .{ .code = "US".*, .tz = "America/New_York" },
    .{ .code = "US".*, .tz = "America/Chicago" },
    .{ .code = "US".*, .tz = "America/Denver" },
    .{ .code = "US".*, .tz = "America/Los_Angeles" },
    .{ .code = "US".*, .tz = "America/Anchorage" },
    .{ .code = "US".*, .tz = "Pacific/Honolulu" },
    .{ .code = "BR".*, .tz = "America/Sao_Paulo" },
    .{ .code = "BR".*, .tz = "America/Manaus" },
    .{ .code = "BR".*, .tz = "America/Rio_Branco" },
    .{ .code = "BR".*, .tz = "America/Noronha" },
    .{ .code = "FR".*, .tz = "Europe/Paris" },
    .{ .code = "DE".*, .tz = "Europe/Berlin" },
    .{ .code = "NL".*, .tz = "Europe/Amsterdam" },
    .{ .code = "DK".*, .tz = "Europe/Copenhagen" },
    .{ .code = "PT".*, .tz = "Europe/Lisbon" },
    .{ .code = "PT".*, .tz = "Atlantic/Madeira" },
    .{ .code = "PT".*, .tz = "Atlantic/Azores" },
    .{ .code = "ES".*, .tz = "Europe/Madrid" },
    .{ .code = "ES".*, .tz = "Atlantic/Canary" },
    .{ .code = "IT".*, .tz = "Europe/Rome" },
    .{ .code = "GB".*, .tz = "Europe/London" },
    .{ .code = "UA".*, .tz = "Europe/Kyiv" },
    .{ .code = "JP".*, .tz = "Asia/Tokyo" },
    .{ .code = "CN".*, .tz = "Asia/Shanghai" },
    .{ .code = "CN".*, .tz = "Asia/Urumqi" },
    .{ .code = "TW".*, .tz = "Asia/Taipei" },
};

fn readWholeFile(path: [*:0]const u8) ?[]const u8 {
    var contents: [*c]u8 = null;
    var length: c.gsize = 0;
    var failure: ?*c.GError = null;
    if (c.g_file_get_contents(path, &contents, &length, &failure) == 0) {
        if (failure) |value| c.g_error_free(value);
        return null;
    }
    return contents[0..length];
}

fn freeFile(data: []const u8) void {
    c.g_free(@ptrCast(@constCast(data.ptr)));
}

fn validCode(code: []const u8) bool {
    return code.len == 2 and std.ascii.isUpper(code[0]) and std.ascii.isUpper(code[1]);
}

/// Values reach TZ, Calamares and jq-validated JSON, so only the tzdata
/// character set is accepted.
fn validZoneName(name: []const u8) bool {
    if (name.len == 0 or name.len > 64 or name[0] == '/') return false;
    for (name) |ch| {
        if (!(std.ascii.isAlphanumeric(ch) or ch == '_' or ch == '-' or ch == '+' or ch == '/')) return false;
    }
    return true;
}

fn validLocaleName(name: []const u8) bool {
    if (name.len < 8 or name.len > 32 or !std.mem.endsWith(u8, name, ".UTF-8")) return false;
    for (name) |ch| {
        if (!(std.ascii.isAlphanumeric(ch) or ch == '_' or ch == '.' or ch == '-' or ch == '@')) return false;
    }
    return true;
}

fn countryLess(_: void, a: Country, b: Country) bool {
    return std.ascii.lessThanIgnoreCase(a.name, b.name);
}

fn zoneLess(_: void, a: Zone, b: Zone) bool {
    const by_code = std.mem.order(u8, &a.code, &b.code);
    if (by_code != .eq) return by_code == .lt;
    return std.mem.order(u8, a.tz, b.tz) == .lt;
}

fn hasZone(list: []const Zone, code: [2]u8) bool {
    for (list) |zone| {
        if (std.mem.eql(u8, &zone.code, &code)) return true;
    }
    return false;
}

fn loadData() void {
    if (data_loaded) return;
    data_loaded = true;

    var zone_list: std.ArrayList(Zone) = .empty;
    if (readWholeFile("/usr/share/zoneinfo/zone.tab")) |data| {
        defer freeFile(data);
        var lines = std.mem.splitScalar(u8, data, '\n');
        while (lines.next()) |line| {
            if (line.len == 0 or line[0] == '#') continue;
            var fields = std.mem.splitScalar(u8, line, '\t');
            const code = fields.next() orelse continue;
            _ = fields.next() orelse continue;
            const name = fields.next() orelse continue;
            if (!validCode(code) or !validZoneName(name)) continue;
            const owned = std.fmt.allocPrintSentinel(allocator, "{s}", .{name}, 0) catch continue;
            zone_list.append(allocator, .{ .code = .{ code[0], code[1] }, .tz = owned }) catch continue;
        }
    }
    if (zone_list.items.len == 0) zone_list.appendSlice(allocator, &fallback_zones) catch {};
    std.mem.sort(Zone, zone_list.items, {}, zoneLess);
    zones = zone_list.items;

    var country_list: std.ArrayList(Country) = .empty;
    if (readWholeFile("/usr/share/zoneinfo/iso3166.tab")) |data| {
        defer freeFile(data);
        var lines = std.mem.splitScalar(u8, data, '\n');
        while (lines.next()) |line| {
            if (line.len == 0 or line[0] == '#') continue;
            var fields = std.mem.splitScalar(u8, line, '\t');
            const code = fields.next() orelse continue;
            const name = fields.next() orelse continue;
            if (!validCode(code) or name.len == 0) continue;
            const pair: [2]u8 = .{ code[0], code[1] };
            if (!hasZone(zones, pair)) continue;
            const owned = std.fmt.allocPrintSentinel(allocator, "{s}", .{name}, 0) catch continue;
            country_list.append(allocator, .{ .code = pair, .name = owned }) catch continue;
        }
    }
    // Zones whose country has no name entry still need a country row.
    for (zones) |zone| {
        var known = false;
        for (country_list.items) |country| {
            if (std.mem.eql(u8, &country.code, &zone.code)) {
                known = true;
                break;
            }
        }
        if (known) continue;
        const owned = std.fmt.allocPrintSentinel(allocator, "{s}", .{&zone.code}, 0) catch continue;
        country_list.append(allocator, .{ .code = zone.code, .name = owned }) catch continue;
    }
    std.mem.sort(Country, country_list.items, {}, countryLess);
    countries = country_list.items;

    var locale_list: std.ArrayList([:0]const u8) = .empty;
    if (readWholeFile("/usr/share/i18n/SUPPORTED")) |data| {
        defer freeFile(data);
        var lines = std.mem.splitScalar(u8, data, '\n');
        while (lines.next()) |line| {
            if (line.len == 0 or line[0] == '#') continue;
            var fields = std.mem.splitScalar(u8, line, ' ');
            const name = fields.next() orelse continue;
            const charset = fields.next() orelse continue;
            if (!std.mem.eql(u8, std.mem.trim(u8, charset, " \r"), "UTF-8")) continue;
            if (!validLocaleName(name)) continue;
            const owned = std.fmt.allocPrintSentinel(allocator, "{s}", .{name}, 0) catch continue;
            locale_list.append(allocator, owned) catch continue;
        }
    }
    supported_locales = locale_list.items;
}

fn zoneKnown(name: []const u8) ?[:0]const u8 {
    loadData();
    for (zones) |zone| {
        if (std.mem.eql(u8, zone.tz, name)) return zone.tz;
    }
    return null;
}

fn languageLocalePrefix(language: Language) []const u8 {
    return switch (language) {
        .en_us, .en_gb => "en_",
        .pt_br, .pt_pt => "pt_",
        .fr => "fr_",
        .de => "de_",
        .nl => "nl_",
        .da => "da_",
        .es => "es_",
        .it => "it_",
        .uk => "uk_",
        .ja => "ja_",
        .zh_cn, .zh_tw => "zh_",
    };
}

fn defaultLocale(language: Language) [:0]const u8 {
    return (Selections{ .language = language }).defaultLocale();
}

/// Locales offered for a language: its default first, then every other
/// supported UTF-8 locale of the same language family.
fn localesFor(language: Language) ![]const [:0]const u8 {
    loadData();
    var list: std.ArrayList([:0]const u8) = .empty;
    errdefer list.deinit(allocator);
    const default_locale = defaultLocale(language);
    try list.append(allocator, default_locale);
    const prefix = languageLocalePrefix(language);
    for (supported_locales) |name| {
        if (!std.mem.startsWith(u8, name, prefix)) continue;
        if (std.mem.eql(u8, name, default_locale)) continue;
        try list.append(allocator, name);
    }
    return list.toOwnedSlice(allocator);
}

fn localeKnown(name: []const u8, language: Language) ?[:0]const u8 {
    const list = localesFor(language) catch return null;
    defer allocator.free(list);
    for (list) |candidate| {
        if (std.mem.eql(u8, candidate, name)) return candidate;
    }
    return null;
}

fn defaultTimezone(language: Language) []const u8 {
    return switch (language) {
        .en_us => "America/New_York",
        .pt_br => "America/Sao_Paulo",
        .fr => "Europe/Paris",
        .de => "Europe/Berlin",
        .nl => "Europe/Amsterdam",
        .da => "Europe/Copenhagen",
        .pt_pt => "Europe/Lisbon",
        .es => "Europe/Madrid",
        .it => "Europe/Rome",
        .en_gb => "Europe/London",
        .uk => "Europe/Kyiv",
        .ja => "Asia/Tokyo",
        .zh_cn => "Asia/Shanghai",
        .zh_tw => "Asia/Taipei",
    };
}

fn zoneAt(code: [2]u8, position: usize) ?[:0]const u8 {
    var seen: usize = 0;
    for (zones) |zone| {
        if (!std.mem.eql(u8, &zone.code, &code)) continue;
        if (seen == position) return zone.tz;
        seen += 1;
    }
    return null;
}
const Bar = enum { top, bottom };
const Dock = enum { none, top, bottom, left, right };
const Variant = enum { light, dark };
const Corners = enum { rounded, square };
const DesktopMode = enum { classic, canvas, tiling };
const page_names = [_][*:0]const u8{ "language", "location", "bar", "dock", "appearance", "desktop" };

const Selections = struct {
    language: Language = .pt_br,
    tz: []const u8 = "America/Sao_Paulo",
    locale_override: ?[]const u8 = null,
    bar: Bar = .bottom,
    dock: Dock = .none,
    dock_auto_hide: bool = true,
    dock_reserve_space: bool = false,
    variant: Variant = .dark,
    corners: Corners = .square,
    desktop_mode: DesktopMode = .classic,

    fn languageCode(self: Selections) []const u8 {
        return switch (self.language) {
            .en_us => "en-US",
            .pt_br => "pt-BR",
            .fr => "fr",
            .de => "de",
            .nl => "nl",
            .da => "da",
            .pt_pt => "pt-PT",
            .es => "es",
            .it => "it",
            .en_gb => "en-GB",
            .uk => "uk",
            .ja => "ja",
            .zh_cn => "zh-CN",
            .zh_tw => "zh-TW",
        };
    }

    fn locale(self: Selections) []const u8 {
        return self.locale_override orelse self.defaultLocale();
    }

    fn defaultLocale(self: Selections) [:0]const u8 {
        return switch (self.language) {
            .en_us => "en_US.UTF-8",
            .pt_br => "pt_BR.UTF-8",
            .fr => "fr_FR.UTF-8",
            .de => "de_DE.UTF-8",
            .nl => "nl_NL.UTF-8",
            .da => "da_DK.UTF-8",
            .pt_pt => "pt_PT.UTF-8",
            .es => "es_ES.UTF-8",
            .it => "it_IT.UTF-8",
            .en_gb => "en_GB.UTF-8",
            .uk => "uk_UA.UTF-8",
            .ja => "ja_JP.UTF-8",
            .zh_cn => "zh_CN.UTF-8",
            .zh_tw => "zh_TW.UTF-8",
        };
    }

    fn timezone(self: Selections) []const u8 {
        return self.tz;
    }

    fn keyboard(self: Selections) []const u8 {
        return switch (self.language) {
            .en_us => "us",
            .pt_br => "br",
            .fr => "fr",
            .de => "de",
            .nl => "nl",
            .da => "dk",
            .pt_pt => "pt",
            .es => "es",
            .it => "it",
            .en_gb => "gb",
            .uk => "ua",
            .ja => "jp",
            .zh_cn => "cn",
            .zh_tw => "tw",
        };
    }

    fn barName(self: Selections) []const u8 {
        return switch (self.bar) {
            .top => "top",
            .bottom => "bottom",
        };
    }


    fn dockName(self: Selections) []const u8 {
        return @tagName(self.dock);
    }

    fn appearanceJson(self: Selections) ![]u8 {
        return std.fmt.allocPrint(allocator,
            \\{{"version":1,"language":"{s}","locale":"{s}","timezone":"{s}","keyboard":"{s}","theme":"adw-gtk3","variant":"{s}","corners":"{s}","desktop_mode":"{s}","bar":"{s}","dock":"{s}","dock_auto_hide":{},"dock_reserve_space":{}}}
        , .{
            self.languageCode(),
            self.locale(),
            self.timezone(),
            self.keyboard(),
            @tagName(self.variant),
            @tagName(self.corners),
            @tagName(self.desktop_mode),
            self.barName(),
            self.dockName(),
            self.dock_auto_hide,
            self.dock_reserve_space,
        });
    }

    fn installerPreferencesJson(self: Selections) ![]u8 {
        return std.fmt.allocPrint(allocator,
            \\{{"version":1,"language":"{s}","locale":"{s}","timezone":"{s}","keyboard":"{s}"}}
        , .{ self.languageCode(), self.locale(), self.timezone(), self.keyboard() });
    }
};

// Presets may only select values from this fixed vocabulary. Anything a
// hand-edited file fails to match keeps the DINX default. The custom theme
// family is preserved rather than selected by the wizard.
fn parseLanguage(value: []const u8) ?Language {
    if (std.mem.eql(u8, value, "en-US")) return .en_us;
    if (std.mem.eql(u8, value, "pt-BR")) return .pt_br;
    if (std.mem.eql(u8, value, "fr")) return .fr;
    if (std.mem.eql(u8, value, "de")) return .de;
    if (std.mem.eql(u8, value, "nl")) return .nl;
    if (std.mem.eql(u8, value, "da")) return .da;
    if (std.mem.eql(u8, value, "pt-PT")) return .pt_pt;
    if (std.mem.eql(u8, value, "es")) return .es;
    if (std.mem.eql(u8, value, "it")) return .it;
    if (std.mem.eql(u8, value, "en-GB")) return .en_gb;
    if (std.mem.eql(u8, value, "uk")) return .uk;
    if (std.mem.eql(u8, value, "ja")) return .ja;
    if (std.mem.eql(u8, value, "zh-CN")) return .zh_cn;
    if (std.mem.eql(u8, value, "zh-TW")) return .zh_tw;
    return null;
}

fn parseBar(value: []const u8) ?Bar {
    if (std.mem.eql(u8, value, "top")) return .top;
    if (std.mem.eql(u8, value, "bottom")) return .bottom;
    return null;
}


fn parseDock(value: []const u8) ?Dock {
    inline for ([_]Dock{ .none, .top, .bottom, .left, .right }) |edge| {
        if (std.mem.eql(u8, value, @tagName(edge))) return edge;
    }
    return null;
}

fn presetBool(root: std.json.Value, key: []const u8) ?bool {
    if (root != .object) return null;
    const value = root.object.get(key) orelse return null;
    if (value != .bool) return null;
    return value.bool;
}

fn presetString(root: std.json.Value, key: []const u8) ?[]const u8 {
    if (root != .object) return null;
    const item = root.object.get(key) orelse return null;
    if (item != .string) return null;
    return item.string;
}

fn applyPreset(root: std.json.Value, selections: *Selections) void {
    if (presetString(root, "language")) |value| {
        if (parseLanguage(value)) |parsed| selections.language = parsed;
    }
    if (presetString(root, "locale")) |value| {
        if (localeKnown(value, selections.language)) |parsed| selections.locale_override = parsed;
    }
    if (presetString(root, "timezone")) |value| {
        if (zoneKnown(value)) |parsed| selections.tz = parsed;
    }
    if (presetString(root, "bar")) |value| {
        if (parseBar(value)) |parsed| selections.bar = parsed;
    }
    if (presetString(root, "dock")) |value| {
        if (parseDock(value)) |parsed| selections.dock = parsed;
    }
    if (presetString(root, "variant")) |value| {
        if (std.meta.stringToEnum(Variant, value)) |parsed| selections.variant = parsed;
    }
    if (presetString(root, "corners")) |value| {
        if (std.meta.stringToEnum(Corners, value)) |parsed| selections.corners = parsed;
    }
    if (presetString(root, "desktop_mode")) |value| {
        if (std.meta.stringToEnum(DesktopMode, value)) |parsed| selections.desktop_mode = parsed;
    }
    if (presetBool(root, "dock_auto_hide")) |value| selections.dock_auto_hide = value;
    if (presetBool(root, "dock_reserve_space")) |value| selections.dock_reserve_space = value;
}

const Paths = struct {
    marker: []const u8,
    appearance: []const u8,
    installer_preferences: []const u8,
};

/// Absolute environment values only: a relative or empty base has no safe
/// meaning for a config directory, and the caller falls back to exit 0.
fn envAbsolute(environ: *std.process.Environ.Map, key: []const u8) ?[]const u8 {
    const value = environ.get(key) orelse return null;
    if (value.len == 0 or value[0] != '/') return null;
    return value;
}

fn join(allocator_to_use: std.mem.Allocator, base: []const u8, suffix: []const u8) ?[]const u8 {
    return std.fmt.allocPrint(allocator_to_use, "{s}{s}", .{ base, suffix }) catch null;
}

/// `${XDG_CONFIG_HOME:-$HOME/.config}` and the matching state-home rule; no
/// usable base means there is nowhere private to write, so nothing happens.
fn resolvePaths(environ: *std.process.Environ.Map) ?Paths {
    const arena = environ.allocator;
    const home = envAbsolute(environ, "HOME");
    const config_home: []const u8 = envAbsolute(environ, "XDG_CONFIG_HOME") orelse
        (if (home) |base| join(arena, base, "/.config") orelse return null else return null);
    const state_home: []const u8 = envAbsolute(environ, "XDG_STATE_HOME") orelse
        (if (home) |base| join(arena, base, "/.local/state") orelse return null else return null);
    return .{
        .marker = join(arena, state_home, "/dinx/desktop-first-run-complete") orelse return null,
        .appearance = join(arena, config_home, "/dinx/appearance.json") orelse return null,
        .installer_preferences = join(arena, config_home, "/dinx/installer-preferences.json") orelse return null,
    };
}

/// Every failure path exits 0: the DINX desktop must always come up, with
/// defaults, even when the wizard has no display or no writable config home.
fn finishOk() noreturn {
    std.process.exit(0);
}

fn stdoutWrite(io: std.Io, text: []const u8) void {
    var buffer: [4096]u8 = undefined;
    var writer = std.Io.File.stdout().writerStreaming(io, &buffer);
    writer.interface.writeAll(text) catch return;
    writer.interface.flush() catch {};
}

fn pathExists(io: std.Io, absolute_path: []const u8) bool {
    std.Io.Dir.accessAbsolute(io, absolute_path, .{}) catch return false;
    return true;
}

fn isReadable(io: std.Io, absolute_path: []const u8) bool {
    std.Io.Dir.accessAbsolute(io, absolute_path, .{ .read = true }) catch return false;
    return true;
}

fn createOneDir(io: std.Io, absolute_path: []const u8) void {
    if (pathExists(io, absolute_path)) return;
    std.Io.Dir.createDirAbsolute(io, absolute_path, std.Io.Dir.Permissions.fromMode(0o700)) catch return;
    // mkdir obeys the process umask, so the private mode is re-applied.
    std.Io.Dir.setFilePermissions(.cwd(), io, absolute_path, std.Io.Dir.Permissions.fromMode(0o700), .{}) catch {};
}

fn ensurePrivateDir(io: std.Io, absolute_path: []const u8) void {
    var index: usize = 1;
    while (index < absolute_path.len) : (index += 1) {
        if (absolute_path[index] != '/') continue;
        createOneDir(io, absolute_path[0..index]);
    }
    createOneDir(io, absolute_path);
}

/// Owner-only atomic write: a 0600 temporary file is chmod'ed (the same effect
/// as `umask 077`) and renamed over the target, never clobbering on failure.
fn writePrivateFileAtomic(io: std.Io, absolute_path: []const u8, data: []const u8) void {
    const directory = std.fs.path.dirname(absolute_path) orelse return;
    ensurePrivateDir(io, directory);
    const temporary = std.fmt.allocPrint(allocator, "{s}.tmp.{d}", .{ absolute_path, std.c.getpid() }) catch return;
    defer allocator.free(temporary);
    const file = std.Io.Dir.createFileAbsolute(io, temporary, .{
        .truncate = true,
        .permissions = std.Io.Dir.Permissions.fromMode(0o600),
    }) catch return;
    defer file.close(io);
    file.writeStreamingAll(io, data) catch {
        std.Io.Dir.deleteFileAbsolute(io, temporary) catch {};
        return;
    };
    file.setPermissions(io, std.Io.Dir.Permissions.fromMode(0o600)) catch {
        std.Io.Dir.deleteFileAbsolute(io, temporary) catch {};
        return;
    };
    std.Io.Dir.renameAbsolute(temporary, absolute_path, io) catch {
        std.Io.Dir.deleteFileAbsolute(io, temporary) catch {};
        return;
    };
}

/// Only wizard-owned inputs may change in an existing appearance record.
/// Preserve custom themes and unknown keys; leave unchanged records intact.
fn writeAppearance(io: std.Io, path: []const u8, selections: Selections) void {
    if (std.Io.Dir.readFileAlloc(.cwd(), io, path, allocator, .limited(64 * 1024))) |existing| {
        defer allocator.free(existing);
        if (std.json.parseFromSlice(std.json.Value, allocator, existing, .{})) |value| {
            var parsed = value;
            defer parsed.deinit();
            if (parsed.value == .object) {
                const fields = .{
                    .{ "language", selections.languageCode() },
                    .{ "locale", selections.locale() },
                    .{ "timezone", selections.timezone() },
                    .{ "keyboard", selections.keyboard() },
                    .{ "bar", selections.barName() },
                    .{ "dock", selections.dockName() },
                    .{ "variant", @tagName(selections.variant) },
                    .{ "corners", @tagName(selections.corners) },
                    .{ "desktop_mode", @tagName(selections.desktop_mode) },
                };
                var changed = false;
                inline for (fields) |field| {
                    const previous = presetString(parsed.value, field[0]);
                    if (previous == null or !std.mem.eql(u8, previous.?, field[1])) {
                        parsed.value.object.put(parsed.arena.allocator(), field[0], .{ .string = field[1] }) catch return;
                        changed = true;
                    }
                }
                const booleans = .{
                    .{ "dock_auto_hide", selections.dock_auto_hide },
                    .{ "dock_reserve_space", selections.dock_reserve_space },
                };
                inline for (booleans) |field| {
                    const previous = presetBool(parsed.value, field[0]);
                    if (previous == null or previous.? != field[1]) {
                        parsed.value.object.put(parsed.arena.allocator(), field[0], .{ .bool = field[1] }) catch return;
                        changed = true;
                    }
                }
                if (!changed) return;
                const json = std.json.Stringify.valueAlloc(allocator, parsed.value, .{}) catch return;
                defer allocator.free(json);
                writePrivateFileAtomic(io, path, json);
                return;
            }
        } else |_| {}
    } else |_| {
        // An existing but unreadable record is not a request to replace it.
        if (pathExists(io, path)) return;
    }
    const json = selections.appearanceJson() catch return;
    defer allocator.free(json);
    writePrivateFileAtomic(io, path, json);
}

fn appearanceSelectionsMatch(io: std.Io, path: []const u8, selections: Selections) bool {
    const data = std.Io.Dir.readFileAlloc(.cwd(), io, path, allocator, .limited(64 * 1024)) catch return false;
    defer allocator.free(data);
    var parsed = std.json.parseFromSlice(std.json.Value, allocator, data, .{}) catch return false;
    defer parsed.deinit();
    const fields = .{
        .{ "language", selections.languageCode() },
        .{ "locale", selections.locale() },
        .{ "timezone", selections.timezone() },
        .{ "keyboard", selections.keyboard() },
        .{ "bar", selections.barName() },
        .{ "dock", selections.dockName() },
        .{ "variant", @tagName(selections.variant) },
        .{ "corners", @tagName(selections.corners) },
        .{ "desktop_mode", @tagName(selections.desktop_mode) },
    };
    inline for (fields) |field| {
        const saved = presetString(parsed.value, field[0]) orelse return false;
        if (!std.mem.eql(u8, saved, field[1])) return false;
    }
    return (presetBool(parsed.value, "dock_auto_hide") orelse return false) == selections.dock_auto_hide and
        (presetBool(parsed.value, "dock_reserve_space") orelse return false) == selections.dock_reserve_space;
}

fn applyRediwmBar(bar: Bar) void {
    const override = c.g_getenv("DINX_FIRST_RUN_BAR_HELPER");
    const helper: [*:0]const u8 = if (override != null and override[0] == '/')
        @ptrCast(override)
    else
        "/usr/libexec/dinx-first-run/apply-rediwm-bar";
    const position: [*:0]const u8 = if (bar == .top) "top" else "bottom";
    var args = [_:null]?[*:0]u8{ @constCast(helper), @constCast(position), null };
    var status: c.gint = 0;
    var err: ?*c.GError = null;
    defer if (err) |failure| c.g_error_free(failure);
    if (c.g_spawn_sync(null, @ptrCast(&args), null, c.G_SPAWN_DEFAULT, null, null, null, null, &status, &err) == 0 or
        c.g_spawn_check_wait_status(status, &err) == 0)
    {
        std.log.warn("RediWM taskbar position was saved, but the live config could not be updated", .{});
    }
}

fn applyDock() void {
    const override = c.g_getenv("DINX_FIRST_RUN_DOCK_HELPER");
    const helper: [*:0]const u8 = if (override != null and override[0] == '/')
        @ptrCast(override)
    else
        "/usr/bin/dinx-dockctl";
    var args = [_:null]?[*:0]u8{ @constCast(helper), @constCast("apply"), null };
    var status: c.gint = 0;
    var err: ?*c.GError = null;
    defer if (err) |failure| c.g_error_free(failure);
    if (c.g_spawn_sync(null, @ptrCast(&args), null, c.G_SPAWN_DEFAULT, null, null, null, null, &status, &err) == 0 or
        c.g_spawn_check_wait_status(status, &err) == 0)
    {
        std.log.warn("Dock settings were saved, but the live dock could not be updated", .{});
    }
}

fn applyRediwmAppearance() void {
    const override = c.g_getenv("DINX_FIRST_RUN_APPEARANCE_HELPER");
    const helper: [*:0]const u8 = if (override != null and override[0] == '/')
        @ptrCast(override)
    else
        "/usr/libexec/dinx-first-run/apply-rediwm-appearance";
    var args = [_:null]?[*:0]u8{ @constCast(helper), null };
    var status: c.gint = 0;
    var err: ?*c.GError = null;
    defer if (err) |failure| c.g_error_free(failure);
    if (c.g_spawn_sync(null, @ptrCast(&args), null, c.G_SPAWN_DEFAULT, null, null, null, null, &status, &err) == 0 or
        c.g_spawn_check_wait_status(status, &err) == 0)
    {
        std.log.warn("Appearance was saved, but the live desktop could not be updated", .{});
    }
}

fn applyFirstRunTheme(variant: Variant) void {
    c.adw_style_manager_set_color_scheme(
        c.adw_style_manager_get_default(),
        if (variant == .dark) c.ADW_COLOR_SCHEME_FORCE_DARK else c.ADW_COLOR_SCHEME_FORCE_LIGHT,
    );
}


fn languageFromIndex(index: c.guint) Language {
    return switch (index) {
        0 => .en_us,
        1 => .pt_br,
        2 => .fr,
        3 => .de,
        4 => .nl,
        5 => .da,
        6 => .pt_pt,
        7 => .es,
        8 => .it,
        9 => .en_gb,
        10 => .uk,
        11 => .ja,
        12 => .zh_cn,
        13 => .zh_tw,
        else => .pt_br,
    };
}

fn languageIndex(language: Language) c.guint {
    return @intCast(@intFromEnum(language));
}

const App = struct {
    application: *c.AdwApplication,
    io: std.Io,
    paths: Paths,
    selections: Selections = .{},
    settled: bool = false,
    window_ready: bool = false,
    stack: ?*c.GtkStack = null,
    language_dropdown: ?*c.GtkDropDown = null,
    locale_dropdown: ?*c.GtkDropDown = null,
    country_dropdown: ?*c.GtkDropDown = null,
    tz_dropdown: ?*c.GtkDropDown = null,
    programmatic: bool = false,
    tz_touched: bool = false,
    bar_top_button: ?*c.GtkCheckButton = null,
    bar_bottom_button: ?*c.GtkCheckButton = null,
    dock_enabled_button: ?*c.GtkCheckButton = null,
    dock_edge_dropdown: ?*c.GtkDropDown = null,
    dock_auto_hide_button: ?*c.GtkCheckButton = null,
    dock_reserve_button: ?*c.GtkCheckButton = null,
    variant_dropdown: ?*c.GtkDropDown = null,
    corners_dropdown: ?*c.GtkDropDown = null,
    desktop_dropdown: ?*c.GtkDropDown = null,
    appearance_preview: ?*c.GtkWidget = null,
    desktop_description: ?*c.GtkLabel = null,
    page_index: usize = 0,
    progress_label: ?*c.GtkLabel = null,
    progress_bar: ?*c.GtkProgressBar = null,
    back_button: ?*c.GtkWidget = null,
    next_button: ?*c.GtkButton = null,

    /// Reads the live widget state into the selection record.
    fn collect(self: *App) void {
        if (self.language_dropdown) |dropdown| {
            const chosen = languageFromIndex(c.gtk_drop_down_get_selected(dropdown));
            if (chosen != self.selections.language) self.selections.locale_override = null;
            self.selections.language = chosen;
        }
        if (self.locale_dropdown) |dropdown| {
            if (localesFor(self.selections.language)) |list| {
                defer allocator.free(list);
                const index: usize = @intCast(c.gtk_drop_down_get_selected(dropdown));
                if (index < list.len) self.selections.locale_override = list[index];
            } else |_| {}
        }
        if (self.country_dropdown) |country_dd| {
            if (self.tz_dropdown) |zone_dd| {
                const country_index: usize = @intCast(c.gtk_drop_down_get_selected(country_dd));
                const zone_index: usize = @intCast(c.gtk_drop_down_get_selected(zone_dd));
                if (country_index < countries.len) {
                    if (zoneAt(countries[country_index].code, zone_index)) |zone| self.selections.tz = zone;
                }
            }
        }
        if (self.bar_top_button) |button| {
            self.selections.bar = if (c.gtk_check_button_get_active(button) != 0) .top else .bottom;
        }
        if (self.dock_enabled_button) |button| {
            if (c.gtk_check_button_get_active(button) == 0) {
                self.selections.dock = .none;
            } else if (self.dock_edge_dropdown) |dropdown| {
                self.selections.dock = switch (c.gtk_drop_down_get_selected(dropdown)) {
                    0 => .top,
                    1 => .bottom,
                    2 => .left,
                    else => .right,
                };
            }
        }
        if (self.dock_auto_hide_button) |button| self.selections.dock_auto_hide = c.gtk_check_button_get_active(button) != 0;
        if (self.dock_reserve_button) |button| self.selections.dock_reserve_space = c.gtk_check_button_get_active(button) != 0;
        self.collectAppearance();
        self.collectDesktop();
    }

    fn collectAppearance(self: *App) void {
        if (self.variant_dropdown) |dropdown| self.selections.variant = if (c.gtk_drop_down_get_selected(dropdown) == 0) .light else .dark;
        if (self.corners_dropdown) |dropdown| self.selections.corners = if (c.gtk_drop_down_get_selected(dropdown) == 0) .rounded else .square;
    }

    fn collectDesktop(self: *App) void {
        if (self.desktop_dropdown) |dropdown| {
            self.selections.desktop_mode = switch (c.gtk_drop_down_get_selected(dropdown)) {
                1 => .canvas,
                2 => .tiling,
                else => .classic,
            };
        }
    }

    /// Persists session and installer inputs, then leaves the completion marker
    /// so the first-run wizard never nags a second time.
    fn commit(self: *App, selections: Selections, update_existing: bool) void {
        if (self.settled) return;
        self.settled = true;
        if (update_existing or !pathExists(self.io, self.paths.appearance)) {
            writeAppearance(self.io, self.paths.appearance, selections);
        }
        // Only an explicit Apply (or preset) changes the live desktop.
        // Closing or skipping must leave an existing compositor choice alone.
        if (update_existing and appearanceSelectionsMatch(self.io, self.paths.appearance, selections)) {
            applyRediwmBar(selections.bar);
            applyRediwmAppearance();
            applyDock();
        }
        if (!pathExists(self.io, self.paths.installer_preferences)) {
            const installer_selections = if (update_existing)
                selections
            else
                readSelections(self.io, self.paths.appearance) orelse selections;
            if (installer_selections.installerPreferencesJson()) |json| {
                defer allocator.free(json);
                writePrivateFileAtomic(self.io, self.paths.installer_preferences, json);
            } else |_| {}
        }
        writePrivateFileAtomic(self.io, self.paths.marker, "");
    }

    fn gotoPage(self: *App, name: [*:0]const u8) void {
        if (self.stack) |stack| c.gtk_stack_set_visible_child_name(stack, name);
        const page = std.mem.span(name);
        for (page_names, 0..) |candidate, index| {
            if (std.mem.eql(u8, page, std.mem.span(candidate))) {
                self.page_index = index;
                break;
            }
        }
        if (self.progress_label) |label| {
            const step: [*:0]const u8 = switch (self.page_index) {
                0 => "01 / 06  ·  IDIOMA / LANGUAGE",
                1 => "02 / 06  ·  LOCALIZAÇÃO / LOCATION",
                2 => "03 / 06  ·  BARRA / TASKBAR",
                3 => "04 / 06  ·  DOCK",
                4 => "05 / 06  ·  APARÊNCIA / APPEARANCE",
                else => "06 / 06  ·  ÁREA DE TRABALHO / DESKTOP",
            };
            c.gtk_label_set_text(label, step);
        }
        if (self.progress_bar) |bar| c.gtk_progress_bar_set_fraction(bar, @as(f64, @floatFromInt(self.page_index + 1)) / @as(f64, @floatFromInt(page_names.len)));
        if (self.back_button) |button| c.gtk_widget_set_sensitive(button, if (self.page_index == 0) 0 else 1);
        if (self.next_button) |button| c.gtk_button_set_label(button, if (self.page_index == page_names.len - 1) "Aplicar / Apply" else "Continuar / Continue");
    }

    fn makePage(self: *App, name: [*:0]const u8, heading: [*:0]const u8, subtitle: [*:0]const u8) ?*c.GtkWidget {
        const page = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 14) orelse return null;
        c.gtk_widget_set_valign(page, c.GTK_ALIGN_CENTER);
        const title = c.gtk_label_new(heading) orelse return page;
        c.gtk_label_set_xalign(@ptrCast(title), 0.0);
        c.gtk_label_set_wrap(@ptrCast(title), 1);
        c.gtk_widget_add_css_class(title, "title-1");
        c.gtk_box_append(@ptrCast(page), title);
        const description = c.gtk_label_new(subtitle) orelse return page;
        c.gtk_label_set_xalign(@ptrCast(description), 0.0);
        c.gtk_label_set_wrap(@ptrCast(description), 1);
        c.gtk_widget_add_css_class(description, "dim-label");
        c.gtk_widget_set_margin_bottom(description, 18);
        c.gtk_box_append(@ptrCast(page), description);
        if (self.stack) |stack| _ = c.gtk_stack_add_titled(stack, page, name, heading);
        return page;
    }

    fn addLabel(self: *App, page: *c.GtkWidget, text: [*:0]const u8) void {
        _ = self;
        const label = c.gtk_label_new(text) orelse return;
        c.gtk_label_set_xalign(@ptrCast(label), 0.0);
        c.gtk_widget_add_css_class(label, "heading");
        c.gtk_box_append(@ptrCast(page), label);
    }

    fn addDropdown(self: *App, page: *c.GtkWidget, strings: anytype) ?*c.GtkDropDown {
        _ = self;
        const widget = c.gtk_drop_down_new_from_strings(strings) orelse return null;
        c.gtk_widget_set_hexpand(widget, 1);
        c.gtk_widget_set_size_request(widget, -1, 44);
        c.gtk_box_append(@ptrCast(page), widget);
        return @ptrCast(widget);
    }

    /// Radio behaviour comes from a GtkCheckButton group: the first member is
    /// the group leader and later members join it.
    fn addCheck(self: *App, page: *c.GtkWidget, label: [*:0]const u8, group: ?*c.GtkCheckButton, active: bool, top: bool) ?*c.GtkCheckButton {
        _ = self;
        const row = c.gtk_box_new(c.GTK_ORIENTATION_HORIZONTAL, 16) orelse return null;
        c.gtk_widget_add_css_class(row, "card");
        c.gtk_widget_set_margin_bottom(row, 10);
        const widget = c.gtk_check_button_new_with_label(label) orelse return null;
        const button: *c.GtkCheckButton = @ptrCast(widget);
        if (group) |leader| c.gtk_check_button_set_group(button, leader);
        c.gtk_check_button_set_active(button, if (active) 1 else 0);
        c.gtk_widget_set_hexpand(widget, 1);
        c.gtk_widget_set_margin_start(widget, 18);
        c.gtk_box_append(@ptrCast(row), widget);

        // A little screen drawing shows where the actual RediWM taskbar goes.
        const preview = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 0) orelse return button;
        c.gtk_widget_set_size_request(preview, 102, 62);
        c.gtk_widget_set_margin_top(preview, 10);
        c.gtk_widget_set_margin_bottom(preview, 10);
        c.gtk_widget_set_margin_end(preview, 18);
        c.gtk_widget_add_css_class(preview, "view");
        const rail = c.gtk_progress_bar_new() orelse return button;
        c.gtk_progress_bar_set_fraction(@ptrCast(rail), 1.0);
        c.gtk_widget_set_size_request(rail, -1, 9);
        const desktop = c.gtk_label_new("DINX") orelse return button;
        c.gtk_widget_set_vexpand(desktop, 1);
        c.gtk_widget_add_css_class(desktop, "dim-label");
        if (top) c.gtk_box_append(@ptrCast(preview), rail);
        c.gtk_box_append(@ptrCast(preview), desktop);
        if (!top) c.gtk_box_append(@ptrCast(preview), rail);
        c.gtk_box_append(@ptrCast(row), preview);
        c.gtk_box_append(@ptrCast(page), row);
        return button;
    }

    fn setStrings(dropdown: *c.GtkDropDown, items: []const [:0]const u8) void {
        const model = c.gtk_drop_down_get_model(dropdown) orelse return;
        const list: *c.GtkStringList = @ptrCast(model);
        const array = allocator.alloc(?[*:0]const u8, items.len + 1) catch return;
        defer allocator.free(array);
        for (items, 0..) |item, index| array[index] = item.ptr;
        array[items.len] = null;
        c.gtk_string_list_splice(list, 0, c.g_list_model_get_n_items(model), @ptrCast(array.ptr));
    }

    fn enableSearch(dropdown: *c.GtkDropDown) void {
        const expression = c.gtk_property_expression_new(c.gtk_string_object_get_type(), null, "string");
        c.gtk_drop_down_set_expression(dropdown, expression);
        c.gtk_drop_down_set_enable_search(dropdown, 1);
    }

    /// Locales follow the chosen language (default first, then the family).
    fn refreshLocales(self: *App) void {
        const locale_dd = self.locale_dropdown orelse return;
        const language_dd = self.language_dropdown orelse return;
        const language = languageFromIndex(c.gtk_drop_down_get_selected(language_dd));
        const list = localesFor(language) catch return;
        defer allocator.free(list);
        self.programmatic = true;
        setStrings(locale_dd, list);
        c.gtk_drop_down_set_selected(locale_dd, 0);
        self.programmatic = false;
    }

    /// Time zones follow the chosen country.
    fn refreshZones(self: *App, preferred: ?[]const u8) void {
        const country_dd = self.country_dropdown orelse return;
        const zone_dd = self.tz_dropdown orelse return;
        const country_index: usize = @intCast(c.gtk_drop_down_get_selected(country_dd));
        if (country_index >= countries.len) return;
        const code = countries[country_index].code;
        var list: std.ArrayList([:0]const u8) = .empty;
        defer list.deinit(allocator);
        var selected: c.guint = 0;
        for (zones) |zone| {
            if (!std.mem.eql(u8, &zone.code, &code)) continue;
            if (preferred) |name| {
                if (std.mem.eql(u8, name, zone.tz)) selected = @intCast(list.items.len);
            }
            list.append(allocator, zone.tz) catch return;
        }
        self.programmatic = true;
        setStrings(zone_dd, list.items);
        c.gtk_drop_down_set_selected(zone_dd, selected);
        self.programmatic = false;
    }

    fn selectTimezone(self: *App, name: []const u8) void {
        const country_dd = self.country_dropdown orelse return;
        for (zones) |zone| {
            if (!std.mem.eql(u8, zone.tz, name)) continue;
            for (countries, 0..) |country, index| {
                if (!std.mem.eql(u8, &country.code, &zone.code)) continue;
                self.programmatic = true;
                c.gtk_drop_down_set_selected(country_dd, @intCast(index));
                self.programmatic = false;
                self.refreshZones(name);
                return;
            }
        }
    }

    fn refreshAppearancePreview(self: *App) void {
        self.collectAppearance();
        applyFirstRunTheme(self.selections.variant);
        if (self.appearance_preview) |preview| {
            if (self.selections.corners == .rounded) {
                c.gtk_widget_add_css_class(preview, "rounded");
            } else {
                c.gtk_widget_remove_css_class(preview, "rounded");
            }
        }
    }

    fn refreshDesktopDescription(self: *App) void {
        self.collectDesktop();
        if (self.desktop_description) |label| {
            c.gtk_label_set_text(label, switch (self.selections.desktop_mode) {
                .classic => "Janelas flutuantes, livres para mover e sobrepor.\nFloating windows you can move and overlap.",
                .canvas => "Uma área ampliada para distribuir suas janelas e navegar entre elas.\nAn expanded canvas for arranging and navigating your windows.",
                .tiling => "Janelas organizadas lado a lado, sem sobreposição.\nWindows arranged side by side, without overlap.",
            });
        }
    }

    fn buildWindow(self: *App) void {
        applyFirstRunTheme(self.selections.variant);
        if (self.window_ready) return;
        self.window_ready = true;

        const window_widget = c.adw_application_window_new(@ptrCast(self.application)) orelse return;
        const window: *c.AdwApplicationWindow = @ptrCast(window_widget);
        c.gtk_window_set_title(@ptrCast(window), window_title);
        c.gtk_window_set_resizable(@ptrCast(window), 1);
        c.gtk_window_set_default_size(@ptrCast(window), 900, 590);
        connect(window, "close-request", &onCloseRequest, self);

        const toolbar = c.adw_toolbar_view_new() orelse return;
        const header = c.adw_header_bar_new() orelse return;
        c.adw_header_bar_set_show_title(@ptrCast(header), 1);
        const heading = c.adw_window_title_new("DINX", "Configuração inicial / Initial setup") orelse return;
        c.adw_header_bar_set_title_widget(@ptrCast(header), heading);
        c.adw_toolbar_view_add_top_bar(@ptrCast(toolbar), @ptrCast(header));

        const content = c.gtk_box_new(c.GTK_ORIENTATION_HORIZONTAL, 28) orelse return;
        c.gtk_widget_set_margin_start(content, 28);
        c.gtk_widget_set_margin_end(content, 28);
        c.gtk_widget_set_margin_top(content, 26);
        c.gtk_widget_set_margin_bottom(content, 20);

        const visual = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 18) orelse return;
        c.gtk_widget_set_size_request(visual, 272, -1);
        c.gtk_widget_set_valign(visual, c.GTK_ALIGN_CENTER);
        c.gtk_widget_add_css_class(visual, "card");
        const image_path: [*:0]const u8 = if (c.g_getenv("DINX_FIRST_RUN_BRAND_IMAGE")) |requested|
            (if (requested[0] == '/') @ptrCast(requested) else "/usr/share/dinx/branding/dinx-emblem.png")
        else
            "/usr/share/dinx/branding/dinx-emblem.png";
        const image = c.gtk_picture_new_for_filename(image_path) orelse return;
        c.gtk_picture_set_alternative_text(@ptrCast(image), "DINX");
        c.gtk_picture_set_content_fit(@ptrCast(image), c.GTK_CONTENT_FIT_CONTAIN);
        c.gtk_widget_set_size_request(image, 150, 150);
        c.gtk_widget_set_margin_top(image, 32);
        c.gtk_box_append(@ptrCast(visual), image);
        const visual_title = c.gtk_label_new("Um desktop com a sua cara.\nYour desktop, your way.") orelse return;
        c.gtk_label_set_wrap(@ptrCast(visual_title), 1);
        c.gtk_label_set_justify(@ptrCast(visual_title), c.GTK_JUSTIFY_CENTER);
        c.gtk_widget_add_css_class(visual_title, "title-2");
        c.gtk_widget_set_margin_start(visual_title, 16);
        c.gtk_widget_set_margin_end(visual_title, 16);
        c.gtk_box_append(@ptrCast(visual), visual_title);
        const visual_detail = c.gtk_label_new("Idioma · Região · Barra · Dock\nAparência · Área de trabalho\nLanguage · Region · Taskbar · Dock\nAppearance · Desktop") orelse return;
        c.gtk_label_set_wrap(@ptrCast(visual_detail), 1);
        c.gtk_label_set_justify(@ptrCast(visual_detail), c.GTK_JUSTIFY_CENTER);
        c.gtk_widget_add_css_class(visual_detail, "dim-label");
        c.gtk_widget_set_margin_start(visual_detail, 16);
        c.gtk_widget_set_margin_end(visual_detail, 16);
        c.gtk_widget_set_margin_bottom(visual_detail, 32);
        c.gtk_box_append(@ptrCast(visual), visual_detail);
        c.gtk_box_append(@ptrCast(content), visual);

        const form = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 10) orelse return;
        c.gtk_widget_set_hexpand(form, 1);
        const progress_label = c.gtk_label_new(null) orelse return;
        self.progress_label = @ptrCast(progress_label);
        c.gtk_label_set_xalign(@ptrCast(progress_label), 0.0);
        c.gtk_widget_add_css_class(progress_label, "caption");
        c.gtk_widget_add_css_class(progress_label, "dim-label");
        c.gtk_box_append(@ptrCast(form), progress_label);
        const progress_bar = c.gtk_progress_bar_new() orelse return;
        self.progress_bar = @ptrCast(progress_bar);
        c.gtk_widget_set_margin_bottom(progress_bar, 12);
        c.gtk_box_append(@ptrCast(form), progress_bar);

        const stack_widget = c.gtk_stack_new() orelse return;
        const stack: *c.GtkStack = @ptrCast(stack_widget);
        self.stack = stack;
        c.gtk_stack_set_hhomogeneous(stack, 1);
        c.gtk_stack_set_vhomogeneous(stack, 1);
        c.gtk_widget_set_vexpand(stack_widget, 1);
        c.gtk_stack_set_transition_type(stack, c.GTK_STACK_TRANSITION_TYPE_SLIDE_LEFT_RIGHT);
        const scroll = c.gtk_scrolled_window_new() orelse return;
        c.gtk_scrolled_window_set_policy(@ptrCast(scroll), c.GTK_POLICY_NEVER, c.GTK_POLICY_AUTOMATIC);
        c.gtk_widget_set_vexpand(scroll, 1);
        c.gtk_scrolled_window_set_child(@ptrCast(scroll), stack_widget);
        c.gtk_box_append(@ptrCast(form), scroll);
        c.gtk_box_append(@ptrCast(content), form);

        // P1 language.
        const language_page = self.makePage("language", "Idioma / Language", "Escolha o idioma e o formato regional.\nChoose your language and regional format.") orelse return;
        self.addLabel(language_page, "Idioma do sistema / System language");
        self.language_dropdown = self.addDropdown(language_page, &language_strings);
        if (self.language_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, languageIndex(self.selections.language));
        self.addLabel(language_page, "Região e formatos / Locale");
        self.locale_dropdown = self.addDropdown(language_page, &empty_strings);
        if (self.locale_dropdown) |dropdown| enableSearch(dropdown);
        self.refreshLocales();
        if (self.locale_dropdown) |dropdown| {
            if (localesFor(self.selections.language)) |list| {
                defer allocator.free(list);
                for (list, 0..) |locale, index| {
                    if (std.mem.eql(u8, locale, self.selections.locale())) {
                        c.gtk_drop_down_set_selected(dropdown, @intCast(index));
                        break;
                    }
                }
            } else |_| {}
        }
        if (self.language_dropdown) |dropdown| connect(dropdown, "notify::selected", &onLanguageChanged, self);
        // P2 location.
        const location_page = self.makePage("location", "Localização / Location", "Ajuste o relógio para onde você está.\nSet the clock for where you live.") orelse return;
        loadData();
        self.addLabel(location_page, "País / Country");
        self.country_dropdown = self.addDropdown(location_page, &empty_strings);
        self.addLabel(location_page, "Fuso horário / Time zone");
        self.tz_dropdown = self.addDropdown(location_page, &empty_strings);
        if (self.country_dropdown) |dropdown| {
            enableSearch(dropdown);
            var labels: std.ArrayList([:0]const u8) = .empty;
            defer labels.deinit(allocator);
            for (countries) |country| {
                const label = std.fmt.allocPrintSentinel(allocator, "{s} ({s})", .{ country.name, country.code }, 0) catch continue;
                labels.append(allocator, label) catch continue;
            }
            self.programmatic = true;
            setStrings(dropdown, labels.items);
            self.programmatic = false;
            connect(dropdown, "notify::selected", &onCountryChanged, self);
        }
        if (self.tz_dropdown) |dropdown| {
            enableSearch(dropdown);
            connect(dropdown, "notify::selected", &onZoneChanged, self);
        }
        self.selectTimezone(self.selections.tz);
        // P3 bar: the top button leads the group, bottom is the DINX default.
        const bar_page = self.makePage("bar", "Sua barra / Your taskbar", "Escolha onde a barra do RediWM aparece.\nThe RediWM bar moves as soon as you apply.") orelse return;
        self.bar_top_button = self.addCheck(bar_page, "Barra superior / Top bar", null, self.selections.bar == .top, true);
        self.bar_bottom_button = self.addCheck(bar_page, "Barra inferior / Bottom bar", self.bar_top_button, self.selections.bar == .bottom, false);

        const dock_page = self.makePage("dock", "Seu dock / Your dock", "Ative o dock e escolha onde ele aparece.\nEnable the dock and choose where it appears.") orelse return;
        const enabled = c.gtk_check_button_new_with_label("Ativar dock / Enable dock") orelse return;
        self.dock_enabled_button = @ptrCast(enabled);
        c.gtk_check_button_set_active(@ptrCast(enabled), if (self.selections.dock == .none) 0 else 1);
        c.gtk_box_append(@ptrCast(dock_page), enabled);
        self.addLabel(dock_page, "Posição / Position");
        self.dock_edge_dropdown = self.addDropdown(dock_page, &dock_edge_strings);
        if (self.dock_edge_dropdown) |dropdown| {
            c.gtk_drop_down_set_selected(dropdown, switch (self.selections.dock) {
                .top, .none => 0,
                .bottom => 1,
                .left => 2,
                .right => 3,
            });
            c.gtk_widget_set_sensitive(@ptrCast(@alignCast(dropdown)), if (self.selections.dock == .none) 0 else 1);
        }
        const auto_hide = c.gtk_check_button_new_with_label("Ocultar automaticamente / Auto-hide") orelse return;
        self.dock_auto_hide_button = @ptrCast(auto_hide);
        c.gtk_check_button_set_active(@ptrCast(auto_hide), if (self.selections.dock_auto_hide) 1 else 0);
        c.gtk_box_append(@ptrCast(dock_page), auto_hide);
        const reserve = c.gtk_check_button_new_with_label("Reservar espaço na tela / Reserve screen space") orelse return;
        self.dock_reserve_button = @ptrCast(reserve);
        c.gtk_check_button_set_active(@ptrCast(reserve), if (self.selections.dock_reserve_space) 1 else 0);
        c.gtk_box_append(@ptrCast(dock_page), reserve);
        connect(enabled, "toggled", &onDockEnabledChanged, self);

        // P5 previews only this process; desktop settings change on Apply.
        const appearance_page = self.makePage("appearance", "Aparência / Appearance", "Veja a prévia antes de aplicar. Seu tema personalizado é mantido.\nPreview before applying. Your custom theme is preserved.") orelse return;
        self.addLabel(appearance_page, "Cores / Colors");
        self.variant_dropdown = self.addDropdown(appearance_page, &variant_strings);
        if (self.variant_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, @intCast(@intFromEnum(self.selections.variant)));
        self.addLabel(appearance_page, "Cantos das janelas / Window corners");
        self.corners_dropdown = self.addDropdown(appearance_page, &corners_strings);
        if (self.corners_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, @intCast(@intFromEnum(self.selections.corners)));
        const preview = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 12) orelse return;
        self.appearance_preview = preview;
        c.gtk_widget_add_css_class(preview, "dinx-preview");
        c.gtk_widget_add_css_class(preview, "view");
        const preview_title = c.gtk_label_new("DINX  ·  Prévia / Preview") orelse return;
        c.gtk_widget_add_css_class(preview_title, "heading");
        c.gtk_box_append(@ptrCast(preview), preview_title);
        const preview_detail = c.gtk_label_new("Cores e contorno da janela\nWindow colors and outline") orelse return;
        c.gtk_label_set_wrap(@ptrCast(preview_detail), 1);
        c.gtk_label_set_justify(@ptrCast(preview_detail), c.GTK_JUSTIFY_CENTER);
        c.gtk_box_append(@ptrCast(preview), preview_detail);
        c.gtk_box_append(@ptrCast(appearance_page), preview);
        const provider = c.gtk_css_provider_new() orelse return;
        c.gtk_css_provider_load_from_data(provider,
            ".dinx-preview { padding: 18px; border: 2px solid alpha(currentColor, 0.45); border-radius: 0; } .dinx-preview.rounded { border-radius: 18px; }", -1);
        if (c.gdk_display_get_default()) |display| c.gtk_style_context_add_provider_for_display(display, @ptrCast(provider), c.GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);
        c.g_object_unref(provider);
        self.refreshAppearancePreview();
        if (self.variant_dropdown) |dropdown| connect(dropdown, "notify::selected", &onAppearanceChanged, self);
        if (self.corners_dropdown) |dropdown| connect(dropdown, "notify::selected", &onAppearanceChanged, self);

        // P6 window arrangement, independent of taskbar and dock placement.
        const desktop_page = self.makePage("desktop", "Área de trabalho / Desktop", "Escolha como organizar suas janelas.\nChoose how your windows are arranged.") orelse return;
        self.addLabel(desktop_page, "Modo da área de trabalho / Desktop mode");
        self.desktop_dropdown = self.addDropdown(desktop_page, &desktop_strings);
        if (self.desktop_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, @intCast(@intFromEnum(self.selections.desktop_mode)));
        const desktop_description = c.gtk_label_new(null) orelse return;
        self.desktop_description = @ptrCast(desktop_description);
        c.gtk_label_set_xalign(@ptrCast(desktop_description), 0.0);
        c.gtk_label_set_wrap(@ptrCast(desktop_description), 1);
        c.gtk_box_append(@ptrCast(desktop_page), desktop_description);
        self.refreshDesktopDescription();
        if (self.desktop_dropdown) |dropdown| connect(dropdown, "notify::selected", &onDesktopChanged, self);

        const footer = c.gtk_box_new(c.GTK_ORIENTATION_HORIZONTAL, 12) orelse return;
        c.gtk_widget_set_margin_start(footer, 28);
        c.gtk_widget_set_margin_end(footer, 28);
        c.gtk_widget_set_margin_top(footer, 12);
        c.gtk_widget_set_margin_bottom(footer, 18);
        const skip = c.gtk_button_new_with_label("Ignorar / Skip") orelse return;
        c.gtk_widget_add_css_class(skip, "flat");
        connect(skip, "clicked", &onSkipClicked, self);
        c.gtk_box_append(@ptrCast(footer), skip);
        const spacer = c.gtk_box_new(c.GTK_ORIENTATION_HORIZONTAL, 0) orelse return;
        c.gtk_widget_set_hexpand(spacer, 1);
        c.gtk_box_append(@ptrCast(footer), spacer);
        const back = c.gtk_button_new_with_label("Voltar / Back") orelse return;
        self.back_button = back;
        connect(back, "clicked", &onBackClicked, self);
        c.gtk_box_append(@ptrCast(footer), back);
        const next = c.gtk_button_new_with_label("Continuar / Continue") orelse return;
        self.next_button = @ptrCast(next);
        c.gtk_widget_add_css_class(next, "suggested-action");
        c.gtk_widget_set_size_request(next, 154, 42);
        connect(next, "clicked", &onNextClicked, self);
        c.gtk_box_append(@ptrCast(footer), next);
        c.adw_toolbar_view_add_bottom_bar(@ptrCast(toolbar), footer);

        c.adw_toolbar_view_set_content(@ptrCast(toolbar), content);
        c.adw_application_window_set_content(window, toolbar);
        c.gtk_widget_set_cursor_from_name(@ptrCast(window), "wait");
        self.gotoPage("language");
        c.gtk_window_present(@ptrCast(window));
        c.gtk_widget_set_cursor_from_name(@ptrCast(window), "default");
    }
};

const language_strings = [_:null]?[*:0]const u8{
    "English (United States)",
    "Português (Brasil)",
    "Français (France)",
    "Deutsch (Deutschland)",
    "Nederlands (Nederland)",
    "Dansk (Danmark)",
    "Português (Portugal)",
    "Español (España)",
    "Italiano (Italia)",
    "English (United Kingdom)",
    "Українська (Україна)",
    "日本語 (日本)",
    "简体中文 (中国)",
    "繁體中文 (台灣)",
    null,
};

const empty_strings = [_:null]?[*:0]const u8{
    null,
};

const variant_strings = [_:null]?[*:0]const u8{
    "Claro / Light",
    "Escuro / Dark",
    null,
};

const corners_strings = [_:null]?[*:0]const u8{
    "Arredondados / Rounded",
    "Quadrados / Square",
    null,
};

const desktop_strings = [_:null]?[*:0]const u8{
    "Clássico / Classic",
    "Ampliado / Expanded (Canvas)",
    "Lado a lado / Tiled",
    null,
};

const dock_edge_strings = [_:null]?[*:0]const u8{
    "Superior / Top",
    "Inferior / Bottom",
    "Esquerda / Left",
    "Direita / Right",
    null,
};

fn connect(instance: anytype, signal: [*:0]const u8, callback: anytype, app: *App) void {
    _ = c.g_signal_connect_data(@ptrCast(instance), signal, @ptrCast(callback), @ptrCast(app), null, 0);
}

fn asApp(data: ?*anyopaque) *App {
    return @ptrCast(@alignCast(data));
}

fn onActivate(_: *c.GApplication, data: ?*anyopaque) callconv(.c) void {
    asApp(data).buildWindow();
}

/// Closing before Apply seeds missing defaults without changing an existing
/// appearance record, then marks completion so first-run never re-nags.
fn onCloseRequest(_: *c.GtkWindow, data: ?*anyopaque) callconv(.c) c.gboolean {
    asApp(data).commit(.{}, false);
    return 0;
}

fn onLanguageChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    asApp(data).refreshLocales();
}

fn onCountryChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    if (app.programmatic) return;
    app.tz_touched = true;
    app.refreshZones(null);
}

fn onZoneChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    if (!app.programmatic) app.tz_touched = true;
}

fn onDockEnabledChanged(_: *c.GtkCheckButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    if (app.dock_enabled_button) |button| {
        if (app.dock_edge_dropdown) |dropdown| {
            c.gtk_widget_set_sensitive(@ptrCast(@alignCast(dropdown)), c.gtk_check_button_get_active(button));
        }
    }
}

fn onAppearanceChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    asApp(data).refreshAppearancePreview();
}

fn onDesktopChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    asApp(data).refreshDesktopDescription();
}

fn onBackClicked(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    app.collect();
    if (app.page_index > 0) app.gotoPage(page_names[app.page_index - 1]);
}

fn onSkipClicked(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    app.commit(.{}, false);
    c.g_application_quit(@ptrCast(app.application));
}

fn onNextClicked(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    app.collect();
    if (app.page_index == 0 and !app.tz_touched) app.selectTimezone(defaultTimezone(app.selections.language));
    if (app.page_index + 1 < page_names.len) {
        app.gotoPage(page_names[app.page_index + 1]);
    } else {
        app.commit(app.selections, true);
        c.g_application_quit(@ptrCast(app.application));
    }
}

fn readSelections(io: std.Io, path: []const u8) ?Selections {
    if (!isReadable(io, path)) return null;
    const data = std.Io.Dir.readFileAlloc(.cwd(), io, path, allocator, .limited(64 * 1024)) catch return null;
    defer allocator.free(data);
    var parsed = std.json.parseFromSlice(std.json.Value, allocator, data, .{}) catch return null;
    defer parsed.deinit();
    if (parsed.value != .object) return null;
    var selections = Selections{};
    applyPreset(parsed.value, &selections);
    return selections;
}

/// Reads $DINX_FIRST_RUN_PRESET. null covers unset, non-absolute, unreadable
/// and corrupt files, each of which falls back to the interactive wizard.
fn readPreset(io: std.Io, environ: *std.process.Environ.Map) ?Selections {
    const path = envAbsolute(environ, "DINX_FIRST_RUN_PRESET") orelse return null;
    return readSelections(io, path);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len == 0) finishOk();
    var dry_run = false;
    for (args[1..]) |arg| {
        if (std.mem.eql(u8, arg, "--version")) {
            stdoutWrite(io, version_string ++ "\n");
            finishOk();
        }
        if (std.mem.eql(u8, arg, "--dry-run")) dry_run = true;
    }

    // --dry-run and --version never open a display and never write anything.
    if (dry_run) {
        const selections = readPreset(io, init.environ_map) orelse Selections{};
        if (selections.appearanceJson()) |json| {
            defer allocator.free(json);
            stdoutWrite(io, json);
            stdoutWrite(io, "\n");
        } else |_| {}
        finishOk();
    }

    const paths = resolvePaths(init.environ_map) orelse finishOk();
    if (pathExists(io, paths.marker)) finishOk();

    const saved_selections = readSelections(io, paths.appearance);
    var app = try allocator.create(App);
    app.* = .{
        .application = undefined,
        .io = io,
        .paths = paths,
        .selections = saved_selections orelse .{},
        .tz_touched = saved_selections != null,
    };

    // A preset means unattended setup: apply it and leave without a display.
    if (readPreset(io, init.environ_map)) |selections| {
        app.commit(selections, true);
        finishOk();
    }

    // No display is the same skip as closing early: seed missing defaults,
    // preserve existing appearance, and mark completion without nagging.
    if (c.gtk_init_check() == 0) {
        app.commit(.{}, false);
        finishOk();
    }
    if (std.mem.eql(u8, init.environ_map.get("DINX_FIRST_RUN_REDUCED_MOTION") orelse "", "1")) {
        if (c.gtk_settings_get_default()) |settings| {
            c.g_object_set(@ptrCast(settings), "gtk-enable-animations", @as(c.gboolean, 0), @as(?*anyopaque, null));
        }
    }

    const application = c.adw_application_new(app_id, c.G_APPLICATION_NON_UNIQUE) orelse {
        app.commit(.{}, false);
        finishOk();
    };
    app.application = application;
    connect(application, "activate", &onActivate, app);
    _ = c.g_application_run(@ptrCast(application), 0, null);
    // Closing the window makes GTK quit the loop; under some window managers
    // no close-request is emitted, so leaving unsettled is itself the skip
    // signal: seed missing defaults, preserve appearance, and mark completion.
    app.commit(.{}, false);
    finishOk();
}
