const std = @import("std");
const ink = @import("ink.zig");
const iv = ink.iv;
const dir = "/mnt/ext1/applications/launcher-poc/";
const previous = dir ++ "home.previous";
const desktop = "/mnt/ext1/system/bin/bookshelf.app";
const candidate = dir ++ "home.new";
const guard = "/tmp/inkpad-home-armed";
const script = @embedFile("home-once.sh");
const Command = *align(1) const fn (c_long, c_long) callconv(.c) c_long;

pub var persistent = false;
pub var trial = false;

const stock = @import("stock.zig");
const Stock = stock.Mode;
var handoff: ?Stock = null;

pub fn canEnable() bool {
    return !persistent and !trial and stock.canEnable();
}

pub fn enable() bool {
    return !persistent and !trial and ink.usbConnected() == 0 and stock.enable();
}

pub fn selectStock(mode: Stock) ?@import("state.zig").StockFailure {
    if (!persistent) return .startup;
    const usb = ink.usbConnected();
    if (usb != 0) {
        trace("stock blocked by USB state");
        return if (usb > 0) .usb else .unknown_usb;
    }
    if (checking or handoff != null) {
        log(if (checking) "stock blocked during startup" else "stock already requested");
        return if (checking) .startup else .pending;
    }
    mode.prepare() catch |err| {
        log(switch (err) {
            error.MissingDesktop => "stock executable unavailable",
            error.CreateMarker => "stock marker creation failed",
            error.CloseMarker => "stock marker close failed",
        });
        return if (err == error.MissingDesktop) .missing else .save;
    };
    handoff = mode;
    trace(if (mode == .temporary) "stock until reboot" else "stock selected");
    saveTrace();
    return null;
}

pub fn finishHandoff() void {
    const mode = handoff orelse return;
    handoff = null;
    trace("stock exec");
    mode.replace();
}

pub const probe = @hasDecl(iv, "INKPAD_HOME_PROBE");
const ticket = dir ++ "probe.once";
const extra_ticket = dir ++ "probe.extra";
var accepted = false;

pub fn armed() bool {
    return probe and persistent and accepted and iv.access(ticket, iv.F_OK) == 0;
}

fn sample(label: [*:0]const u8) bool {
    var now: iv.timespec = undefined;
    if (iv.clock_gettime(iv.CLOCK_MONOTONIC, &now) != 0) return false;
    const file = iv.fopen(dir ++ "home.log", "a") orelse return false;
    const seen: c_int = @intFromBool(iv.access("/tmp/inkpad-home/boot-seen", iv.F_OK) == 0);
    const count = iv.fprintf(
        file,
        "probe %s pid=%d mono=%ld.%03ld boot_seen=%d usb=%d\n",
        label,
        iv.getpid(),
        now.tv_sec,
        @divTrunc(now.tv_nsec, 1000000),
        seen,
        ink.usbConnected(),
    );
    return iv.fclose(file) == 0 and count > 0;
}

pub fn simulateFailure() void {
    if (!probe) return;
    const next = if (iv.access(extra_ticket, iv.F_OK) == 0) extra_ticket else ticket;
    if (armed() and safeToProbe() and iv.unlink(next) == 0) {
        std.os.linux.sync();
        if (safeToProbe() and sample("kill") and iv.kill(iv.getpid(), iv.SIGKILL) == 0) return;
    }
    iv.Message(iv.ICON_WARNING, "Launcher", "Не удалось запустить проверку", 3000);
}

const stall_ticket = dir ++ "probe.stall";

pub fn stallArmed() bool {
    return probe and persistent and accepted and !armed() and iv.access(stall_ticket, iv.F_OK) == 0;
}

fn stallTimer(_: ?*anyopaque) callconv(.c) void {
    if (ink.usbConnected() == 0) _ = sample("stall-timer");
}

