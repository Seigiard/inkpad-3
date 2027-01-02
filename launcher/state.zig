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
pub const Power = enum { reboot, shutdown, temporary, restore, enable, trial };
pub const StockFailure = enum { usb, unknown_usb, startup, pending, missing, save };
pub const Phase = union(enum) {
    stock_failed: StockFailure,
    idle,
    waiting,
    opening,
    power: Power,
    failed: enum { reader, reboot, shutdown, restore, enable, trial },

    pub fn overlayText(self: Phase) ?[*:0]const u8 {
        return switch (self) {
            .waiting, .opening => "Открываем читалку…",
            .power => |op| switch (op) {
                .enable, .reboot => "Перезагружаем…",
                .shutdown => "Выключаем…",
                .temporary, .restore => "Открываем рабочий стол PocketBook…",
                .trial => "Запускаем пробный режим…",
            },
            .idle, .failed, .stock_failed => null,
        };
    }

    pub fn notice(self: Phase) [*:0]const u8 {
        if (self == .stock_failed) return switch (self.stock_failed) {
            .usb => "Отключите читалку от компьютера и повторите.",
            .unknown_usb => "Не удалось проверить подключение USB.",
            .startup => "Дождитесь загрузки Launcher и повторите.",
            .pending => "Переход в PocketBook уже запрошен.",
            .missing => "Рабочий стол PocketBook недоступен.",
            .save => "Не удалось сохранить выбор рабочего стола.",
        };
        if (self != .failed) return "";
        return switch (self.failed) {
            .reader => "Читалка не открылась. Нажмите ещё раз.",
            .reboot => "Перезагрузка не началась.",
            .shutdown => "Выключение не началось.",
            .enable => "Не удалось сделать Launcher основным.",
            .restore => "Не удалось открыть рабочий стол PocketBook.",
            .trial => "Проверка не пройдена. Запуск отменён.",
        };
    }
};
pub const Action = union(enum) {
    init: struct { night: bool, auto_open: bool, session: ?sync.Status },
    show: struct { header: Header, light: Light, portrait: bool },
    choose: App,
    selected: ?App,
    hide,
    usb,
    services_ready,
    start_sync,
    open_kaft,
    open_panel,
    confirmed: Power,
    power_timeout,
    preparation_failed,
    stock_failed: StockFailure,
    failed,
    timeout,
    cancel,
    dismiss,
    down: Point,
    up: Point,
    light: Light,
    schedule_sample: Light,
    minute: Header,
    observed: struct { network: wifi.Display, session: ?sync.Status },
};
pub const Effect = union(enum) {
    none,
    start_sync,
    save_theme,
    save_reader: App,
    toggle_wifi,
    stop_sync: c_int,
    apps,
    settings,
    panel,
    power,
    schedule,
    recheck_light: c_int,
    brightness: i32,
    warmth: i32,
    launch: Target,
    change_power: Power,
};
fn syncEffect(session: ?sync.Status) Effect {
    const current = session orelse return .none;
    if (!current.running()) return .start_sync;
    if (current.phase == .stopping or current.pid <= 1) return .none;
    return .{ .stop_sync = current.pid };
}

const schedule_delays = [_]c_int{ 150, 350, 750, 1250, 2500 };

