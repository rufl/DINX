// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");
const qt6 = @import("libqt6zig");
const GreetdIpc = @import("greetd_ipc.zig");

const QApplication = qt6.QApplication;
const QWidget = qt6.QWidget;
const QVBoxLayout = qt6.QVBoxLayout;
const QHBoxLayout = qt6.QHBoxLayout;
const QLabel = qt6.QLabel;
const QLineEdit = qt6.QLineEdit;
const QComboBox = qt6.QComboBox;
const QPushButton = qt6.QPushButton;
const QProcess = qt6.QProcess;
const QTimer = qt6.QTimer;
const LayerShell = qt6.LayerShellQt__Shell;
const LayerWindow = qt6.LayerShellQt__Window;
const layer_enums = qt6.window_enums;

const align_center: i32 = 0x84;
const echo_password: i32 = 2;
const max_sessions: usize = 16;

const SessionEntry = struct {
    name: []const u8,
    exec: []const u8,
};

const UiStrings = struct {
    subtitle: []const u8,
    username: []const u8,
    password: []const u8,
    enter_password: []const u8,
    session: []const u8,
    sign_in: []const u8,
    signing_in: []const u8,
    restart: []const u8,
    power_off: []const u8,
    enter_username: []const u8,
    no_socket: []const u8,
    invalid_session: []const u8,
    unreachable_greetd: []const u8,
};

const strings_en = UiStrings{
    .subtitle = "Sign in to your desktop session",
    .username = "Username:",
    .password = "Password:",
    .enter_password = "Enter password",
    .session = "Session:",
    .sign_in = "Sign in",
    .signing_in = "Signing in...",
    .restart = "Restart",
    .power_off = "Power off",
    .enter_username = "Enter a username",
    .no_socket = "GREETD_SOCK is unavailable",
    .invalid_session = "Invalid session command",
    .unreachable_greetd = "Unable to reach greetd",
};

const strings_pt_br = UiStrings{
    .subtitle = "Entre na sua sessão de trabalho",
    .username = "Usuário:",
    .password = "Senha:",
    .enter_password = "Digite sua senha",
    .session = "Sessão:",
    .sign_in = "Entrar",
    .signing_in = "Entrando...",
    .restart = "Reiniciar",
    .power_off = "Desligar",
    .enter_username = "Informe um usuário",
    .no_socket = "GREETD_SOCK indisponível",
    .invalid_session = "Comando de sessão inválido",
    .unreachable_greetd = "Não foi possível conectar ao greetd",
};

const strings_pt_pt = UiStrings{
    .subtitle = "Inicie sessão no seu ambiente de trabalho",
    .username = "Utilizador:",
    .password = "Palavra-passe:",
    .enter_password = "Introduza a palavra-passe",
    .session = "Sessão:",
    .sign_in = "Iniciar sessão",
    .signing_in = "A iniciar sessão...",
    .restart = "Reiniciar",
    .power_off = "Desligar",
    .enter_username = "Introduza um utilizador",
    .no_socket = "GREETD_SOCK indisponível",
    .invalid_session = "Comando de sessão inválido",
    .unreachable_greetd = "Não foi possível ligar ao greetd",
};

const strings_es = UiStrings{
    .subtitle = "Inicia sesión en tu escritorio",
    .username = "Usuario:",
    .password = "Contraseña:",
    .enter_password = "Introduce la contraseña",
    .session = "Sesión:",
    .sign_in = "Iniciar sesión",
    .signing_in = "Iniciando sesión...",
    .restart = "Reiniciar",
    .power_off = "Apagar",
    .enter_username = "Introduce un usuario",
    .no_socket = "GREETD_SOCK no disponible",
    .invalid_session = "Comando de sesión no válido",
    .unreachable_greetd = "No se pudo conectar con greetd",
};

var g_strings: UiStrings = strings_en;