pub fn simulateStall() void {
    if (!probe) return;
    if (stallArmed() and safeToProbe() and iv.unlink(stall_ticket) == 0) {
        std.os.linux.sync();
        if (safeToProbe() and sample("stall-start")) {
            iv.SetHardTimerEx("probe-stall", stallTimer, null, 2000);
            std.Thread.sleep(15 * std.time.ns_per_s);
            if (ink.usbConnected() == 0) {
                _ = sample("stall-end");
                iv.Message(iv.ICON_INFORMATION, "Launcher", "Пауза завершена", 1500);
            }
            return;
        }
    }
    iv.Message(iv.ICON_WARNING, "Launcher", "Не удалось запустить проверку", 3000);
}

fn safeToProbe() bool {
    return iv.access("/tmp/inkpad-sync.lock", iv.F_OK) != 0 and
        managerReady() and iv.system("! pidof syncthing >/dev/null 2>&1") == 0 and ink.usbConnected() == 0;
}

var requested = false;
var checking = false;
const retry_ms = [_]c_int{ 500, 500, 1000, 1000, 2000, 3000, 3000, 4000 };
var retry: usize = 0;

pub fn available() bool {
    return !persistent and !trial and iv.access(previous, iv.X_OK) == 0 and iv.access(candidate, iv.X_OK) == 0;
}

fn log(message: [*:0]const u8) void {
    const file = iv.fopen(dir ++ "home.log", "a") orelse return;
    defer _ = iv.fclose(file);
    _ = iv.fprintf(file, "%ld %s\n", iv.time(null), message);
}

// USB handoff can unmount ext1 before the exit event. Keep diagnostics in RAM.
const trace_path = "/tmp/inkpad-home/events";

pub fn trace(event: [*:0]const u8) void {
    if (!persistent) return;
    const file = iv.fopen(trace_path, "a") orelse return;
    defer _ = iv.fclose(file);
    const ReadLink = *align(1) const fn () callconv(.c) c_int;
    const linked: ?ReadLink = @ptrCast(iv.dlsym(null, "hw_isusblinked"));
    const link: c_int = if (linked) |get| get() else -1;
    _ = iv.fprintf(file, "%ld %s usb=%d charging=%d link=%d\n", iv.time(null), event, ink.usbConnected(), iv.IsCharging(), link);
}

fn saveTrace() void {
    if (!persistent) return;
    var buf: [4096]u8 = undefined;
    const src = iv.fopen(trace_path, "rb") orelse return;
    defer _ = iv.fclose(src);
    const dst = iv.fopen(dir ++ "home.log", "a") orelse return;
    defer _ = iv.fclose(dst);
    while (true) {
        const n = iv.fread(&buf, 1, buf.len, src);
        if (n == 0) break;
        if (iv.fwrite(&buf, 1, n, dst) != n) return;
    }
    if (iv.ferror(src) == 0 and iv.fflush(dst) == 0) _ = iv.unlink(trace_path);
}

fn read(path: [*:0]const u8, buf: []u8) ?[]const u8 {
    const file = iv.fopen(path, "rb") orelse return null;
    defer _ = iv.fclose(file);
    const n = iv.fread(buf.ptr, 1, buf.len, file);
    if (n == 0 or n == buf.len or iv.ferror(file) != 0) return null;
    return buf[0..n];
}

fn matchesPrevious() bool {
    var a: [4096]u8 = undefined;
    var b: [4096]u8 = undefined;
    return std.mem.eql(u8, read(previous, &a) orelse return false, read(desktop, &b) orelse return false);
}

fn managerReady() bool {
    return iv.system("pidof taskmgr.app >/dev/null 2>&1") == 0;
}

