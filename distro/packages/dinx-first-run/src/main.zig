// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");
const c = @import("c");

const allocator = std.heap.c_allocator;

const version_string = "0.1.0";
const app_id = "com.dinx.FirstRun";
const window_title = "DINX | Configuração inicial / Initial setup";
const dconf_color_scheme_path = "/org/gnome/desktop/interface/color-scheme";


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
const language_count = @typeInfo(Language).@"enum".field_names.len;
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
const Theme = enum { skeuos, orchis, fluent, jasper };
const Variant = enum { dark, light };
const Corners = enum { rounded, square };
const Bar = enum { top, bottom };

const Selections = struct {
    language: Language = .pt_br,
    tz: []const u8 = "America/Sao_Paulo",
    locale_override: ?[]const u8 = null,
    theme: Theme = .orchis,
    variant: Variant = .dark,
    corners: Corners = .rounded,
    bar: Bar = .bottom,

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

    fn themeName(self: Selections) []const u8 {
        return switch (self.theme) {
            .skeuos => "Skeuos",
            .orchis => "Orchis",
            .fluent => "Fluent",
            .jasper => "Jasper",
        };
    }

    fn variantName(self: Selections) []const u8 {
        return switch (self.variant) {
            .dark => "dark",
            .light => "light",
        };
    }

    fn cornersName(self: Selections) []const u8 {
        return switch (self.corners) {
            .rounded => "rounded",
            .square => "square",
        };
    }

    fn barName(self: Selections) []const u8 {
        return switch (self.bar) {
            .top => "top",
            .bottom => "bottom",
        };
    }


    fn colorScheme(self: Selections) []const u8 {
        return switch (self.variant) {
            .dark => "prefer-dark",
            .light => "prefer-light",
        };
    }

    fn appearanceJson(self: Selections) ![]u8 {
        return std.fmt.allocPrint(allocator,
            \\{{"version":1,"language":"{s}","locale":"{s}","timezone":"{s}","keyboard":"{s}","theme":"{s}","variant":"{s}","corners":"{s}","bar":"{s}"}}
        , .{
            self.languageCode(),
            self.locale(),
            self.timezone(),
            self.keyboard(),
            self.themeName(),
            self.variantName(),
            self.cornersName(),
            self.barName(),
        });
    }

    fn installerPreferencesJson(self: Selections) ![]u8 {
        return std.fmt.allocPrint(allocator,
            \\{{"version":1,"language":"{s}","locale":"{s}","timezone":"{s}","keyboard":"{s}"}}
        , .{ self.languageCode(), self.locale(), self.timezone(), self.keyboard() });
    }
};

// Presets may only select values from this fixed vocabulary. Anything a
// hand-edited file fails to match keeps the DINX default, so no preset string
// can reach an environment, gsettings or dconf value verbatim.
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

fn parseTheme(value: []const u8) ?Theme {
    if (std.mem.eql(u8, value, "Skeuos")) return .skeuos;
    if (std.mem.eql(u8, value, "Orchis")) return .orchis;
    if (std.mem.eql(u8, value, "Fluent")) return .fluent;
    if (std.mem.eql(u8, value, "Jasper")) return .jasper;
    return null;
}

fn parseVariant(value: []const u8) ?Variant {
    if (std.mem.eql(u8, value, "dark")) return .dark;
    if (std.mem.eql(u8, value, "light")) return .light;
    return null;
}

fn parseCorners(value: []const u8) ?Corners {
    if (std.mem.eql(u8, value, "rounded")) return .rounded;
    if (std.mem.eql(u8, value, "square")) return .square;
    return null;
}