fn selectLocaleStrings(io: std.Io, env: *const std.process.Environ.Map) UiStrings {
    const env_lang = env.get("LC_ALL") orelse env.get("LC_MESSAGES") orelse env.get("LANGUAGE") orelse env.get("LANG");
    if (env_lang) |raw| {
        if (matchLocale(raw)) |s| return s;
    }
    const conf = std.Io.Dir.cwd().readFileAlloc(io, "/etc/locale.conf", g_allocator, .limited(4096)) catch return strings_en;
    var lines = std.mem.splitScalar(u8, conf, '\n');
    while (lines.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \t\r\"'");
        if (std.mem.startsWith(u8, trimmed, "LANG=")) {
            const val = std.mem.trim(u8, trimmed[5..], " \t\r\"'");
            if (matchLocale(val)) |s| return s;
        }
    }
    return strings_en;
}

fn matchLocale(raw: []const u8) ?UiStrings {
    const trimmed = std.mem.trim(u8, raw, " \t\r");
    if (trimmed.len < 2) return null;
    if (std.ascii.startsWithIgnoreCase(trimmed, "pt_br") or std.ascii.startsWithIgnoreCase(trimmed, "pt-br")) {
        return strings_pt_br;
    }
    if (std.ascii.startsWithIgnoreCase(trimmed, "pt_pt") or std.ascii.startsWithIgnoreCase(trimmed, "pt-pt") or std.ascii.startsWithIgnoreCase(trimmed, "pt")) {
        return strings_pt_pt;
    }
    if (std.ascii.startsWithIgnoreCase(trimmed, "es")) {
        return strings_es;
    }
    if (std.ascii.startsWithIgnoreCase(trimmed, "en")) {
        return strings_en;
    }
    return null;
}

var g_allocator: std.mem.Allocator = undefined;
var g_socket_path: []const u8 = "";
var g_fallback_cmd: []const u8 = "/usr/local/libexec/dinx-rediwm-session";
var g_sessions: [max_sessions]SessionEntry = undefined;
var g_session_count: usize = 0;

var g_clock_label: ?QLabel = null;
var g_user_combo: ?QComboBox = null;
var g_pass_edit: ?QLineEdit = null;
var g_session_combo: ?QComboBox = null;
var g_status_label: ?QLabel = null;
var g_login_btn: ?QPushButton = null;

extern "c" fn time(?*i64) i64;
extern "c" fn localtime_r(*const i64, *Tm) ?*Tm;

const Tm = extern struct {
    sec: c_int,
    min: c_int,
    hour: c_int,
    mday: c_int,
    mon: c_int,
    year: c_int,
    wday: c_int,
    yday: c_int,
    isdst: c_int,
    gmtoff: c_long,
    zone: ?[*:0]const u8,
};

const stylesheet =
    "QWidget#greeterRoot { background-color: #0b0d12; color: #d7dde8; font-family: 'Noto Sans', sans-serif; font-size: 13px; }" ++
    "QWidget#greeterCard { background-color: #11151d; border: 1px solid #2b3547; border-radius: 14px; }" ++
    "QLabel#brandTitle { color: #d7dde8; font-size: 26px; font-weight: 700; }" ++
    "QLabel#brandSubtitle { color: #7f8a9c; font-size: 12px; }" ++
    "QLabel#clockLabel { color: #8fb8ff; font-size: 14px; font-weight: 600; }" ++
    "QLabel#fieldLabel { color: #a7b3c7; font-size: 12px; font-weight: 600; }" ++
    "QLabel#statusLabel { color: #f38ba8; font-size: 12px; min-height: 20px; }" ++
    "QComboBox, QLineEdit { background-color: #0b0d12; color: #d7dde8; border: 1px solid #2b3547; border-radius: 8px; padding: 8px 12px; min-height: 22px; }" ++
    "QComboBox:focus, QLineEdit:focus { border: 1px solid #8fb8ff; }" ++
    "QPushButton#primaryBtn { background-color: #8fb8ff; color: #0b0d12; border: none; border-radius: 8px; padding: 10px 18px; font-weight: 700; min-height: 24px; }" ++
    "QPushButton#primaryBtn:hover { background-color: #a8c8ff; }" ++
    "QPushButton#secondaryBtn { background-color: #1a2130; color: #d7dde8; border: 1px solid #2b3547; border-radius: 8px; padding: 8px 14px; }" ++
    "QPushButton#secondaryBtn:hover { background-color: #263249; }";

