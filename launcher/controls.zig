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

pub const notice_area = row(444, 52);
pub const light_area = row(496, 496);
pub const sync_area = row(1354, 288);
pub const sync_content = row(sync_area.y + 48, sync_area.h - 96);
pub const footer_top = sync_area.y + sync_area.h;
pub const network_status: Box = .{ .x = 356, .y = 1170, .w = 788, .h = 184 };

pub const Control = enum {
    read,
    light,
    schedule,
    brightness,
    warmth,
    theme,
    wifi,
    sync,
    apps,
    settings,
    power,

    pub fn box(self: Control) Box {
        return switch (self) {
            .read => row(154, 290),
            .light => row(496, 152),
            .brightness => row(648, 172),
            .warmth => row(820, 172),
            .schedule => .{ .x = 500, .y = 496, .w = 644, .h = 152 },
            .theme => row(996, 170),
            .wifi => row(1170, 184),
            .sync => .{ .x = 770, .y = 1434, .w = 574, .h = 128 },
            .apps => .{ .x = 60, .y = footer_top, .w = 416, .h = 230 },
            .settings => .{ .x = 494, .y = footer_top, .w = 416, .h = 230 },
            .power => .{ .x = 928, .y = footer_top, .w = 416, .h = 230 },
        };
    }

    pub fn hit(x: i32, y: i32) ?Control {
        if (Control.schedule.box().contains(x, y)) return .schedule;
        if (network_status.contains(x, y)) return null;
        for (std.enums.values(Control)) |item| {
            if (!item.box().contains(x, y)) continue;
            if ((item == .brightness or item == .warmth) and (x < track_start - 48 or x > track_end + 48)) return null;
            return item;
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
    warmth: i32 = -1,
    automatic: ?bool = null,

    pub fn observe(self: *Input, on: bool, value: i32) void {
        if (value > 0 and value <= 100) self.last = value;
        self.level = if (on) self.last else 0;
    }

    pub fn toggle(self: Input) i32 {
        return if (self.level > 0) 0 else self.last;
    }

    pub fn enabled(self: Input, id: Control) bool {
        return switch (id) {
            .brightness => self.level > 0,
            .warmth => self.level > 0 and self.warmth >= 0 and self.warmth <= 100 and !(self.automatic orelse true),
            .schedule => self.level > 0 or self.automatic == null,
            else => true,
        };
    }

    pub fn down(self: *Input, x: i32, y: i32) void {
        self.held = Control.hit(x, y);
    }

    pub fn up(self: *Input, x: i32, y: i32) ?Control {
        defer self.held = null;
        const id = self.held orelse return null;
        if (!self.enabled(id) or Control.hit(x, y) != id) return null;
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

pub const track_start = 340;
pub const track_end = 1064;
pub const track_width = track_end - track_start;

pub fn intensity(x: i32) i32 {
    const offset: i32 = @min(track_end, @max(track_start, x)) - track_start;
    return @divTrunc(offset * 100 + track_width / 2, track_width);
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

test "scheduled warmth blocks color changes but keeps brightness available" {
    // #given
    var input: Input = .{};
    input.observe(true, 35);
    input.warmth = 60;
    input.automatic = true;
    // #when
    input.down(702, 734);
    const brightness = input.up(702, 734);
    input.down(702, 907);
    const color = input.up(702, 907);
    // #then
    try std.testing.expectEqual([_]?Control{ .brightness, null }, [_]?Control{ brightness, color });
}

test "both sliders ignore touches with the light off" {
    // #given
    var input: Input = .{};
    input.observe(false, 0);
    input.warmth = 60;
    input.automatic = false;
    // #when
    input.down(702, 734);
    const brightness = input.up(702, 734);
    input.down(702, 907);
    const color = input.up(702, 907);
    // #then
    try std.testing.expectEqual([_]?Control{ null, null }, [_]?Control{ brightness, color });
}

test "touching the brightness caption cannot switch the light off" {
    // #given
    var input: Input = .{};
    input.observe(true, 35);
    // #when
    input.down(110, 734);
    // #then
    try std.testing.expectEqual(null, input.up(110, 734));
}

test "the network name is informational and only the label and switch toggle power" {
    // #given
    var input: Input = .{};
    // #when
    input.down(750, 1260);
    const name = input.up(750, 1260);
    input.down(190, 1260);
    const label = input.up(190, 1260);
    input.down(1240, 1260);
    const power = input.up(1240, 1260);
    // #then
    try std.testing.expectEqual([_]?Control{ null, .wifi, .wifi }, [_]?Control{ name, label, power });
}

test "sliding across footer actions cancels the tap" {
    // #given
    var input: Input = .{};
    // #when
    input.down(702, 1757);
    // #then
    try std.testing.expectEqual(null, input.up(1150, 1757));
}
