const home = @import("home.zig");
const sync = @import("sync.zig");
const wifi = @import("wifi.zig");
const std = @import("std");
const ink = @import("ink.zig");
const iv = ink.iv;
const catalog = @import("catalog.zig");
const view = @import("view.zig");

const footer = @import("footer.zig");
const data = "/mnt/ext1/applications/launcher-poc/";
const model = @import("state.zig");
var state: model.State = .{};
var ready = false;
var start: iv.struct_timespec = undefined;
var measured = false;
var settling: u8 = 0;

fn header() model.Header {
    var fs: iv.struct_statvfs = undefined;
    return .{
        .now = iv.time(null),
        .free_tenths = if (iv.statvfs("/mnt/ext1", &fs) == 0) @as(u64, fs.f_bavail) * fs.f_frsize / 100000000 else null,
        .battery = iv.GetBatteryPower(),
        .charging = iv.IsCharging() > 0,
    };
}

fn readLight() model.Light {
    return .{ .automatic = ink.scheduled(), .warmth = iv.GetFrontlightColor(), .on = iv.GetFrontlightEnabled() > 0, .value = iv.GetFrontlightState() };
}

fn dispatch(action: model.Action) void {
    const previous = state;
    const effect = state.reduce(action);
    view.render(&previous, &state, action == .show);
    perform(effect);
}

fn servicesReady() void {
    dispatch(.services_ready);
}

fn timeout(_: ?*anyopaque) callconv(.c) void {
    dispatch(.timeout);
}

fn powerTimeout(_: ?*anyopaque) callconv(.c) void {
    dispatch(.power_timeout);
}

fn changePower(op: model.Power) void {
    iv.WaitForUpdateComplete();
    switch (op) {
        .temporary, .restore => {
            if (home.selectStock(if (op == .temporary) .temporary else .permanent)) |reason| return dispatch(.{ .stock_failed = reason });
            iv.CloseApp();
            return;
        },
        .enable => if (!home.enable()) return dispatch(.preparation_failed),
        .trial => if (!home.arm()) return dispatch(.preparation_failed),
        .shutdown, .reboot => home.beforePowerChange(),
    }
    iv.SetHardTimerEx("launcher-power", powerTimeout, null, 15000);
    if (op == .shutdown) {
        iv.PowerOff();
    } else if (iv.iv_ipc_request(iv.MSG_REBOOT, 1, null, 0, 0) < 0) {
        iv.ClearTimerEx(powerTimeout, null);
        dispatch(.power_timeout);
    }
}

fn perform(effect: model.Effect) void {
    switch (effect) {
        .none => {},
        .launch => |target| {
            const result = footer.openReader(target, &state.selected);
            if (target == .kaft) home.trace(if (result == .opened) "Kaft requested" else "Kaft failed");
            switch (result) {
                .opened => if (state.busy()) {
                    iv.SetWeakTimerEx("launcher-open", timeout, null, 15000);
                },
                .sync => {
                    dispatch(.dismiss);
                    dispatch(.start_sync);
                },
                .failed => dispatch(.failed),
                .missing, .reboot => {
                    dispatch(.dismiss);
                    if (result == .reboot) footer.confirmReboot() else footer.chooseReader();
                },
            }
        },
        .start_sync => {
            sync.start();
            pollNetwork(null);
        },
        .stop_sync => |pid| {
            sync.stopSession(pid);
            pollNetwork(null);
        },
        .toggle_wifi => {
            sync.manualWifi();
            wifi.toggle();
            settling = 10;
            pollNetwork(null);
        },
        .apps => footer.applications(),
        .panel => ink.openPanel(),
        .settings => footer.settings(),
        .save_reader => |app| {
            if (catalog.save(&app)) {
                dispatch(.{ .selected = app });
            } else {
                iv.Message(iv.ICON_ERROR, "Читалка", "Не удалось сохранить выбор", 2500);
            }
        },
        .power => footer.power(),
        .change_power => |op| changePower(op),
        .save_theme => {
            if (state.night) {
                const f = iv.fopen(data ++ "night", "w");
                if (f != null) _ = iv.fclose(f);
            } else {
                _ = iv.unlink(data ++ "night");
            }
        },
        .schedule => {
            iv.ClearTimerEx(sampleSchedule, null);
            ink.changeSchedule();
            sampleSchedule(null);
        },
        .recheck_light => |delay| iv.SetWeakTimerEx("launcher-light", sampleSchedule, null, delay),
        .brightness, .warmth => {
            const light = state.input;
            switch (effect) {
                .warmth => |value| if (value != light.warmth) {
                    iv.SetFrontlightColor(value);
                },
                .brightness => |target| if (target != light.level) {
                    if (target == 0 or light.level == 0) iv.SetFrontlightEnabled(@intFromBool(target > 0));
                    if (target > 0) iv.SetFrontlightState(target);
                },
                else => unreachable,
            }
            dispatch(.{ .light = readLight() });
        },
    }
}