pub fn main(init: std.process.Init) !void {
    g_allocator = init.arena.allocator();
    g_socket_path = init.environ_map.get("GREETD_SOCK") orelse "";

    const raw_args = try init.minimal.args.toSlice(g_allocator);
    var idx: usize = 1;
    while (idx < raw_args.len) : (idx += 1) {
        if (std.mem.eql(u8, raw_args[idx], "--cmd") and idx + 1 < raw_args.len) {
            g_fallback_cmd = raw_args[idx + 1];
            idx += 1;
        }
    }

    g_strings = selectLocaleStrings(init.io, init.environ_map);
    loadSessions(init.io);
    LayerShell.useLayerShell();

    const argv = try qt6.init(init.gpa, init.minimal.args);
    defer qt6.deinit(init.gpa, argv);
    var argc: i32 = @intCast(argv.len);
    const qapp: QApplication = .new(g_allocator, &argc, argv);
    defer qapp.delete();

    const root = QWidget.new2();
    defer root.delete();
    root.setObjectName("greeterRoot");
    root.setStyleSheet(stylesheet);

    const outer_v = QVBoxLayout.new(root);
    outer_v.setContentsMargins(32, 32, 32, 32);
    outer_v.addStretch();

    const center_h = QHBoxLayout.new2();
    center_h.addStretch();

    const card = QWidget.new(root);
    card.setObjectName("greeterCard");
    card.setFixedWidth(420);

    const card_layout = QVBoxLayout.new(card);
    card_layout.setContentsMargins(28, 28, 28, 28);
    card_layout.setSpacing(12);

    const title = QLabel.new5("DINX Linux", card);
    title.setObjectName("brandTitle");
    title.setAlignment(align_center);
    card_layout.addWidget(title);

    const subtitle = QLabel.new5(g_strings.subtitle, card);
    subtitle.setObjectName("brandSubtitle");
    subtitle.setAlignment(align_center);
    card_layout.addWidget(subtitle);

    const clock = QLabel.new5("", card);
    clock.setObjectName("clockLabel");
    clock.setAlignment(align_center);
    g_clock_label = clock;
    updateClock();
    card_layout.addWidget(clock);

    const user_label = QLabel.new5(g_strings.username, card);
    user_label.setObjectName("fieldLabel");
    card_layout.addWidget(user_label);

    const user_combo = QComboBox.new(card);
    user_combo.setEditable(true);
    populateUsers(init.io, user_combo);
    g_user_combo = user_combo;
    card_layout.addWidget(user_combo);

    const pass_label = QLabel.new5(g_strings.password, card);
    pass_label.setObjectName("fieldLabel");
    card_layout.addWidget(pass_label);

    const pass_edit = QLineEdit.new(card);
    pass_edit.setEchoMode(echo_password);
    pass_edit.setPlaceholderText(g_strings.enter_password);
    pass_edit.onReturnPressed(onReturnSubmitted);
    g_pass_edit = pass_edit;
    card_layout.addWidget(pass_edit);

    const session_label = QLabel.new5(g_strings.session, card);
    session_label.setObjectName("fieldLabel");
    card_layout.addWidget(session_label);

    const session_combo = QComboBox.new(card);
    for (0..g_session_count) |s_idx| {
        session_combo.addItem(g_sessions[s_idx].name);
    }
    g_session_combo = session_combo;
    card_layout.addWidget(session_combo);

    const status = QLabel.new5("", card);
    status.setObjectName("statusLabel");
    status.setAlignment(align_center);
    g_status_label = status;
    card_layout.addWidget(status);

    const login_btn = QPushButton.new5(g_strings.sign_in, card);
    login_btn.setObjectName("primaryBtn");
    login_btn.onClicked(onLoginClicked);
    g_login_btn = login_btn;
    card_layout.addWidget(login_btn);

    const power_row = QHBoxLayout.new2();
    power_row.setSpacing(10);
    const reboot_btn = QPushButton.new5(g_strings.restart, card);
    reboot_btn.setObjectName("secondaryBtn");
    reboot_btn.onClicked(onRebootClicked);
    const poweroff_btn = QPushButton.new5(g_strings.power_off, card);
    poweroff_btn.setObjectName("secondaryBtn");
    poweroff_btn.onClicked(onPoweroffClicked);
    power_row.addWidget(reboot_btn);
    power_row.addWidget(poweroff_btn);
    card_layout.addLayout(power_row);

    center_h.addWidget(card);
    center_h.addStretch();
    outer_v.addLayout(center_h);
    outer_v.addStretch();

    const clock_timer = QTimer.new2(root);
    clock_timer.onTimeout(onClockTick);
    clock_timer.start(1000);

    root.show();
    const layer = LayerWindow.get(root.windowHandle());
    layer.setAnchors(
        layer_enums.Anchor.AnchorTop |
            layer_enums.Anchor.AnchorBottom |
            layer_enums.Anchor.AnchorLeft |
            layer_enums.Anchor.AnchorRight,
    );
    layer.setLayer(layer_enums.Layer.LayerOverlay);
    layer.setExclusiveZone(-1);
    layer.setScope("dinx-greeter");
    layer.setKeyboardInteractivity(layer_enums.KeyboardInteractivity.KeyboardInteractivityExclusive);

    pass_edit.setFocus();
    _ = QApplication.exec();
}

