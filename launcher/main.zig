const iv = @import("ink.zig").iv;
const controls = @import("controls.zig");
const view = @import("view.zig");

const kaft = "/mnt/ext1/applications/kaft.app";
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
    input.observe(iv.GetFrontlightEnabled() > 0, iv.GetFrontlightState());
}

fn refreshPrimary() void {
    view.primary(input.opening, notice);
    iv.PartialUpdate(60, 222, 1284, 516);
}

fn timeout(_: ?*anyopaque) callconv(.c) void {
    if (!visible or !input.opening or !view.portrait()) return;
    input.opening = false;
    notice = "Kaft не появился. Нажмите ещё раз.";
    refreshPrimary();
}

fn launch() void {
    notice = "";
    refreshPrimary();
    if (iv.access(kaft, iv.X_OK) != 0 or
        iv.OpenTask(kaft, 0, null, iv.TASK_MAKEACTIVE | iv.TASK_SINGLEINSTANCE) < 0)
    {
        input.opening = false;
        notice = "Не удалось открыть Kaft. Повторите попытку.";
        refreshPrimary();
    } else {
        iv.SetWeakTimerEx("launcher-open", timeout, null, 15000);
    }
}

fn action(id: controls.Control, x: i32) void {
    switch (id) {
        .read => launch(),
        .exit => iv.CloseApp(),
        .theme => {
            night = !night;
            if (night) {
                const f = iv.fopen(data ++ "night", "w");
                if (f != null) _ = iv.fclose(f);
            } else {
                _ = iv.unlink(data ++ "night");
            }
            view.draw(input, night, notice);
        },
        .brightness, .light => {
            readLight();
            if (id == .brightness and input.level == 0) return;
            const target = if (id == .light) input.toggle() else controls.intensity(x);
            if (target == input.level) return;
            if (target == 0 or input.level == 0) iv.SetFrontlightEnabled(@intFromBool(target > 0));
            if (target > 0) iv.SetFrontlightState(target);
            readLight();
            view.lighting(input.level);
            iv.PartialUpdate(60, 742, 1284, 428);
        },
    }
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
    if (closing and kind != iv.EVT_EXIT) return 0;
    switch (kind) {
        iv.EVT_INIT => {
            iv.OpenScreen();
            iv.SetPanelType(iv.PANEL_DISABLED);
            ready = view.init();
            if (!ready) iv.CloseApp();
            night = iv.access(data ++ "night", iv.F_OK) == 0;
        },
        iv.EVT_FOREGROUND, iv.EVT_SHOW, iv.EVT_REPAINT, iv.EVT_ORIENTATION => {
            if (!ready) return 0;
            if ((kind == iv.EVT_REPAINT or kind == iv.EVT_ORIENTATION) and !visible) return 0;
            if (kind == iv.EVT_FOREGROUND and visible) return 0;
            if (!visible) {
                input.opening = false;
                notice = "";
                visible = true;
            }
            input.held = null;
            readLight();
            view.draw(input, night, notice);
            if (!measured and view.portrait()) {
                measured = true;
                recordStart();
            }
        },
        iv.EVT_HIDE, iv.EVT_BACKGROUND, iv.EVT_USBSTORE_IN => {
            visible = false;
            input.held = null;
            iv.ClearTimerEx(timeout, null);
            if (kind == iv.EVT_USBSTORE_IN) {
                closing = true;
                iv.CloseApp();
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
            iv.ClearTimerEx(timeout, null);
            view.close();
        },
        else => {},
    }
    return 0;
}

pub export fn main() c_int {
    _ = iv.clock_gettime(iv.CLOCK_MONOTONIC, &start);
    iv.InkViewMain(event);
    return 0;
}