fn sampleSchedule(_: ?*anyopaque) callconv(.c) void {
    if (state.visible and state.portrait and !state.closing) dispatch(.{ .schedule_sample = readLight() });
}

fn session() ?sync.Status {
    return if (sync.available) sync.status else null;
}

fn pollNetwork(_: ?*anyopaque) callconv(.c) void {
    iv.ClearTimerEx(pollNetwork, null);
    if (!state.visible or !state.portrait) return;
    const network = wifi.observe();
    sync.observeNetwork(network);
    if (sync.status.running()) iv.BanSleep(6);
    dispatch(.{ .observed = .{ .session = session(), .network = network } });
    if (wifi.reading()) {
        iv.SetWeakTimerEx("launcher-wifi", pollNetwork, null, 250);
        return;
    }
    if (settling > 0) settling -= 1;
    if (sync.status.running() or wifi.active() or settling > 0 or state.network.state == .connecting)
        iv.SetWeakTimerEx("launcher-wifi", pollNetwork, null, 1000);
}

fn scheduleRefresh() void {
    iv.ClearTimerEx(refresh, null);
    const seconds: c_int = @intCast(@mod(iv.time(null), 60));
    iv.SetWeakTimerEx("launcher-minute", refresh, null, (60 - seconds) * 1000);
}

fn refresh(_: ?*anyopaque) callconv(.c) void {
    if (!state.visible or !state.portrait) return;
    dispatch(.{ .minute = header() });
    dispatch(.{ .light = readLight() });
    pollNetwork(null);
    scheduleRefresh();
}

fn recordStart() void {
    var end: iv.struct_timespec = undefined;
    _ = iv.clock_gettime(iv.CLOCK_MONOTONIC, &end);
    const ms = (end.tv_sec - start.tv_sec) * 1000 + @divTrunc(end.tv_nsec - start.tv_nsec, 1000000);
    const f = iv.fopen(data ++ "starts.log", "a");
    if (f != null) {
        _ = iv.fprintf(f, "%ld ms\n", ms);
        _ = iv.fclose(f);
    }
}