fn updateClock() void {
    const label = g_clock_label orelse return;
    var now = time(null);
    var tm_buf: Tm = undefined;
    const local = localtime_r(&now, &tm_buf) orelse return;
    var text_buf: [64]u8 = undefined;
    const formatted = std.fmt.bufPrint(&text_buf, "{d:0>4}-{d:0>2}-{d:0>2}  {d:0>2}:{d:0>2}", .{
        @as(u32, @intCast(local.year + 1900)),
        @as(u32, @intCast(local.mon + 1)),
        @as(u32, @intCast(local.mday)),
        @as(u32, @intCast(local.hour)),
        @as(u32, @intCast(local.min)),
    }) catch return;
    label.setText(formatted);
}

fn onClockTick(_: QTimer) callconv(.c) void {
    updateClock();
}

fn populateUsers(io: std.Io, combo: QComboBox) void {
    const contents = std.Io.Dir.cwd().readFileAlloc(io, "/etc/passwd", g_allocator, .limited(256 * 1024)) catch return;
    var lines = std.mem.splitScalar(u8, contents, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;
        var fields = std.mem.splitScalar(u8, line, ':');
        const user = fields.next() orelse continue;
        _ = fields.next() orelse continue;
        const uid_text = fields.next() orelse continue;
        _ = fields.next() orelse continue;
        _ = fields.next() orelse continue;
        _ = fields.next() orelse continue;
        const shell = fields.next() orelse continue;
        const uid = std.fmt.parseInt(u32, uid_text, 10) catch continue;
        if (uid < 1000 or uid >= 65534) continue;
        if (std.mem.endsWith(u8, shell, "/nologin") or std.mem.endsWith(u8, shell, "/false")) continue;
        combo.addItem(user);
    }
}

fn loadSessions(io: std.Io) void {
    g_session_count = 0;
    const dir_path = "/usr/share/wayland-sessions";
    var dir = std.Io.Dir.cwd().openDir(io, dir_path, .{ .iterate = true }) catch {
        addFallbackSession();
        return;
    };
    defer dir.close(io);

    var iter = dir.iterate();
    while (iter.next(io) catch null) |entry| {
        if (g_session_count >= max_sessions) break;
        if (!std.mem.endsWith(u8, entry.name, ".desktop")) continue;
        const full_path = std.fmt.allocPrint(g_allocator, "{s}/{s}", .{ dir_path, entry.name }) catch continue;
        const contents = std.Io.Dir.cwd().readFileAlloc(io, full_path, g_allocator, .limited(16 * 1024)) catch continue;

        var name: ?[]const u8 = null;
        var exec_line: ?[]const u8 = null;
        var hidden = false;
        var lines = std.mem.splitScalar(u8, contents, '\n');
        while (lines.next()) |line| {
            const trimmed = std.mem.trim(u8, line, " \t\r");
            if (std.mem.startsWith(u8, trimmed, "Name=") and name == null) {
                name = trimmed[5..];
            } else if (std.mem.startsWith(u8, trimmed, "Exec=") and exec_line == null) {
                exec_line = trimmed[5..];
            } else if (std.mem.eql(u8, trimmed, "Hidden=true") or std.mem.eql(u8, trimmed, "NoDisplay=true")) {
                hidden = true;
            }
        }
        if (hidden or exec_line == null) continue;
        g_sessions[g_session_count] = .{
            .name = name orelse entry.name,
            .exec = exec_line.?,
        };
        g_session_count += 1;
    }

    if (g_session_count == 0) {
        addFallbackSession();
    } else if (g_session_count > 1) {
        // Keep River + KWM + Redbean (DINX) first as the default session,
        // followed alphabetically by all other sessions (e.g. RediWM).
        var i: usize = 1;
        while (i < g_session_count) : (i += 1) {
            const key = g_sessions[i];
            var j: usize = i;
            while (j > 0 and sessionBefore(key, g_sessions[j - 1])) : (j -= 1) {
                g_sessions[j] = g_sessions[j - 1];
            }
            g_sessions[j] = key;
        }
    }
}