pub const State = struct {
    visible: bool = false,
    closing: bool = false,
    portrait: bool = false,
    selected: ?App = null,
    phase: Phase = .idle,
    input: controls.Input = .{},
    header: Header = .{},
    network: wifi.Display = .{},
    session: ?sync.Status = null,
    night: bool = false,
    light_checks: u8 = 0,

    pub fn busy(self: *const State) bool {
        return self.phase.overlayText() != null;
    }

    fn observe(self: *State, light: Light) void {
        self.input.automatic = light.automatic;
        self.input.warmth = light.warmth;
        self.input.observe(light.on, light.value);
    }

    fn launch(self: *State, target: Target) Effect {
        self.input.held = null;
        self.phase = .opening;
        return .{ .launch = target };
    }

    pub fn reduce(self: *State, action: Action) Effect {
        if (self.closing) return .none;
        switch (action) {
            .init => |settings| {
                self.night = settings.night;
                self.session = settings.session;
                self.phase = if (settings.auto_open) .waiting else .idle;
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
                self.light_checks = 0;
                self.visible = false;
                self.closing = action == .usb;
                self.phase = .idle;
                self.input.held = null;
            },
            .services_ready => if (self.visible and self.phase == .waiting) {
                if (self.portrait) return self.launch(.kaft);
                self.phase = .idle;
            },
            .failed, .timeout => if (self.phase == .opening) {
                self.phase = .{ .failed = .reader };
            },
            .confirmed => |op| if (self.visible and self.portrait and !self.busy()) {
                self.input.held = null;
                self.phase = .{ .power = op };
                return .{ .change_power = op };
            },
            .stock_failed => |reason| if (self.phase == .power and (self.phase.power == .temporary or self.phase.power == .restore)) {
                self.phase = .{ .stock_failed = reason };
            },
            .preparation_failed, .power_timeout => if (self.phase == .power) {
                const op = self.phase.power;
                self.phase = .{ .failed = switch (op) {
                    .shutdown => .shutdown,
                    .reboot => .reboot,
                    .temporary, .restore => .restore,
                    .enable => if (action == .preparation_failed) .enable else .reboot,
                    .trial => if (action == .preparation_failed) .trial else .reboot,
                } };
            },
            .minute => |header| self.header = header,
            .light => |light| self.observe(light),
            .schedule_sample => |light| {
                if (!self.visible or !self.portrait) return .none;
                self.observe(light);
                if (self.light_checks == 0) return .none;
                const delay = schedule_delays[schedule_delays.len - self.light_checks];
                self.light_checks -= 1;
                return .{ .recheck_light = delay };
            },
            .observed => |data| {
                if (self.input.held == .sync and !std.meta.eql(syncEffect(self.session), syncEffect(data.session))) {
                    self.input.held = null;
                }
                self.network = data.network;
                self.session = data.session;
            },
            .dismiss => if (self.phase == .opening) {
                self.phase = .idle;
            },
            .cancel => self.input.held = null,
            .down, .up, .start_sync, .open_kaft, .open_panel => {
                if (!self.visible or !self.portrait or self.busy()) return .none;
                if (action == .start_sync) return .start_sync;
                if (action == .open_panel) return .panel;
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
                    .sync => syncEffect(self.session),
                    .wifi => .toggle_wifi,
                    .apps => .apps,
                    .settings => .settings,
                    .power => .power,
                    .schedule => blk: {
                        self.light_checks = if (self.input.automatic != null) schedule_delays.len else 0;
                        break :blk .schedule;
                    },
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
    try std.testing.expect(state.phase == .idle);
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
        try std.testing.expect(state.phase == .failed);
        try std.testing.expect(state.reduce(.{ .up = .{ .x = 700, .y = 1750 } }) == .none);
        try std.testing.expect(tap(&state, 400, 400) == .launch);
    }
}

test "confirmed power actions own the screen until completion or recovery" {
    for (std.enums.values(Power)) |op| {
        // #given
        var state: State = .{};
        show(&state);
        _ = state.reduce(.{ .down = .{ .x = 700, .y = 1750 } });
        // #when
        const effect = state.reduce(.{ .confirmed = op });
        show(&state);
        _ = state.reduce(.timeout);
        // #then
        try std.testing.expectEqual(op, effect.change_power);
        try std.testing.expect(state.phase.overlayText() != null);
        try std.testing.expect(state.reduce(.{ .confirmed = .shutdown }) == .none);
        try std.testing.expect(state.reduce(.open_kaft) == .none);
        try std.testing.expect(tap(&state, 700, 1750) == .none);
        _ = state.reduce(.power_timeout);
        try std.testing.expect(state.phase.overlayText() == null);
        try std.testing.expect(state.phase.notice()[0] != 0);
        try std.testing.expect(tap(&state, 700, 1750) == .settings);
    }
}

test "all reachable foreground phases recover without another tap or USB" {
    // #given
    var pending: std.ArrayList(State) = .empty;
    defer pending.deinit(std.testing.allocator);
    for ([_]bool{ false, true }) |boot| {
        var state: State = .{};
        _ = state.reduce(.{ .init = .{ .night = false, .auto_open = boot, .session = null } });
        show(&state);
        try pending.append(std.testing.allocator, state);
    }
    const events = [_]Action{
        .start_sync,
        .services_ready,
        .open_kaft,
        .failed,
        .timeout,
        .power_timeout,
        .dismiss,
        .preparation_failed,
        .{ .confirmed = .shutdown },
        .{ .confirmed = .reboot },
        .{ .confirmed = .enable },
        .{ .confirmed = .temporary },
        .{ .confirmed = .restore },
        .{ .confirmed = .trial },
    };
    // #when
    var i: usize = 0;
    while (i < pending.items.len) : (i += 1) {
        const current = pending.items[i];
        for (events) |event| {
            var next = current;
            _ = next.reduce(event);
            for (pending.items) |known| {
                if (std.meta.eql(known.phase, next.phase)) break;
            } else try pending.append(std.testing.allocator, next);
        }
    }
    // #then
    for (pending.items) |current| {
        var recovered = current;
        _ = recovered.reduce(.services_ready);
        _ = recovered.reduce(.timeout);
        _ = recovered.reduce(.power_timeout);
        try std.testing.expect(tap(&recovered, 700, 1750) == .settings);
        var hidden = current;
        _ = hidden.reduce(.hide);
        try std.testing.expect(hidden.reduce(.{ .confirmed = .reboot }) == .none);
        show(&hidden);
        try std.testing.expect(tap(&hidden, 700, 1750) == .settings);
        var closed = current;
        _ = closed.reduce(.usb);
        show(&closed);
        for (events) |event| try std.testing.expect(closed.reduce(event) == .none);
        try std.testing.expect(!closed.visible);
    }
}

test "the control panel only opens on an interactive desktop" {
    // #given
    var state: State = .{};
    try std.testing.expect(state.reduce(.open_panel) == .none);
    show(&state);
    try std.testing.expect(state.reduce(.open_panel) == .panel);
    // #when
    _ = state.reduce(.open_kaft);
    try std.testing.expect(state.reduce(.open_panel) == .none);
    _ = state.reduce(.hide);
    // #then
    try std.testing.expect(state.reduce(.open_panel) == .none);
    show(&state);
    try std.testing.expect(state.reduce(.open_panel) == .panel);
    _ = state.reduce(.usb);
    try std.testing.expect(state.reduce(.open_panel) == .none);
}

test "a shortcut starts sync only on an interactive desktop" {
    // #given
    var state: State = .{};
    show(&state);
    try std.testing.expect(state.reduce(.start_sync) == .start_sync);
    // #when
    _ = state.reduce(.open_kaft);
    try std.testing.expect(state.reduce(.start_sync) == .none);
    _ = state.reduce(.hide);
    try std.testing.expect(state.reduce(.start_sync) == .none);
    // #then
    show(&state);
    try std.testing.expect(state.reduce(.start_sync) == .start_sync);
    _ = state.reduce(.usb);
    try std.testing.expect(state.reduce(.start_sync) == .none);
}

test "releasing Stop after completion cannot start a new sync" {
    // #given
    var state: State = .{ .session = .{ .phase = .transfer, .pid = 42 } };
    show(&state);
    _ = state.reduce(.{ .down = .{ .x = 900, .y = 1500 } });
    // #when
    _ = state.reduce(.{ .observed = .{ .network = .{}, .session = .{ .phase = .done, .pid = 42 } } });
    // #then
    try std.testing.expect(state.reduce(.{ .up = .{ .x = 900, .y = 1500 } }) == .none);
}

test "a pending touch cannot stop a replacement sync worker" {
    // #given
    var state: State = .{ .session = .{ .phase = .transfer, .pid = 42 } };
    show(&state);
    _ = state.reduce(.{ .down = .{ .x = 900, .y = 1500 } });
    // #when
    _ = state.reduce(.{ .observed = .{ .network = .{}, .session = .{ .phase = .starting, .pid = 43 } } });
    // #then
    try std.testing.expect(state.reduce(.{ .up = .{ .x = 900, .y = 1500 } }) == .none);
}

test "Stop remains valid when the same worker starts transferring" {
    // #given
    var state: State = .{ .session = .{ .phase = .peer, .pid = 42 } };
    show(&state);
    _ = state.reduce(.{ .down = .{ .x = 900, .y = 1500 } });
    // #when
    _ = state.reduce(.{ .observed = .{ .network = .{}, .session = .{ .phase = .transfer, .pid = 42 } } });
    // #then
    const effect = state.reduce(.{ .up = .{ .x = 900, .y = 1500 } });
    try std.testing.expectEqual(Effect{ .stop_sync = 42 }, effect);
}

test "SMARTlight can report the new mode before applying its temperature" {
    // #given
    var state: State = .{};
    show(&state);
    var light = Light{ .on = true, .value = 50, .warmth = 37, .automatic = false };
    _ = state.reduce(.{ .light = light });
    try std.testing.expect(tap(&state, 525, 572) == .schedule);

    // #when
    light.automatic = true;
    const next = state.reduce(.{ .schedule_sample = light });
    try std.testing.expect(next == .recheck_light and next.recheck_light > 0);
    light.warmth = 10;
    var effect = state.reduce(.{ .schedule_sample = light });

    // #then
    try std.testing.expectEqual(10, state.input.warmth);
    try std.testing.expect(tap(&state, 702, 907) == .none);
    var remaining: usize = 10;
    while (effect == .recheck_light and remaining > 0) : (remaining -= 1) {
        effect = state.reduce(.{ .schedule_sample = light });
    }
    try std.testing.expect(effect == .none);
    try std.testing.expect(tap(&state, 525, 572) == .schedule);
    light.automatic = false;
    _ = state.reduce(.{ .schedule_sample = light });
    try std.testing.expect(tap(&state, 702, 907) == .warmth);
    _ = state.reduce(.hide);
    try std.testing.expect(state.reduce(.{ .schedule_sample = light }) == .none);
}
