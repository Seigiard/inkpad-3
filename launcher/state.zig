const App = @import("catalog.zig").App;
const std = @import("std");
const controls = @import("controls.zig");
const wifi = @import("wifi.zig");
const sync = @import("sync.zig");

pub const Header = struct {
    now: c_long = 0,
    free_tenths: ?u64 = null,
    battery: i32 = -1,
    charging: bool = false,
};
pub const Light = struct { automatic: ?bool, warmth: i32, on: bool, value: i32 };
pub const Point = struct { x: i32, y: i32 };
pub const Target = enum { kaft, selected };
pub const Action = union(enum) {
    init: struct { night: bool, auto_open: bool, session: ?sync.Status },
    show: struct { header: Header, light: Light, portrait: bool },
    choose: App,
    selected: ?App,
    hide,
    usb,
    services_ready,
    open_kaft,
    failed,
    timeout,
    cancel,
    dismiss,
    down: Point,
    up: Point,
    light: Light,
    minute: Header,
    observed: struct { network: wifi.Display, session: ?sync.Status },
};
pub const Effect = union(enum) {
    none,
    save_theme,
    save_reader: App,
    toggle_wifi,
    sync,
    apps,
    settings,
    power,
    schedule,
    brightness: i32,
    warmth: i32,
    launch: Target,
};
pub const State = struct {
    visible: bool = false,
    closing: bool = false,
    portrait: bool = false,
    selected: ?App = null,
    reader: enum { idle, waiting, opening, failed } = .idle,
    input: controls.Input = .{},
    header: Header = .{},
    network: wifi.Display = .{},
    session: ?sync.Status = null,
    night: bool = false,

    pub fn busy(self: *const State) bool {
        return self.reader == .waiting or self.reader == .opening;
    }

    fn observe(self: *State, light: Light) void {
        self.input.automatic = light.automatic;
        self.input.warmth = light.warmth;
        self.input.observe(light.on, light.value);
    }

    fn launch(self: *State, target: Target) Effect {
        self.input.held = null;
        self.reader = .opening;
        return .{ .launch = target };
    }

    pub fn reduce(self: *State, action: Action) Effect {
        if (self.closing) return .none;
        switch (action) {
            .init => |settings| {
                self.night = settings.night;
                self.session = settings.session;
                self.reader = if (settings.auto_open) .waiting else .idle;
            },
            .show => |screen| {
                self.visible = true;
                self.portrait = screen.portrait;
                self.header = screen.header;
                self.observe(screen.light);
                self.input.held = null;
            },
            .selected => |app| self.selected = app,
            .choose => |app| if (self.visible and !self.busy()) {
                return .{ .save_reader = app };
            },
            .hide, .usb => {
                self.visible = false;
                self.closing = action == .usb;
                self.reader = .idle;
                self.input.held = null;
            },
            .services_ready => if (self.visible and self.reader == .waiting) {
                if (self.portrait) return self.launch(.kaft);
                self.reader = .idle;
            },
            .failed, .timeout => if (self.reader == .opening) {
                self.reader = .failed;
            },
            .minute => |header| self.header = header,
            .light => |light| self.observe(light),
            .observed => |data| {
                self.network = data.network;
                self.session = data.session;
            },
            .dismiss => self.reader = .idle,
            .cancel => self.input.held = null,
            .down, .up, .open_kaft => {
                if (!self.visible or !self.portrait or self.busy()) return .none;
                if (action == .open_kaft) return self.launch(.kaft);
                if (action == .down) {
                    self.input.down(action.down.x, action.down.y);
                    return .none;
                }
                const x = action.up.x;
                const id = self.input.up(x, action.up.y) orelse return .none;
                return switch (id) {
                    .read => self.launch(.selected),
                    .theme => blk: {
                        self.night = !self.night;
                        break :blk .save_theme;
                    },
                    .sync => if (self.session != null) .sync else .none,
                    .wifi => .toggle_wifi,
                    .apps => .apps,
                    .settings => .settings,
                    .power => .power,
                    .schedule => .schedule,
                    .light => .{ .brightness = self.input.toggle() },
                    .brightness => .{ .brightness = controls.intensity(x) },
                    .warmth => .{ .warmth = controls.intensity(x) },
                };
            },
        }
        return .none;
    }
};

fn show(state: *State) void {
    _ = state.reduce(.{ .show = .{ .portrait = true, .header = .{}, .light = .{ .on = true, .value = 50, .warmth = 25, .automatic = false } } });
}

fn tap(state: *State, x: i32, y: i32) Effect {
    _ = state.reduce(.{ .down = .{ .x = x, .y = y } });
    return state.reduce(.{ .up = .{ .x = x, .y = y } });
}

test "a second tap while opening does not request another reader" {
    // #given
    var state: State = .{};
    show(&state);
    try std.testing.expectEqual(Target.selected, tap(&state, 400, 400).launch);
    // #when
    const second = tap(&state, 400, 400);
    // #then
    try std.testing.expect(second == .none);
    try std.testing.expect(tap(&state, 700, 1750) == .none);
    try std.testing.expect(tap(&state, 200, 1050) == .none);
    try std.testing.expect(!state.night);
}

test "resume blocks taps from first frame, opens once and releases on Home" {
    // #given
    var state: State = .{};
    _ = state.reduce(.{ .init = .{ .night = true, .auto_open = true, .session = null } });
    show(&state);
    try std.testing.expect(state.busy());
    try std.testing.expect(tap(&state, 700, 1750) == .none);
    // #when
    try std.testing.expectEqual(Target.kaft, state.reduce(.services_ready).launch);
    show(&state);
    try std.testing.expect(state.busy());
    try std.testing.expect(state.reduce(.services_ready) == .none);
    try std.testing.expect(tap(&state, 1200, 1750) == .none);
    _ = state.reduce(.hide);
    show(&state);
    _ = state.reduce(.timeout);
    // #then
    try std.testing.expect(state.reader == .idle);
    try std.testing.expect(tap(&state, 700, 1750) == .settings);
}

test "interrupted startup never launches from a delayed service response" {
    for ([_]Action{ .hide, .usb }) |interrupt| {
        // #given
        var state: State = .{};
        _ = state.reduce(.{ .init = .{ .night = false, .auto_open = true, .session = null } });
        show(&state);
        // #when
        _ = state.reduce(interrupt);
        show(&state);
        // #then
        try std.testing.expect(state.reduce(.services_ready) == .none);
        try std.testing.expect(!state.busy());
    }
}

test "failure and timeout unlock the screen without replaying a suppressed press" {
    for ([_]Action{ .failed, .timeout }) |err| {
        // #given
        var state: State = .{};
        show(&state);
        try std.testing.expect(state.reduce(.open_kaft) == .launch);
        _ = state.reduce(.{ .down = .{ .x = 700, .y = 1750 } });
        // #when
        _ = state.reduce(err);
        // #then
        try std.testing.expect(state.reader == .failed);
        try std.testing.expect(state.reduce(.{ .up = .{ .x = 700, .y = 1750 } }) == .none);
        try std.testing.expect(tap(&state, 400, 400) == .launch);
    }
}
