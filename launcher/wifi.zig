const std = @import("std");
const iv = @import("ink.zig").iv;
const radio = @import("radio.zig");

pub const Display = struct {
    state: radio.State = .unknown,
    name: [65]u8 = .{0} ** 65,
    pending: ?radio.Request = null,
    failed: bool = false,

    pub fn powered(self: Display) bool {
        return self.state != .off and self.state != .unknown;
    }

    pub fn label(self: *const Display) [*:0]const u8 {
        if (self.pending) |request| return if (request == .enable) "Включение…" else "Выключение…";
        if (self.failed) return "Не удалось переключить";
        return switch (self.state) {
            .unknown => "Нет данных",
            .off => "Выключен",
            .idle => "Нет подключения",
            .connecting => "Подключение…",
            .connected => if (self.name[0] == 0) "Подключено" else @ptrCast(&self.name),
        };
    }
};

var child: c_int = 0;
var requested: ?radio.Request = null;
var started: c_long = 0;
var failed = false;

fn seconds() c_long {
    var now: iv.struct_timespec = undefined;
    _ = iv.clock_gettime(iv.CLOCK_MONOTONIC, &now);
    return now.tv_sec;
}

const linux = std.os.linux;
const agent = "/ebrmain/bin/netagent";
var query_pid: c_int = 0;
var query_fd: c_int = -1;
var query_cancelled = false;
var query_started: c_long = 0;
var cached: Display = .{};
var stopping: ?c_long = null;

fn parseInfo(bytes: []const u8) Display {
    var result: Display = .{ .state = .idle };
    var associated: ?bool = null;
    var lines = std.mem.tokenizeAny(u8, bytes, "\r\n");
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "wpa_state=")) associated = std.mem.eql(u8, line, "wpa_state=COMPLETED");
        if (!std.mem.startsWith(u8, line, "ssid=")) continue;
        const name = line[5..];
        if (name.len == 0) continue;
        result.state = .connected;
        if (name.len > result.name.len - 1 or !std.unicode.utf8ValidateSlice(name)) continue;
        for (name, 0..) |byte, i| result.name[i] = if (byte < 32 or byte == 127) ' ' else byte;
    }
    if (associated) |connected| {
        if (!connected) return .{ .state = .idle };
        result.state = .connected;
    }
    return result;
}

fn startQuery() void {
    var pipe: [2]i32 = undefined;
    if (linux.pipe2(&pipe, .{ .CLOEXEC = true, .NONBLOCK = true }) != 0) return;
    const pid = iv.fork();
    if (pid == 0) {
        if (pipe[1] == 1) {
            if (linux.fcntl(1, linux.F.SETFD, 0) != 0) iv._exit(126);
        } else if (linux.dup2(pipe[1], 1) != 1) iv._exit(126);
        _ = iv.execl(agent, agent, @as([*:0]const u8, "net"), @as([*:0]const u8, "info"), @as(?[*:0]const u8, null));
        iv._exit(127);
    }
    _ = linux.close(pipe[1]);
    if (pid < 0) {
        _ = linux.close(pipe[0]);
        return;
    }
    query_cancelled = false;
    query_pid = pid;
    query_fd = pipe[0];
    query_started = seconds();
}

pub fn reading() bool {
    return query_pid > 0;
}

fn collectQuery(cancel: bool) void {
    if (!reading()) return;
    var code: c_int = 0;
    const pid = iv.waitpid(query_pid, &code, iv.WNOHANG);
    if (pid == 0) {
        if (cancel or seconds() - query_started >= 3) {
            _ = iv.kill(query_pid, iv.SIGKILL);
            cached = .{};
        }
        return;
    }
    if (pid < 0 and iv.__errno_location().* != iv.ECHILD) return;
    defer _ = linux.close(query_fd);
    query_pid = 0;
    cached = .{};
    if (cancel or pid < 0 or code != 0) return;
    var buf: [4096]u8 = undefined;
    const size = linux.read(query_fd, &buf, buf.len);
    if (size > 0 and size < buf.len) cached = parseInfo(buf[0..size]);
}

pub fn cancelQuery() void {
    query_cancelled = true;
    collectQuery(true);
    cached = .{};
}

fn power() radio.State {
    const flags = iv.QueryNetwork();
    if (flags < 0 or flags & iv.NET_WIFI == 0) return .unknown;
    return if (flags & iv.NET_WIFIREADY == 0) .off else .idle;
}

fn read() Display {
    const state = power();
    if (state != .idle) {
        cancelQuery();
        return .{ .state = state };
    }
    if (reading() and query_cancelled) collectQuery(true);
    if (!reading()) {
        if (!active()) startQuery();
    } else if (!query_cancelled) collectQuery(false);
    const connection = iv.GetNetState();
    var result = cached;
    result.state = radio.state(true, connection == iv.CONNECTING, connection == iv.CONNECTED or cached.state == .connected);
    return result;
}

pub fn observe() Display {
    var result = read();
    if (child > 0) {
        var code: c_int = 0;
        const pid = iv.waitpid(child, &code, iv.WNOHANG);
        if (pid > 0 or (pid < 0 and iv.__errno_location().* == iv.ECHILD)) {
            child = 0;
            stopping = null;
            if (pid > 0 and code != 0) failed = true;
        } else if (pid == 0) {
            if (stopping) |since| {
                if (seconds() - since >= 2) _ = iv.kill(child, iv.SIGKILL);
            }
        }
    }
    if (requested) |request| {
        const reached = result.state != .unknown and result.powered() == (request == .enable);
        if (child == 0 and reached) {
            requested = null;
            failed = false;
        } else if (failed or seconds() - started >= 60) {
            if (child > 0) {
                stopping = seconds();
                _ = iv.kill(child, iv.SIGTERM);
            }
            requested = null;
            failed = true;
        }
    }
    result.pending = requested;
    result.failed = failed;
    return result;
}

pub fn active() bool {
    return child > 0 or requested != null;
}

pub fn toggle() void {
    if (active()) return;
    const request = radio.toggle(power(), requested) orelse return;
    cancelQuery();
    const direction: [*:0]const u8 = if (request == .enable) "on" else "off";
    const pid = iv.fork();
    if (pid == 0) {
        _ = iv.execl(agent, agent, @as([*:0]const u8, "net"), direction, @as(?[*:0]const u8, null));
        iv._exit(127);
    }
    failed = pid < 0;
    if (failed) return;
    child = pid;
    requested = request;
    started = seconds();
}
