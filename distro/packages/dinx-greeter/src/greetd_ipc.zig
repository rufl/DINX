// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");

const af_unix: c_int = 1;
const sock_stream: c_int = 1;
const max_payload_bytes: usize = 64 * 1024;

const sockaddr_un = extern struct {
    family: u16,
    path: [108]u8,
};

extern "c" fn socket(domain: c_int, sock_type: c_int, protocol: c_int) c_int;
extern "c" fn connect(fd: c_int, addr: *const sockaddr_un, addrlen: u32) c_int;
extern "c" fn send(fd: c_int, buf: [*]const u8, len: usize, flags: c_int) isize;
extern "c" fn recv(fd: c_int, buf: [*]u8, len: usize, flags: c_int) isize;
extern "c" fn close(fd: c_int) c_int;
extern "c" fn socketpair(domain: c_int, sock_type: c_int, protocol: c_int, sv: *[2]c_int) c_int;

pub const AuthResult = union(enum) {
    ok,
    auth_error: []const u8,
    failure: []const u8,
};

const RawResponse = struct {
    type: []const u8,
    auth_message_type: ?[]const u8 = null,
    auth_message: ?[]const u8 = null,
    error_type: ?[]const u8 = null,
    description: ?[]const u8 = null,
};

pub fn connectSocket(path: []const u8) !c_int {
    if (path.len == 0 or path.len >= 108) return error.InvalidSocketPath;
    const fd = socket(af_unix, sock_stream, 0);
    if (fd < 0) return error.SocketCreateFailed;
    errdefer _ = close(fd);

    var addr = sockaddr_un{
        .family = @intCast(af_unix),
        .path = std.mem.zeroes([108]u8),
    };
    @memcpy(addr.path[0..path.len], path);
    if (connect(fd, &addr, @sizeOf(sockaddr_un)) != 0) return error.SocketConnectFailed;
    return fd;
}

fn sendAll(fd: c_int, bytes: []const u8) !void {
    var written: usize = 0;
    while (written < bytes.len) {
        const n = send(fd, bytes[written..].ptr, bytes.len - written, 0);
        if (n <= 0) return error.SocketWriteFailed;
        written += @intCast(n);
    }
}

fn recvAll(fd: c_int, out: []u8) !void {
    var offset: usize = 0;
    while (offset < out.len) {
        const n = recv(fd, out[offset..].ptr, out.len - offset, 0);
        if (n <= 0) return error.SocketReadFailed;
        offset += @intCast(n);
    }
}

pub fn writeFrame(fd: c_int, payload: []const u8) !void {
    if (payload.len > max_payload_bytes) return error.FrameTooLarge;
    var header: [4]u8 = undefined;
    std.mem.writeInt(u32, &header, @intCast(payload.len), .little);
    try sendAll(fd, &header);
    try sendAll(fd, payload);
}

pub fn readFrame(fd: c_int, allocator: std.mem.Allocator) ![]u8 {
    var header: [4]u8 = undefined;
    try recvAll(fd, &header);
    const len = std.mem.readInt(u32, &header, .little);
    if (len == 0 or len > max_payload_bytes) return error.InvalidFrameLength;
    const buf = try allocator.alloc(u8, len);
    errdefer allocator.free(buf);
    try recvAll(fd, buf);
    return buf;
}

fn sendRequest(fd: c_int, allocator: std.mem.Allocator, request: anytype) !RawResponse {
    const encoded = try std.json.Stringify.valueAlloc(allocator, request, .{});
    defer allocator.free(encoded);
    try writeFrame(fd, encoded);
    const reply_bytes = try readFrame(fd, allocator);
    return std.json.parseFromSliceLeaky(RawResponse, allocator, reply_bytes, .{
        .ignore_unknown_fields = true,
    });
}

fn cancelBestEffort(fd: c_int, allocator: std.mem.Allocator) void {
    const CancelReq = struct { type: []const u8 = "cancel_session" };
    _ = sendRequest(fd, allocator, CancelReq{}) catch {};
}

