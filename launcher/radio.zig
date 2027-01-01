const std = @import("std");

pub const State = enum { unknown, off, idle, connecting, connected };
pub const Request = enum { enable, disable };

pub fn state(ready: bool, connecting: bool, connected: bool) State {
    if (!ready) return .off;
    if (connecting) return .connecting;
    if (!connected) return .idle;
    return .connected;
}

pub fn toggle(current: State, pending: ?Request) ?Request {
    if (pending != null) return null;
    return switch (current) {
        .unknown => null,
        .off => .enable,
        else => .disable,
    };
}

test "power alone does not establish a connection" {
    // #given
    const powered = true;
    // #when
    const display = state(powered, false, false);
    // #then
    try std.testing.expectEqual(State.idle, display);
}

test "a repeated tap cannot start a second request" {
    // #given
    const pending = toggle(.off, null);
    // #when
    const second = toggle(.off, pending);
    // #then
    try std.testing.expectEqual(null, second);
}
