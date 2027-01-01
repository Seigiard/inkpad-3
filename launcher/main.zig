const home = @import("home.zig");
const sync = @import("sync.zig");
const wifi = @import("wifi.zig");
const std = @import("std");
const ink = @import("ink.zig");
const iv = ink.iv;
const controls = @import("controls.zig");
const view = @import("view.zig");

const footer = @import("footer.zig");
const data = "/mnt/ext1/applications/launcher-poc/";
var input: controls.Input = .{};
var night = false;
var visible = false;
var closing = false;
var ready = false;
var notice: [*:0]const u8 = "";
var start: iv.struct_timespec = undefined;
var measured = false;

fn readLight() void {
    input.automatic = ink.scheduled();
    input.warmth = iv.GetFrontlightColor();
    input.observe(iv.GetFrontlightEnabled() > 0, iv.GetFrontlightState());
}

fn refreshPrimary() void {
    view.primary(input.opening, notice);
    const b = controls.Control.read.box();
    iv.PartialUpdate(b.x, b.y, b.w, b.h + controls.notice_area.h);
}

fn timeout(_: ?*anyopaque) callconv(.c) void {
    if (!visible or !input.opening or !view.portrait()) return;
    input.opening = false;
    notice = "Читалка не открылась. Нажмите ещё раз.";
    refreshPrimary();
}

fn launch() void {
    notice = "";
    refreshPrimary();
    const result = footer.openReader();
    if (result != .opened) {
        input.opening = false;
        refreshPrimary();
        if (result == .reboot) footer.confirmReboot() else footer.chooseReader();
    } else {
        iv.SetWeakTimerEx("launcher-open", timeout, null, 15000);
    }
}

var network: wifi.Display = .{};
var settling: u8 = 0;
var last_sync: sync.Status = .{};

fn refreshSync() void {
    if (!sync.available) return;
    sync.poll();
    if (sync.status.running()) iv.BanSleep(6);
    if (!std.meta.eql(sync.status, last_sync)) {
        last_sync = sync.status;
        view.syncRow();
        const b = controls.sync_content;
        iv.PartialUpdate(b.x, b.y, b.w, b.h);
    }
}

fn pollNetwork(_: ?*anyopaque) callconv(.c) void {
    iv.ClearTimerEx(pollNetwork, null);
    if (!visible or closing or !view.portrait()) return;
    refreshSync();
    const next = wifi.observe();
    if (!std.meta.eql(next, network)) {
        network = next;
        view.network(network);
        const b = controls.Control.wifi.box();
        iv.PartialUpdate(b.x, b.y, b.w, b.h);
    }
    if (settling > 0) settling -= 1;
    if (sync.status.running() or wifi.active() or settling > 0 or network.state == .connecting)
        iv.SetWeakTimerEx("launcher-wifi", pollNetwork, null, 1000);
}

fn action(id: controls.Control, x: i32) void {
    switch (id) {
        .read => launch(),
        .sync => {
            sync.tap();
            pollNetwork(null);
        },
        .wifi => {
            sync.manualWifi();
            wifi.toggle();
            settling = 10;
            pollNetwork(null);
        },
        .apps => footer.applications(),
        .settings => footer.settings(),
        .power => footer.power(),
        .theme => {
            night = !night;
            if (night) {
                const f = iv.fopen(data ++ "night", "w");
                if (f != null) _ = iv.fclose(f);
            } else {
                _ = iv.unlink(data ++ "night");
            }
            view.draw(input, night, notice, network);
            painted = input;
        },
        .brightness, .light, .warmth, .schedule => {
            readLight();
            if (input.enabled(id)) switch (id) {
                .schedule => ink.changeSchedule(),
                .warmth => {
                    const value = controls.intensity(x);
                    if (value != input.warmth) iv.SetFrontlightColor(value);
                },
                .brightness, .light => {
                    const target = if (id == .light) input.toggle() else controls.intensity(x);
                    if (target != input.level) {
                        if (target == 0 or input.level == 0) iv.SetFrontlightEnabled(@intFromBool(target > 0));
                        if (target > 0) iv.SetFrontlightState(target);
                    }
                },
                else => unreachable,
            };
            readLight();
            repaintLight();
        },
    }
}

var painted: controls.Input = .{};

fn repaintLight() void {
    if (input.level == painted.level and input.automatic == painted.automatic and input.warmth == painted.warmth) return;
    view.lighting(input);
    painted = input;
    const b = controls.light_area;
    iv.PartialUpdate(b.x, b.y, b.w, b.h);
}