pub fn arm() bool {
    if (!available() or !matchesPrevious() or
        iv.access("/mnt/ext1/system/kaft-autostart.disabled", iv.F_OK) != 0 or
        iv.access("/ebrmain/bin/bookshelf.app", iv.X_OK) != 0 or
        iv.access("/mnt/ext1/applications/Launcher.app", iv.X_OK) != 0 or
        iv.dlsym(null, "iv_ipc_cmd") == null or !managerReady() or
        iv.system("command -v mv >/dev/null && command -v sync >/dev/null && ! pidof syncthing >/dev/null") != 0) return false;

    // A desktop restart after USB within this boot must not start a trial.
    const marker = iv.fopen(guard, "w") orelse return false;
    if (iv.fclose(marker) != 0) return false;
    var check: [script.len + 1]u8 = undefined;
    if (!std.mem.eql(u8, read(candidate, &check) orelse return false, script)) return false;
    if (iv.rename(candidate, desktop) != 0) return false;
    log("trial armed");
    std.os.linux.sync();
    return true;
}

var on_ready: *const fn () void = undefined;

pub fn init(callback: *const fn () void) bool {
    on_ready = callback;
    if (probe and persistent) _ = sample("init");
    saveTrace();
    checking = persistent or trial;
    if (checking) iv.SetHardTimerEx("home-frame", checkServices, null, 15000);
    if (!persistent or std.os.linux.mkdir("/tmp/inkpad-home/boot-seen", 0o700) != 0) return false;
    const cfg = iv.GetGlobalConfig() orelse return false;
    return iv.ReadInt(cfg, "openlastbook", 0) == 1;
}

pub fn firstFrame() void {
    if (!checking or requested) return;
    requested = true;
    iv.ClearTimerEx(checkServices, null);
    const command: ?Command = @ptrCast(iv.dlsym(null, "iv_ipc_cmd"));
    if (command) |send| {
        const rc = send(iv.MSG_START_SERVICES, 0);
        var message: [64]u8 = undefined;
        log(std.fmt.bufPrintZ(&message, "services requested rc={d}", .{rc}) catch "services requested");
        if (persistent) {
            retry = 0;
            checkServices(null);
        } else {
            iv.SetHardTimerEx("home-services", checkServices, null, 15000);
        }
    } else {
        checking = false;
        log("missing service API");
        iv.CloseApp();
    }
}

fn acceptHome(reason: [*:0]const u8) bool {
    log(reason);
    if (!persistent) return true;
    if (iv.rmdir(dir ++ "home.pending") != 0) {
        log("cannot clear boot guard");
        return false;
    }
    std.os.linux.sync();
    return true;
}

const running = "/tmp/inkpad-home/running";

pub fn cleanExit() void {
    if (persistent) _ = iv.unlink(running);
}

fn acceptRunning(reason: [*:0]const u8) bool {
    // Arm before clearing home.pending so a crash always leaves a guard.
    if (persistent) {
        const marker = iv.fopen(running, "w") orelse {
            log("cannot arm runtime guard");
            return false;
        };
        if (iv.fclose(marker) != 0) {
            return false;
        }
    }
    return acceptHome(reason);
}

fn checkServices(_: ?*anyopaque) callconv(.c) void {
    if (!checking) return;
    const ready = requested and managerReady();
    if (persistent and requested and !ready and retry < retry_ms.len) {
        iv.SetHardTimerEx("home-services", checkServices, null, retry_ms[retry]);
        retry += 1;
        return;
    }
    stop();
    if (!requested) {
        log("no portrait frame, leaving Home");
        iv.CloseApp();
    } else if (ready) {
        if (!acceptRunning("task manager present")) iv.CloseApp() else if (persistent) {
            if (probe) {
                accepted = true;
                _ = sample("ready");
            }
            on_ready();
        }
    } else {
        log("task manager missing, leaving Home");
        iv.CloseApp();
    }
}

pub fn beforePowerChange() void {
    if (!persistent or !checking or !requested) return;
    if (!managerReady()) {
        log("power requested before task manager ready");
        return;
    }
    stop();
    if (!acceptRunning("task manager present at power request")) iv.CloseApp();
}

pub fn usbStoreIn() void {
    handoff = null;
    cleanExit();
    if (!checking) return;
    stop();
    if (persistent) _ = acceptHome("USB storage requested during startup");
}

pub fn stop() void {
    if (checking) iv.ClearTimerEx(checkServices, null);
    checking = false;
}