fn event(kind: c_int, x: c_int, y: c_int) callconv(.c) c_int {
    if (state.closing and kind != iv.EVT_EXIT) return 0;
    switch (kind) {
        iv.EVT_INIT => {
            iv.OpenScreen();
            const auto_open = home.init(servicesReady);
            iv.SetPanelType(iv.PANEL_DISABLED);
            ink.initSchedule();
            sync.init();
            ready = view.init();
            if (ready) footer.init(dispatch, &state.selected);
            if (!ready) iv.CloseApp();
            dispatch(.{ .init = .{ .night = iv.access(data ++ "night", iv.F_OK) == 0, .auto_open = auto_open, .session = session() } });
        },
        iv.EVT_FOREGROUND, iv.EVT_SHOW, iv.EVT_REPAINT, iv.EVT_ORIENTATION => {
            if (!ready) return 0;
            if ((kind == iv.EVT_REPAINT or kind == iv.EVT_ORIENTATION) and !state.visible) return 0;
            if (kind == iv.EVT_FOREGROUND and state.visible) return 0;
            if (!state.visible) {
                sync.resumeStorage();
                home.trace("visible");
                dispatch(.{ .selected = catalog.selected() });
            }
            dispatch(.{ .show = .{ .portrait = view.portrait(), .header = header(), .light = readLight() } });
            if (state.portrait) {
                scheduleRefresh();
                iv.ClearTimerEx(pollNetwork, null);
                iv.SetWeakTimerEx("launcher-wifi", pollNetwork, null, 100);
            }
            if (!measured and state.portrait) {
                measured = true;
                recordStart();
                home.firstFrame();
            }
            if (kind == iv.EVT_SHOW) footer.shown();
        },
        iv.EVT_HIDE, iv.EVT_BACKGROUND, iv.EVT_USBSTORE_IN => {
            wifi.cancelQuery();
            dispatch(if (kind == iv.EVT_USBSTORE_IN) .usb else .hide);
            iv.ClearTimerEx(timeout, null);
            iv.ClearTimerEx(powerTimeout, null);
            iv.ClearTimerEx(refresh, null);
            iv.ClearTimerEx(sampleSchedule, null);
            iv.ClearTimerEx(pollNetwork, null);
            home.trace(switch (kind) {
                iv.EVT_USBSTORE_IN => "USB storage in",
                iv.EVT_HIDE => "hide",
                else => "background",
            });
            if (kind == iv.EVT_USBSTORE_IN or ink.usbConnected() > 0) sync.requestHandoff();
            if (kind == iv.EVT_USBSTORE_IN) {
                home.usbStoreIn();
                sync.finishHandoff();
                iv.CloseApp();
            }
        },
        iv.EVT_SAVESTATE => home.trace("save state"),
        iv.EVT_FSINCOMING => home.trace("filesystem incoming"),
        iv.EVT_FSCHANGED => home.trace("filesystem changed"),
        iv.EVT_USBSTORE_OUT => {
            home.trace("USB storage out");
            sync.resumeStorage();
        },
        iv.EVT_NET_CONNECTED, iv.EVT_NET_DISCONNECTED, iv.EVT_PANEL_NETWORK => pollNetwork(null),
        iv.EVT_PANEL_FRONT_LIGHT, iv.EVT_FOCUS => {
            if (ready and state.visible and state.portrait) {
                dispatch(.{ .light = readLight() });
                pollNetwork(null);
            }
        },
        iv.EVT_POINTERDOWN => dispatch(.{ .down = .{ .x = x, .y = y } }),
        iv.EVT_POINTERCANCEL => dispatch(.cancel),
        iv.EVT_POINTERUP => {
            if (!state.visible) return 0;
            if (!state.portrait) {
                iv.CloseApp();
            } else {
                if (!state.busy() and state.input.held != null) dispatch(.{ .light = readLight() });
                dispatch(.{ .up = .{ .x = x, .y = y } });
            }
        },
        iv.EVT_KEYPRESS => if (x == iv.IV_KEY_BACK and !state.busy()) {
            iv.CloseApp();
        },
        iv.EVT_EXIT => {
            wifi.cancelQuery();
            home.trace("exit");
            if (!state.closing and ink.usbConnected() > 0) {
                sync.requestHandoff();
                home.usbStoreIn();
                sync.finishHandoff();
            }
            home.stop();
            iv.ClearTimerEx(timeout, null);
            iv.ClearTimerEx(powerTimeout, null);
            iv.ClearTimerEx(refresh, null);
            iv.ClearTimerEx(sampleSchedule, null);
            iv.ClearTimerEx(pollNetwork, null);
            footer.close();
            view.close();
            home.cleanExit();
            // InkView may terminate the process as soon as EVT_EXIT returns.
            if (!state.closing) home.finishHandoff();
        },
        else => {},
    }
    return 0;
}

pub export fn main(argc: c_int, args: [*][*:0]const u8) c_int {
    home.persistent = argc == 2 and std.mem.eql(u8, std.mem.span(args[1]), "--home");
    home.trial = argc == 2 and std.mem.eql(u8, std.mem.span(args[1]), "--home-trial");
    _ = iv.clock_gettime(iv.CLOCK_MONOTONIC, &start);
    iv.InkViewMain(event);
    if (!state.closing) home.finishHandoff();
    return 0;
}