fn scheduleRefresh() void {
    iv.ClearTimerEx(refresh, null);
    const seconds: c_int = @intCast(@mod(iv.time(null), 60));
    iv.SetWeakTimerEx("launcher-minute", refresh, null, (60 - seconds) * 1000);
}

fn refresh(_: ?*anyopaque) callconv(.c) void {
    if (!visible or closing or !view.portrait()) return;
    view.status();
    iv.PartialUpdate(60, 24, 1284, 104);
    readLight();
    repaintLight();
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
    switch (kind) {
        iv.EVT_POINTERDOWN, iv.EVT_KEYPRESS, iv.EVT_HIDE, iv.EVT_BACKGROUND, iv.EVT_USBSTORE_IN => home.cancelResume(),
        else => {},
    }
    if (closing and kind != iv.EVT_EXIT) return 0;
    switch (kind) {
        iv.EVT_INIT => {
            iv.OpenScreen();
            home.init();
            iv.SetPanelType(iv.PANEL_DISABLED);
            ink.initSchedule();
            sync.init();
            ready = view.init();
            if (!ready) iv.CloseApp();
            night = iv.access(data ++ "night", iv.F_OK) == 0;
        },
        iv.EVT_FOREGROUND, iv.EVT_SHOW, iv.EVT_REPAINT, iv.EVT_ORIENTATION => {
            if (!ready) return 0;
            if ((kind == iv.EVT_REPAINT or kind == iv.EVT_ORIENTATION) and !visible) return 0;
            if (kind == iv.EVT_FOREGROUND and visible) return 0;
            if (!visible) {
                home.trace("visible");
                input.opening = false;
                notice = "";
                visible = true;
            }
            input.held = null;
            readLight();
            view.draw(input, night, notice, network);
            painted = input;
            if (view.portrait()) {
                scheduleRefresh();
                iv.ClearTimerEx(pollNetwork, null);
                iv.SetWeakTimerEx("launcher-wifi", pollNetwork, null, 100);
            }
            if (!measured and view.portrait()) {
                measured = true;
                recordStart();
                home.firstFrame();
            }
        },
        iv.EVT_HIDE, iv.EVT_BACKGROUND, iv.EVT_USBSTORE_IN => {
            visible = false;
            input.held = null;
            iv.ClearTimerEx(timeout, null);
            iv.ClearTimerEx(refresh, null);
            iv.ClearTimerEx(pollNetwork, null);
            home.trace(switch (kind) {
                iv.EVT_USBSTORE_IN => "USB storage in",
                iv.EVT_HIDE => "hide",
                else => "background",
            });
            if (kind == iv.EVT_USBSTORE_IN or ink.usbConnected() > 0) sync.handoff();
            if (kind == iv.EVT_USBSTORE_IN) {
                home.usbStoreIn();
                closing = true;
                iv.CloseApp();
            }
        },
        iv.EVT_SAVESTATE => home.trace("save state"),
        iv.EVT_FSINCOMING => home.trace("filesystem incoming"),
        iv.EVT_FSCHANGED => home.trace("filesystem changed"),
        iv.EVT_USBSTORE_OUT => home.trace("USB storage out"),
        iv.EVT_NET_CONNECTED, iv.EVT_NET_DISCONNECTED, iv.EVT_PANEL_NETWORK => pollNetwork(null),
        iv.EVT_PANEL_FRONT_LIGHT, iv.EVT_FOCUS => {
            if (ready and visible and view.portrait()) {
                readLight();
                repaintLight();
                pollNetwork(null);
            }
        },
        iv.EVT_POINTERDOWN => if (visible) {
            input.down(x, y);
        },
        iv.EVT_POINTERCANCEL => input.held = null,
        iv.EVT_POINTERUP => {
            if (!visible) return 0;
            if (!view.portrait()) iv.CloseApp() else if (input.up(x, y)) |id| action(id, x);
        },
        iv.EVT_KEYPRESS => if (x == iv.IV_KEY_BACK) {
            iv.CloseApp();
        },
        iv.EVT_EXIT => {
            home.trace("exit");
            if (!closing and ink.usbConnected() > 0) sync.handoff();
            home.stop();
            iv.ClearTimerEx(timeout, null);
            iv.ClearTimerEx(refresh, null);
            iv.ClearTimerEx(pollNetwork, null);
            view.close();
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
    return 0;
}