fn parseBar(value: []const u8) ?Bar {
    if (std.mem.eql(u8, value, "top")) return .top;
    if (std.mem.eql(u8, value, "bottom")) return .bottom;
    return null;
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
    if (presetString(root, "theme")) |value| {
        if (parseTheme(value)) |parsed| selections.theme = parsed;
    }
    if (presetString(root, "variant")) |value| {
        if (parseVariant(value)) |parsed| selections.variant = parsed;
    }
    if (presetString(root, "corners")) |value| {
        if (parseCorners(value)) |parsed| selections.corners = parsed;
    }
    if (presetString(root, "bar")) |value| {
        if (parseBar(value)) |parsed| selections.bar = parsed;
    }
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

/// Fire-and-forget spawn; every caller ignores the child result on purpose.
fn spawnIgnored(argv: []const [*:0]const u8, search_path: bool) void {
    var child_argv: [8]?[*:0]u8 = @splat(null);
    if (argv.len >= child_argv.len) return;
    for (argv, 0..) |arg, index| child_argv[index] = @constCast(arg);
    var error_value: ?*c.GError = null;
    const flags: c.GSpawnFlags = if (search_path) @intCast(c.G_SPAWN_SEARCH_PATH) else 0;
    _ = c.g_spawn_sync(null, @ptrCast(&child_argv), null, flags, null, null, null, null, null, &error_value);
    if (error_value) |failure| c.g_error_free(failure);
}

fn programAvailable(name: [*:0]const u8) bool {
    const found = c.g_find_program_in_path(name) orelse return false;
    c.g_free(@ptrCast(found));
    return true;
}


fn applyDconfColorScheme(selections: Selections) void {
    if (!programAvailable("dconf")) return;
    const value = std.fmt.allocPrintSentinel(allocator, "'{s}'", .{selections.colorScheme()}, 0) catch return;
    defer allocator.free(value);
    spawnIgnored(&.{ "dconf", "write", dconf_color_scheme_path, value.ptr }, true);
}


fn applyFirstRunTheme() void {
    c.adw_style_manager_set_color_scheme(
        c.adw_style_manager_get_default(),
        c.ADW_COLOR_SCHEME_FORCE_DARK,
    );

    // Keep the setup window visually native to RediWM instead of flashing the
    // unrelated light Adwaita palette before the user's selection is saved.
    const rediwm_css =
        \\* { font-family: "Manrope"; }
        \\window, .background { background-color: #090b18; color: #eef1fb; }
        \\headerbar { background-color: #0f1326; color: #eef1fb; border-color: rgba(255,255,255,0.09); box-shadow: none; }
        \\label { color: #eef1fb; }
        \\button, dropdown, entry { background-color: #151b35; color: #eef1fb; border-color: rgba(255,255,255,0.09); border-radius: 5px; }
        \\button:hover, dropdown:hover, entry:focus { background-color: #20294b; }
        \\button.suggested-action { background-color: #5eead4; color: #0a0e22; }
        \\button.suggested-action:hover { background-color: #8af3e4; }
    ;
    const provider = c.gtk_css_provider_new() orelse return;
    c.gtk_css_provider_load_from_data(provider, rediwm_css.ptr, -1);
    if (c.gdk_display_get_default()) |display| {
        c.gtk_style_context_add_provider_for_display(
            display,
            @ptrCast(provider),
            c.GTK_STYLE_PROVIDER_PRIORITY_APPLICATION,
        );
    }
    c.g_object_unref(@ptrCast(provider));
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

const SoftwareChoice = struct {
    const Kind = enum { language, locale, country, zone, theme };
    const Row = struct { widget: *c.GtkListBoxRow, folded: [*c]u8 };

    kind: Kind,
    app: ?*App = null,
    list: ?*c.GtkListBox = null,
    search: ?*c.GtkSearchEntry = null,
    query: [*c]u8 = null,
    rows: std.ArrayList(Row) = .empty,
    selected_index: c.guint = 0,

    fn append(self: *SoftwareChoice, name: [*:0]const u8) void {
        const list = self.list orelse return;
        const widget = c.gtk_list_box_row_new() orelse return;
        const label = c.gtk_label_new(name) orelse return;
        c.gtk_label_set_xalign(@ptrCast(label), 0);
        c.gtk_widget_set_margin_start(label, 10);
        c.gtk_widget_set_margin_end(label, 10);
        c.gtk_widget_set_margin_top(label, 5);
        c.gtk_widget_set_margin_bottom(label, 5);
        c.gtk_list_box_row_set_child(@ptrCast(widget), label);
        const folded = c.g_utf8_casefold(name, -1);
        self.rows.append(allocator, .{ .widget = @ptrCast(widget), .folded = folded }) catch {
            c.g_free(@ptrCast(folded));
            c.g_object_unref(@ptrCast(widget));
            return;
        };
        c.gtk_list_box_append(list, widget);
    }

    fn replace(self: *SoftwareChoice, names: []const [:0]const u8) void {
        const list = self.list orelse return;
        if (self.search) |search| c.gtk_editable_set_text(@ptrCast(search), "");
        for (self.rows.items) |row| {
            c.gtk_list_box_remove(list, @ptrCast(row.widget));
            c.g_free(@ptrCast(row.folded));
        }
        self.rows.clearRetainingCapacity();
        for (names) |name| self.append(name.ptr);
    }

    fn select(self: *SoftwareChoice, index: c.guint) void {
        self.selected_index = index;
        if (self.list) |list| {
            const position: usize = @intCast(index);
            if (position < self.rows.items.len) c.gtk_list_box_select_row(list, self.rows.items[position].widget);
        }
    }

    fn selected(self: *SoftwareChoice, dropdown: ?*c.GtkDropDown) c.guint {
        if (self.list != null) return self.selected_index;
        if (dropdown) |widget| return c.gtk_drop_down_get_selected(widget);
        return c.GTK_INVALID_LIST_POSITION;
    }
};

const App = struct {
    application: *c.AdwApplication,
    io: std.Io,
    paths: Paths,
    selections: Selections = .{},
    settled: bool = false,
    window_ready: bool = false,
    stack: ?*c.GtkStack = null,
    language_dropdown: ?*c.GtkDropDown = null,
    software_display: bool = false,
    locale_dropdown: ?*c.GtkDropDown = null,
    country_dropdown: ?*c.GtkDropDown = null,
    tz_dropdown: ?*c.GtkDropDown = null,
    language_list: SoftwareChoice = .{ .kind = .language },
    locale_list: SoftwareChoice = .{ .kind = .locale },
    country_list: SoftwareChoice = .{ .kind = .country },
    zone_list: SoftwareChoice = .{ .kind = .zone },
    theme_list: SoftwareChoice = .{ .kind = .theme },
    active_language: Language = .pt_br,
    locale_selections: [language_count]c.guint = @splat(0),
    locale_models: [language_count]?*c.GtkStringList = @splat(null),
    zone_models: []?*c.GtkStringList = &.{},
    programmatic: bool = false,
    tz_touched: bool = false,
    theme_dropdown: ?*c.GtkDropDown = null,
    dark_button: ?*c.GtkSwitch = null,
    corners_button: ?*c.GtkSwitch = null,
    bar_top_button: ?*c.GtkCheckButton = null,
    bar_bottom_button: ?*c.GtkCheckButton = null,

    fn selectedLanguage(self: *App) Language {
        return languageFromIndex(self.language_list.selected(self.language_dropdown));
    }

    /// Reads the live widget state into the selection record.
    fn collect(self: *App) void {
        const chosen = self.selectedLanguage();
        if (chosen != self.selections.language) self.selections.locale_override = null;
        self.selections.language = chosen;
        if (self.locale_dropdown != null or self.locale_list.list != null) {
            if (localesFor(self.selections.language)) |list| {
                defer allocator.free(list);
                const index: usize = @intCast(self.locale_list.selected(self.locale_dropdown));
                if (index < list.len) self.selections.locale_override = list[index];
            } else |_| {}
        }
        if (self.country_dropdown != null or self.country_list.list != null) {
            const country_index: usize = @intCast(self.country_list.selected(self.country_dropdown));
            const zone_index: usize = @intCast(self.zone_list.selected(self.tz_dropdown));
            if (country_index < countries.len) {
                if (zoneAt(countries[country_index].code, zone_index)) |zone| self.selections.tz = zone;
            }
        }
        self.selections.theme = switch (self.theme_list.selected(self.theme_dropdown)) {
            1 => .skeuos,
            2 => .fluent,
            3 => .jasper,
            else => .orchis,
        };
        if (self.dark_button) |sw| {
            self.selections.variant = if (c.gtk_switch_get_active(sw) != 0) .dark else .light;
        }
        if (self.corners_button) |sw| {
            self.selections.corners = if (c.gtk_switch_get_active(sw) != 0) .rounded else .square;
        }
        if (self.bar_top_button) |button| {
            self.selections.bar = if (c.gtk_check_button_get_active(button) != 0) .top else .bottom;
        }
    }

    /// Writes every output, applies the shell settings, and leaves the marker
    /// so the first-run wizard never nags a second time.
    fn commit(self: *App, selections: Selections) void {
        if (self.settled) return;
        self.settled = true;
        if (selections.appearanceJson()) |json| {
            defer allocator.free(json);
            writePrivateFileAtomic(self.io, self.paths.appearance, json);
        } else |_| {}
        if (!pathExists(self.io, self.paths.installer_preferences)) {
            if (selections.installerPreferencesJson()) |json| {
                defer allocator.free(json);
                writePrivateFileAtomic(self.io, self.paths.installer_preferences, json);
            } else |_| {}
        }
        applyDconfColorScheme(selections);
        writePrivateFileAtomic(self.io, self.paths.marker, "");
    }

    fn gotoPage(self: *App, name: [*:0]const u8) void {
        if (self.stack) |stack| c.gtk_stack_set_visible_child_name(stack, name);
    }

    fn makePage(self: *App, name: [*:0]const u8, heading: [*:0]const u8) ?*c.GtkWidget {
        const page = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 10) orelse return null;
        c.gtk_widget_set_margin_start(page, 24);
        c.gtk_widget_set_margin_end(page, 24);
        c.gtk_widget_set_margin_top(page, 20);
        c.gtk_widget_set_margin_bottom(page, 24);
        const title = c.gtk_label_new(heading) orelse return page;
        c.gtk_label_set_xalign(@ptrCast(title), 0.0);
        c.gtk_widget_add_css_class(title, "title-3");
        c.gtk_widget_set_margin_bottom(title, 8);
        c.gtk_box_append(@ptrCast(page), title);
        if (self.stack) |stack| _ = c.gtk_stack_add_titled(stack, page, name, heading);
        return page;
    }

    fn addLabel(self: *App, page: *c.GtkWidget, text: [*:0]const u8) void {
        _ = self;
        const label = c.gtk_label_new(text) orelse return;
        c.gtk_label_set_xalign(@ptrCast(label), 0.0);
        c.gtk_box_append(@ptrCast(page), label);
    }

    fn addDropdown(self: *App, page: *c.GtkWidget, strings: anytype) ?*c.GtkDropDown {
        _ = self;
        const widget = c.gtk_drop_down_new_from_strings(strings) orelse return null;
        c.gtk_widget_set_hexpand(widget, 1);
        c.gtk_box_append(@ptrCast(page), widget);
        return @ptrCast(widget);
    }

    fn addSwitch(self: *App, page: *c.GtkWidget, label: [*:0]const u8, active: bool) ?*c.GtkSwitch {
        _ = self;
        const row = c.gtk_box_new(c.GTK_ORIENTATION_HORIZONTAL, 12) orelse return null;
        const lbl = c.gtk_label_new(label) orelse return null;
        c.gtk_widget_set_hexpand(lbl, 1);
        c.gtk_label_set_xalign(@ptrCast(lbl), 0.0);
        const sw_widget = c.gtk_switch_new() orelse return null;
        const sw: *c.GtkSwitch = @ptrCast(sw_widget);
        c.gtk_switch_set_active(sw, if (active) 1 else 0);
        c.gtk_widget_set_valign(sw_widget, c.GTK_ALIGN_CENTER);
        c.gtk_box_append(@ptrCast(row), lbl);
        c.gtk_box_append(@ptrCast(row), sw_widget);
        c.gtk_box_append(@ptrCast(page), row);
        return sw;
    }

    /// Radio behaviour comes from a GtkCheckButton group: the first member is
    /// the group leader and later members join it.
    fn addCheck(self: *App, page: *c.GtkWidget, label: [*:0]const u8, group: ?*c.GtkCheckButton, active: bool) ?*c.GtkCheckButton {
        _ = self;
        const widget = c.gtk_check_button_new_with_label(label) orelse return null;
        const button: *c.GtkCheckButton = @ptrCast(widget);
        if (group) |leader| c.gtk_check_button_set_group(button, leader);
        c.gtk_check_button_set_active(button, if (active) 1 else 0);
        c.gtk_box_append(@ptrCast(page), widget);
        return button;
    }

    fn addButton(self: *App, page: *c.GtkWidget, label: [*:0]const u8, callback: anytype) void {
        const button = c.gtk_button_new_with_label(label) orelse return;
        connect(button, "clicked", callback, self);
        c.gtk_widget_set_halign(button, c.GTK_ALIGN_END);
        c.gtk_widget_add_css_class(button, "suggested-action");
        c.gtk_box_append(@ptrCast(page), button);
    }

    fn setStrings(list: *c.GtkStringList, items: []const [:0]const u8) void {
        const array = allocator.alloc(?[*:0]const u8, items.len + 1) catch return;
        defer allocator.free(array);
        for (items, 0..) |item, index| array[index] = item.ptr;
        array[items.len] = null;
        c.gtk_string_list_splice(list, 0, c.g_list_model_get_n_items(@ptrCast(list)), @ptrCast(array.ptr));
    }

    fn stringList(items: []const [:0]const u8) ?*c.GtkStringList {
        const list = c.gtk_string_list_new(null) orelse return null;
        setStrings(list, items);
        return list;
    }

    fn enableSearch(dropdown: *c.GtkDropDown) void {
        const expression = c.gtk_property_expression_new(c.gtk_string_object_get_type(), null, "string");
        c.gtk_drop_down_set_expression(dropdown, expression);
        c.gtk_drop_down_set_enable_search(dropdown, 1);
    }

    /// Keep a model and selected row per language; switching back restores
    /// the user's locale without rebuilding the popup's rows.
    fn refreshLocales(self: *App) void {
        if (self.locale_dropdown == null and self.locale_list.list == null) return;
        const language = self.selectedLanguage();
        if (language != self.active_language) {
            const previous = self.locale_list.selected(self.locale_dropdown);
            if (previous != c.GTK_INVALID_LIST_POSITION) {
                self.locale_selections[@intFromEnum(self.active_language)] = previous;
            }
        }
        const index = @intFromEnum(language);
        if (self.locale_dropdown != null and self.locale_models[index] == null) {
            const items = localesFor(language) catch return;
            defer allocator.free(items);
            self.locale_models[index] = stringList(items) orelse return;
        }
        self.programmatic = true;
        if (self.locale_dropdown) |dropdown| c.gtk_drop_down_set_model(dropdown, @ptrCast(self.locale_models[index].?));
        if (self.locale_list.list != null) {
            const items = localesFor(language) catch return;
            defer allocator.free(items);
            self.locale_list.replace(items);
        }
        if (self.locale_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, self.locale_selections[index]);
        self.locale_list.select(self.locale_selections[index]);
        self.programmatic = false;
        self.active_language = language;
    }

    /// Software display sessions keep choices on the existing window surface
    /// instead of creating and animating GTK dropdown popovers. The location
    /// lists retain the same case-insensitive Unicode search as GTK dropdowns.
    fn addSoftwareChoice(self: *App, page: *c.GtkWidget, choice: *SoftwareChoice, searchable: bool, height: c_int) void {
        const container = c.gtk_box_new(c.GTK_ORIENTATION_VERTICAL, 4) orelse return;
        const scroll = c.gtk_scrolled_window_new() orelse return;
        c.gtk_widget_set_vexpand(scroll, 1);
        c.gtk_widget_set_size_request(scroll, -1, height);
        c.gtk_scrolled_window_set_policy(@ptrCast(scroll), c.GTK_POLICY_NEVER, c.GTK_POLICY_AUTOMATIC);
        const widget = c.gtk_list_box_new() orelse return;
        choice.app = self;
        choice.list = @ptrCast(widget);
        c.gtk_list_box_set_selection_mode(choice.list.?, c.GTK_SELECTION_SINGLE);
        c.gtk_list_box_set_filter_func(choice.list.?, &onChoiceFilter, @ptrCast(choice), null);
        _ = c.g_signal_connect_data(@ptrCast(widget), "row-selected", @ptrCast(&onSoftwareChoiceSelected), @ptrCast(choice), null, 0);
        if (searchable) {
            const search = c.gtk_search_entry_new() orelse return;
            choice.search = @ptrCast(search);
            c.gtk_search_entry_set_placeholder_text(choice.search, "Search / Buscar");
            _ = c.g_signal_connect_data(@ptrCast(search), "search-changed", @ptrCast(&onChoiceSearchChanged), @ptrCast(choice), null, 0);
            c.gtk_box_append(@ptrCast(container), search);
        }
        c.gtk_scrolled_window_set_child(@ptrCast(scroll), widget);
        c.gtk_box_append(@ptrCast(container), scroll);
        c.gtk_box_append(@ptrCast(page), container);
    }

    fn addSoftwareStrings(choice: *SoftwareChoice, strings: []const ?[*:0]const u8) void {
        for (strings) |name| choice.append(name orelse break);
        choice.select(0);
    }

    /// Swap cached country models instead of splicing rows on every choice.
    fn refreshZones(self: *App, preferred: ?[]const u8) void {
        if (self.country_dropdown == null and self.country_list.list == null) return;
        if (self.tz_dropdown == null and self.zone_list.list == null) return;
        const country_index: usize = @intCast(self.country_list.selected(self.country_dropdown));
        if (country_index >= countries.len or country_index >= self.zone_models.len) return;
        const code = countries[country_index].code;
        if (self.tz_dropdown != null and self.zone_models[country_index] == null) {
            var items: std.ArrayList([:0]const u8) = .empty;
            defer items.deinit(allocator);
            for (zones) |zone| {
                if (std.mem.eql(u8, &zone.code, &code)) items.append(allocator, zone.tz) catch return;
            }
            self.zone_models[country_index] = stringList(items.items) orelse return;
        }
        var selected: c.guint = 0;
        if (preferred) |name| {
            var position: c.guint = 0;
            for (zones) |zone| {
                if (!std.mem.eql(u8, &zone.code, &code)) continue;
                if (std.mem.eql(u8, name, zone.tz)) {
                    selected = position;
                    break;
                }
                position += 1;
            }
        }
        self.programmatic = true;
        if (self.tz_dropdown) |dropdown| c.gtk_drop_down_set_model(dropdown, @ptrCast(self.zone_models[country_index].?));
        if (self.zone_list.list != null) {
            var items: std.ArrayList([:0]const u8) = .empty;
            defer items.deinit(allocator);
            for (zones) |zone| {
                if (std.mem.eql(u8, &zone.code, &code)) items.append(allocator, zone.tz) catch return;
            }
            self.zone_list.replace(items.items);
        }
        if (self.tz_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, selected);
        self.zone_list.select(selected);
        self.programmatic = false;
    }

    fn selectTimezone(self: *App, name: []const u8) void {
        if (self.country_dropdown == null and self.country_list.list == null) return;
        for (zones) |zone| {
            if (!std.mem.eql(u8, zone.tz, name)) continue;
            for (countries, 0..) |country, index| {
                if (!std.mem.eql(u8, &country.code, &zone.code)) continue;
                self.programmatic = true;
                if (self.country_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, @intCast(index));
                self.country_list.select(@intCast(index));
                self.programmatic = false;
                self.refreshZones(name);
                return;
            }
        }
    }

    fn buildWindow(self: *App) void {
        applyFirstRunTheme();
        if (self.window_ready) return;
        self.window_ready = true;

        const window_widget = c.adw_application_window_new(@ptrCast(self.application)) orelse return;
        const window: *c.AdwApplicationWindow = @ptrCast(window_widget);
        c.gtk_window_set_title(@ptrCast(window), window_title);
        c.gtk_window_set_resizable(@ptrCast(window), 0);
        c.gtk_window_set_default_size(@ptrCast(window), 560, 420);
        connect(window, "close-request", &onCloseRequest, self);

        const toolbar = c.adw_toolbar_view_new() orelse return;
        const header = c.adw_header_bar_new() orelse return;
        c.adw_header_bar_set_show_title(@ptrCast(header), 1);
        const heading = c.adw_window_title_new("DINX", "Configuração inicial / Initial setup") orelse return;
        c.adw_header_bar_set_title_widget(@ptrCast(header), heading);
        c.adw_toolbar_view_add_top_bar(@ptrCast(toolbar), @ptrCast(header));

        const stack_widget = c.gtk_stack_new() orelse return;
        const stack: *c.GtkStack = @ptrCast(stack_widget);
        self.stack = stack;
        c.gtk_stack_set_hhomogeneous(stack, 1);
        c.gtk_stack_set_vhomogeneous(stack, 1);
        c.gtk_widget_set_vexpand(stack_widget, 1);
        c.gtk_widget_set_margin_top(stack_widget, 8);
        c.gtk_widget_set_margin_bottom(stack_widget, 8);

        // P1 language.
        const language_page = self.makePage("language", "Idioma / Language") orelse return;
        self.addLabel(language_page, "Idioma do sistema / System language");
        if (self.software_display) {
            self.addSoftwareChoice(language_page, &self.language_list, false, 110);
            addSoftwareStrings(&self.language_list, &language_strings);
            self.language_list.select(languageIndex(self.selections.language));
        } else {
            self.language_dropdown = self.addDropdown(language_page, &language_strings);
            if (self.language_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, languageIndex(self.selections.language));
        }
        self.addLabel(language_page, "Região e formatos / Locale");
        if (self.software_display) {
            self.addSoftwareChoice(language_page, &self.locale_list, true, 90);
        } else {
            self.locale_dropdown = self.addDropdown(language_page, &empty_strings);
            if (self.locale_dropdown) |dropdown| enableSearch(dropdown);
        }
        self.active_language = self.selections.language;
        self.refreshLocales();
        if (self.language_dropdown) |dropdown| connect(dropdown, "notify::selected", &onLanguageChanged, self);
        // Software selections use onSoftwareChoiceSelected for all five lists.
        self.addButton(language_page, "Continuar / Continue", &onLanguageContinue);

        // P2 location.
        const location_page = self.makePage("location", "Localização / Location") orelse return;
        loadData();
        self.zone_models = allocator.alloc(?*c.GtkStringList, countries.len) catch &.{};
        @memset(self.zone_models, null);
        self.addLabel(location_page, "País / Country");
        if (self.software_display) {
            self.addSoftwareChoice(location_page, &self.country_list, true, 92);
        } else {
            self.country_dropdown = self.addDropdown(location_page, &empty_strings);
        }
        self.addLabel(location_page, "Fuso horário / Time zone");
        if (self.software_display) {
            self.addSoftwareChoice(location_page, &self.zone_list, true, 92);
        } else {
            self.tz_dropdown = self.addDropdown(location_page, &empty_strings);
        }
        if (self.country_dropdown) |dropdown| enableSearch(dropdown);
        var labels: std.ArrayList([:0]const u8) = .empty;
        defer {
            for (labels.items) |label| allocator.free(label);
            labels.deinit(allocator);
        }
        for (countries) |country| {
            const label = std.fmt.allocPrintSentinel(allocator, "{s} ({s})", .{ country.name, country.code }, 0) catch continue;
            labels.append(allocator, label) catch {
                allocator.free(label);
                continue;
            };
        }
        self.programmatic = true;
        if (self.country_dropdown) |dropdown| {
            if (c.gtk_drop_down_get_model(dropdown)) |model| setStrings(@ptrCast(model), labels.items);
            connect(dropdown, "notify::selected", &onCountryChanged, self);
        }
        if (self.country_list.list != null) self.country_list.replace(labels.items);
        self.programmatic = false;
        if (self.tz_dropdown) |dropdown| {
            enableSearch(dropdown);
            connect(dropdown, "notify::selected", &onZoneChanged, self);
        }
        self.selectTimezone(self.selections.tz);
        self.addButton(location_page, "Continuar / Continue", &onLocationContinue);

        // P3 appearance.
        const appearance_page = self.makePage("appearance", "Aparência / Appearance") orelse return;
        self.addLabel(appearance_page, "Tema / Theme");
        if (self.software_display) {
            self.addSoftwareChoice(appearance_page, &self.theme_list, false, 125);
            addSoftwareStrings(&self.theme_list, &theme_strings);
        } else {
            self.theme_dropdown = self.addDropdown(appearance_page, &theme_strings);
            if (self.theme_dropdown) |dropdown| c.gtk_drop_down_set_selected(dropdown, 0);
        }
        self.dark_button = self.addSwitch(appearance_page, "Tema escuro / Dark theme", true);
        self.corners_button = self.addSwitch(appearance_page, "Cantos arredondados / Rounded corners", true);
        self.addButton(appearance_page, "Continuar / Continue", &onAppearanceContinue);

        // P4 bar: the top button leads the group, bottom is the DINX default.
        const bar_page = self.makePage("bar", "Barra / Bar") orelse return;
        self.bar_top_button = self.addCheck(bar_page, "Barra superior / Top bar", null, false);
        self.bar_bottom_button = self.addCheck(bar_page, "Barra inferior / Bottom bar", self.bar_top_button, true);
        self.addButton(bar_page, "Aplicar / Apply", &onApplyClicked);


        c.adw_toolbar_view_set_content(@ptrCast(toolbar), stack_widget);
        c.adw_application_window_set_content(window, toolbar);
        c.gtk_widget_set_cursor_from_name(@ptrCast(window), "wait");
        c.gtk_stack_set_visible_child_name(stack, "language");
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

const theme_strings = [_:null]?[*:0]const u8{
    "Orchis",
    "Skeuos",
    "Fluent",
    "Jasper",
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

/// Closing before Apply is a skip, not a cancel: unchanged defaults, marker
/// written, exit 0, because first-run must never re-nag.
fn onCloseRequest(_: *c.GtkWindow, data: ?*anyopaque) callconv(.c) c.gboolean {
    asApp(data).commit(.{});
    return 0;
}

fn onLanguageChanged(_: *c.GObject, _: ?*c.GParamSpec, data: ?*anyopaque) callconv(.c) void {
    asApp(data).refreshLocales();
}

fn onChoiceFilter(row: [*c]c.GtkListBoxRow, data: ?*anyopaque) callconv(.c) c.gboolean {
    const choice: *SoftwareChoice = @ptrCast(@alignCast(data));
    const query = choice.query;
    if (query == null or query[0] == 0) return 1;
    for (choice.rows.items) |item| {
        if (item.widget == row) return if (item.folded != null and c.g_strstr_len(item.folded, -1, query) != null) 1 else 0;
    }
    return 0;
}

fn onChoiceSearchChanged(_: *c.GtkSearchEntry, data: ?*anyopaque) callconv(.c) void {
    const choice: *SoftwareChoice = @ptrCast(@alignCast(data));
    if (choice.query != null) c.g_free(@ptrCast(choice.query));
    choice.query = c.g_utf8_casefold(c.gtk_editable_get_text(@ptrCast(choice.search.?)), -1);
    c.gtk_list_box_invalidate_filter(choice.list.?);
}

fn onSoftwareChoiceSelected(_: *c.GtkListBox, row: ?*c.GtkListBoxRow, data: ?*anyopaque) callconv(.c) void {
    const choice: *SoftwareChoice = @ptrCast(@alignCast(data));
    const app = choice.app.?;
    const selected = row orelse return;
    for (choice.rows.items, 0..) |item, index| {
        if (item.widget == selected) {
            choice.selected_index = @intCast(index);
            break;
        }
    }
    if (app.programmatic) return;
    switch (choice.kind) {
        .language => app.refreshLocales(),
        .country => {
            app.tz_touched = true;
            app.refreshZones(null);
        },
        .zone => app.tz_touched = true,
        .locale, .theme => {},
    }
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

fn onLanguageContinue(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    app.collect();
    // Until the user picks a place themselves, follow the language's home zone.
    if (!app.tz_touched) app.selectTimezone(defaultTimezone(app.selections.language));
    app.gotoPage("location");
}

fn onLocationContinue(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    asApp(data).gotoPage("appearance");
}

fn onAppearanceContinue(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    asApp(data).gotoPage("bar");
}


fn onApplyClicked(_: *c.GtkButton, data: ?*anyopaque) callconv(.c) void {
    const app = asApp(data);
    app.collect();
    app.commit(app.selections);
    c.g_application_quit(@ptrCast(app.application));
}

/// Reads $DINX_FIRST_RUN_PRESET. null covers unset, non-absolute, unreadable
/// and corrupt files, each of which falls back to the interactive wizard.
fn readPreset(io: std.Io, environ: *std.process.Environ.Map) ?Selections {
    const preset_path = envAbsolute(environ, "DINX_FIRST_RUN_PRESET") orelse return null;
    if (!isReadable(io, preset_path)) return null;
    const data = std.Io.Dir.readFileAlloc(.cwd(), io, preset_path, allocator, .limited(64 * 1024)) catch return null;
    defer allocator.free(data);
    var parsed = std.json.parseFromSlice(std.json.Value, allocator, data, .{}) catch return null;
    defer parsed.deinit();
    var selections = Selections{};
    applyPreset(parsed.value, &selections);
    return selections;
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

    // Both DINX software-display paths are identifiable in the session
    // environment: RediWM forces Mesa software GL and River uses Pixman.
    const software_display =
        std.mem.eql(u8, init.environ_map.get("LIBGL_ALWAYS_SOFTWARE") orelse "", "1") or
        std.mem.eql(u8, init.environ_map.get("WLR_RENDERER") orelse "", "pixman");

    const paths = resolvePaths(init.environ_map) orelse finishOk();
    if (pathExists(io, paths.marker)) finishOk();

    var app = try allocator.create(App);
    app.* = .{
        .application = undefined,
        .io = io,
        .paths = paths,
        .software_display = software_display,
    };

    // A preset means unattended setup: apply it and leave without a display.
    if (readPreset(io, init.environ_map)) |selections| {
        app.commit(selections);
        finishOk();
    }

    // No display means the wizard cannot nag, so the session gets exactly the
    // same defaults-plus-marker result as closing the window early.
    if (c.gtk_init_check() == 0) {
        app.commit(.{});
        finishOk();
    }

    const application = c.adw_application_new(app_id, c.G_APPLICATION_NON_UNIQUE) orelse {
        app.commit(.{});
        finishOk();
    };
    app.application = application;
    connect(application, "activate", &onActivate, app);
    _ = c.g_application_run(@ptrCast(application), 0, null);
    // Closing the window makes GTK quit the loop; under some window managers
    // no close-request is emitted, so leaving unsettled is itself the skip
    // signal: unchanged defaults, marker written, exit 0, never re-nag.
    app.commit(.{});
    finishOk();
}