fn isPrimarySession(s: SessionEntry) bool {
    return std.mem.indexOf(u8, s.exec, "dinx-rediwm-session") != null or
        std.mem.indexOf(u8, s.name, "RediWM") != null;
}

fn sessionBefore(a: SessionEntry, b: SessionEntry) bool {
    const a_primary = isPrimarySession(a);
    const b_primary = isPrimarySession(b);
    if (a_primary != b_primary) return a_primary;
    return std.mem.lessThan(u8, a.name, b.name);
}

fn addFallbackSession() void {
    g_sessions[0] = .{
        .name = "RediWM (DINX)",
        .exec = g_fallback_cmd,
    };
    g_session_count = 1;
}

fn splitCommand(exec_line: []const u8) ![]const []const u8 {
    var parts: std.ArrayList([]const u8) = .empty;
    var iter = std.mem.tokenizeAny(u8, exec_line, " \t");
    while (iter.next()) |token| {
        try parts.append(g_allocator, token);
    }
    if (parts.items.len == 0) {
        try parts.append(g_allocator, g_fallback_cmd);
    }
    return parts.items;
}

fn setStatus(message: []const u8) void {
    if (g_status_label) |label| label.setText(message);
}

fn submitLogin() void {
    const user_combo = g_user_combo orelse return;
    const pass_edit = g_pass_edit orelse return;
    const session_combo = g_session_combo orelse return;

    const username = std.mem.trim(u8, user_combo.currentText(g_allocator), " \t\r\n");
    const password = pass_edit.text(g_allocator);
    if (username.len == 0) {
        setStatus(g_strings.enter_username);
        return;
    }
    if (g_socket_path.len == 0) {
        setStatus(g_strings.no_socket);
        return;
    }

    const selected_idx = session_combo.currentIndex();
    const exec_line = if (selected_idx >= 0 and @as(usize, @intCast(selected_idx)) < g_session_count)
        g_sessions[@intCast(selected_idx)].exec
    else
        g_fallback_cmd;

    const cmd = splitCommand(exec_line) catch {
        setStatus(g_strings.invalid_session);
        return;
    };
    const env = [_][]const u8{};

    setStatus(g_strings.signing_in);
    const result = GreetdIpc.authenticate(g_allocator, g_socket_path, username, password, cmd, &env) catch {
        pass_edit.clear();
        setStatus(g_strings.unreachable_greetd);
        return;
    };
    switch (result) {
        .ok => {
            pass_edit.clear();
            QApplication.quit();
        },
        .auth_error => |msg| {
            pass_edit.clear();
            setStatus(msg);
            pass_edit.setFocus();
        },
        .failure => |msg| {
            pass_edit.clear();
            setStatus(msg);
            pass_edit.setFocus();
        },
    }
}

fn onLoginClicked(_: QPushButton) callconv(.c) void {
    submitLogin();
}

fn onReturnSubmitted(_: QLineEdit) callconv(.c) void {
    submitLogin();
}

fn onRebootClicked(_: QPushButton) callconv(.c) void {
    const args: []const []const u8 = &.{"reboot"};
    _ = QProcess.startDetached22(g_allocator, "/usr/bin/loginctl", args);
}

fn onPoweroffClicked(_: QPushButton) callconv(.c) void {
    const args: []const []const u8 = &.{"poweroff"};
    _ = QProcess.startDetached22(g_allocator, "/usr/bin/loginctl", args);
}