/// Authenticate a user against greetd over an open socket and start their session.
pub fn authenticateOnFd(
    fd: c_int,
    allocator: std.mem.Allocator,
    username: []const u8,
    password: []const u8,
    cmd: []const []const u8,
    env: []const []const u8,
) !AuthResult {
    const CreateReq = struct {
        type: []const u8 = "create_session",
        username: []const u8,
    };
    const PostAuthReq = struct {
        type: []const u8 = "post_auth_message_response",
        response: ?[]const u8,
    };
    const StartReq = struct {
        type: []const u8 = "start_session",
        cmd: []const []const u8,
        env: []const []const u8,
    };

    var response = try sendRequest(fd, allocator, CreateReq{ .username = username });
    var password_sent = false;
    var steps: usize = 0;

    while (steps < 8) : (steps += 1) {
        if (std.mem.eql(u8, response.type, "success")) {
            const started = try sendRequest(fd, allocator, StartReq{ .cmd = cmd, .env = env });
            if (std.mem.eql(u8, started.type, "success")) return .ok;
            cancelBestEffort(fd, allocator);
            return .{ .failure = started.description orelse "Failed to start session" };
        }
        if (std.mem.eql(u8, response.type, "auth_message")) {
            const msg_type = response.auth_message_type orelse "secret";
            if (std.mem.eql(u8, msg_type, "secret") or std.mem.eql(u8, msg_type, "visible")) {
                if (password_sent) {
                    cancelBestEffort(fd, allocator);
                    return .{ .auth_error = response.auth_message orelse "Authentication failed" };
                }
                password_sent = true;
                response = try sendRequest(fd, allocator, PostAuthReq{ .response = password });
            } else {
                // Informational or PAM error prompt: acknowledge with null response.
                response = try sendRequest(fd, allocator, PostAuthReq{ .response = null });
            }
            continue;
        }
        if (std.mem.eql(u8, response.type, "error")) {
            cancelBestEffort(fd, allocator);
            const desc = response.description orelse "Authentication failed";
            if (std.mem.eql(u8, response.error_type orelse "", "auth_error")) {
                return .{ .auth_error = desc };
            }
            return .{ .failure = desc };
        }
        cancelBestEffort(fd, allocator);
        return .{ .failure = "Unexpected greetd response" };
    }

    cancelBestEffort(fd, allocator);
    return .{ .failure = "Too many authentication rounds" };
}

pub fn authenticate(
    allocator: std.mem.Allocator,
    socket_path: []const u8,
    username: []const u8,
    password: []const u8,
    cmd: []const []const u8,
    env: []const []const u8,
) !AuthResult {
    const fd = try connectSocket(socket_path);
    defer _ = close(fd);
    return authenticateOnFd(fd, allocator, username, password, cmd, env);
}

test "greetd IPC round-trip authenticate and start_session" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var pair: [2]c_int = .{ -1, -1 };
    try std.testing.expectEqual(@as(c_int, 0), socketpair(af_unix, sock_stream, 0, &pair));
    defer _ = close(pair[0]);
    defer _ = close(pair[1]);

    const ServerThread = struct {
        fn run(server_fd: c_int) void {
            var local_arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
            defer local_arena.deinit();
            const alloc = local_arena.allocator();

            const req1 = readFrame(server_fd, alloc) catch return;
            if (std.mem.indexOf(u8, req1, "\"create_session\"") == null) return;
            writeFrame(server_fd, "{\"type\":\"auth_message\",\"auth_message_type\":\"secret\",\"auth_message\":\"Password:\"}") catch return;

            const req2 = readFrame(server_fd, alloc) catch return;
            if (std.mem.indexOf(u8, req2, "\"hunter2\"") == null) {
                writeFrame(server_fd, "{\"type\":\"error\",\"error_type\":\"auth_error\",\"description\":\"Invalid password\"}") catch return;
                _ = readFrame(server_fd, alloc) catch {};
                writeFrame(server_fd, "{\"type\":\"success\"}") catch {};
                return;
            }
            writeFrame(server_fd, "{\"type\":\"success\"}") catch return;

            const req3 = readFrame(server_fd, alloc) catch return;
            if (std.mem.indexOf(u8, req3, "\"start_session\"") == null) return;
            writeFrame(server_fd, "{\"type\":\"success\"}") catch return;
        }
    };

    const thread = try std.Thread.spawn(.{}, ServerThread.run, .{pair[1]});
    defer thread.join();

    const cmd = [_][]const u8{ "/usr/local/libexec/dinx-river-session" };
    const env = [_][]const u8{};
    const result = try authenticateOnFd(pair[0], arena, "dinx", "hunter2", &cmd, &env);
    try std.testing.expect(result == .ok);
}

test "greetd IPC surfaces auth_error cleanly" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    var pair: [2]c_int = .{ -1, -1 };
    try std.testing.expectEqual(@as(c_int, 0), socketpair(af_unix, sock_stream, 0, &pair));
    defer _ = close(pair[0]);
    defer _ = close(pair[1]);

    const ServerThread = struct {
        fn run(server_fd: c_int) void {
            var local_arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
            defer local_arena.deinit();
            const alloc = local_arena.allocator();

            _ = readFrame(server_fd, alloc) catch return;
            writeFrame(server_fd, "{\"type\":\"error\",\"error_type\":\"auth_error\",\"description\":\"Wrong credentials\"}") catch return;
            _ = readFrame(server_fd, alloc) catch {};
            writeFrame(server_fd, "{\"type\":\"success\"}") catch {};
        }
    };

    const thread = try std.Thread.spawn(.{}, ServerThread.run, .{pair[1]});
    defer thread.join();

    const cmd = [_][]const u8{ "/usr/local/libexec/dinx-river-session" };
    const env = [_][]const u8{};
    const result = try authenticateOnFd(pair[0], arena, "dinx", "wrong", &cmd, &env);
    switch (result) {
        .auth_error => |msg| try std.testing.expectEqualStrings("Wrong credentials", msg),
        else => return error.ExpectedAuthError,
    }
}
