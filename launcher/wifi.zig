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
            .idle => "Выбрать сеть",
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

fn read() Display {
    const flags = iv.QueryNetwork();
    if (flags < 0 or flags & iv.NET_WIFI == 0) return .{};
    if (flags & iv.NET_WIFIREADY == 0) return .{ .state = .off };
    const info = iv.NetInfo();
    const connected = info != null and info.*.connected != 0;
    var result: Display = .{ .state = radio.state(true, !connected and iv.GetNetState() == iv.CONNECTING, connected) };
    if (connected) {
        const name = std.mem.sliceTo(&info.*.name, 0);
        if (std.unicode.utf8ValidateSlice(name)) {
            for (name, 0..) |byte, i| result.name[i] = if (byte < 32 or byte == 127) ' ' else byte;
        }
    }
    return result;
}

pub fn observe() Display {
    var result = read();
    if (child > 0) {
        var code: c_int = 0;
        const pid = iv.waitpid(child, &code, iv.WNOHANG);
        if (pid > 0 or (pid < 0 and iv.__errno_location().* == iv.ECHILD)) {
            child = 0;
            if (pid > 0 and code != 0) failed = true;
        }
    }
    if (requested) |request| {
        const reached = result.state != .unknown and result.powered() == (request == .enable);
        if (child == 0 and reached) {
            requested = null;
            failed = false;
        } else if (failed or seconds() - started >= 60) {
            if (child > 0) _ = iv.kill(child, iv.SIGTERM);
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
    const request = radio.toggle(read().state, requested) orelse return;
    const agent = "/ebrmain/bin/netagent";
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

pub fn choose() void {
    if (active() or !read().powered()) return;
    failed = false;
    _ = iv.NetConnect(null);
}
