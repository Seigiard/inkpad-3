const std = @import("std");

pub const Box = struct {
    x: i32,
    y: i32,
    w: i32,
    h: i32,

    pub fn contains(b: Box, x: i32, y: i32) bool {
        return x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h;
    }
};

pub const Control = enum {
    read,
    light,
    brightness,
    theme,
    exit,

    pub fn box(self: Control) Box {
        return switch (self) {
            .read => row(222, 420),
            .light => row(742, 164),
            .brightness => row(1010, 160),
            .theme => row(1250, 180),
            .exit => row(1612, 160),
        };
    }

    pub fn hit(x: i32, y: i32) ?Control {
        for (std.enums.values(Control)) |item| {
            if (item.box().contains(x, y)) return item;
        }
        return null;
    }
};

pub fn row(y: i32, h: i32) Box {
    return .{ .x = 60, .y = y, .w = 1284, .h = h };
}

pub const Input = struct {
    held: ?Control = null,
    opening: bool = false,
    last: i32 = 25,
    level: i32 = 0,

    pub fn observe(self: *Input, on: bool, value: i32) void {
        if (value > 0 and value <= 100) self.last = value;
        self.level = if (on) self.last else 0;
    }

    pub fn toggle(self: Input) i32 {
        return if (self.level > 0) 0 else self.last;
    }

    pub fn down(self: *Input, x: i32, y: i32) void {
        self.held = Control.hit(x, y);
    }

    pub fn up(self: *Input, x: i32, y: i32) ?Control {
        defer self.held = null;
        const id = self.held orelse return null;
        if (!id.box().contains(x, y)) return null;
        if (id == .read) {
            if (self.opening) return null;
            self.opening = true;
        }
        return id;
    }
};

test "a second tap while opening does not request another reader" {
    // #given
    var input: Input = .{};
    input.down(400, 400);
    try std.testing.expectEqual(Control.read, input.up(400, 400));
    // #when
    input.down(400, 400);
    // #then
    try std.testing.expectEqual(null, input.up(400, 400));
}

test "turning the light back on restores the previous intensity" {
    // #given
    var input: Input = .{};
    input.observe(true, 73);
    // #when
    input.observe(false, 0);
    // #then
    try std.testing.expectEqual(73, input.toggle());
}

pub fn intensity(x: i32) i32 {
    const offset: i32 = @min(1314, @max(90, x)) - 90;
    return @divTrunc(offset * 100 + 612, 1224);
}

test "the brightness track spans the whole percentage range" {
    // #given
    const points = [_]i32{ 60, 702, 1340 };
    // #when
    var actual: [3]i32 = undefined;
    for (points, 0..) |x, i| actual[i] = intensity(x);
    // #then
    try std.testing.expectEqual([_]i32{ 0, 50, 100 }, actual);
}
