const std = @import("std");
const ink = @import("ink.zig");
const iv = ink.iv;
const wifi = @import("wifi.zig");

const base = "/tmp/inkpad-sync";
const worker = "/mnt/ext1/applications/sync.app";
const home = "/mnt/ext1/applications/syncthing/";
const Phase = enum { idle, starting, wifi, peer, transfer, quiet, stopping, done, cancelled, busy, offline, @"unreachable", cleanup, errors, failed, missing, timeout, switching, usb };

pub const Status = struct {
    phase: Phase = .idle,
    pid: c_int = 0,
    count: c_uint = 0,
    last: c_long = 0,

    pub fn running(self: Status) bool {
        return switch (self.phase) {
            .starting, .wifi, .peer, .transfer, .quiet, .stopping => true,
            else => false,
        };
    }

    pub fn message(self: Status) [*:0]const u8 {
        return switch (self.phase) {
            .idle => "Готов к запуску",
            .starting => "Запуск…",
            .wifi => "Подключение к Wi-Fi…",
            .peer => "Ожидание устройства…",
            .transfer => "Получение книг…",
            .quiet => "Проверка изменений…",
            .stopping => "Остановка…",
            .done => "Сеанс завершён",
            .cancelled => "Остановлено",
            .busy => "Syncthing уже работает",
            .offline => "Нет подключения",
            .@"unreachable" => "Устройство недоступно",
            .cleanup => "Проверьте Wi-Fi и Sync",
            .errors => "Есть ошибки передачи",
            .failed => "Ошибка запуска или связи",
            .missing => "Syncthing не настроен",
            .timeout => "Истекло 30 минут",
            .usb => "Отключите USB-кабель",
            .switching => "Проверьте Wi-Fi",
        };
    }
};

pub var status: Status = .{};
pub var available = false;
var child: c_int = 0;
var cancelling = false;
var override: ?Phase = null;

pub fn init() void {
    available = iv.access(worker, iv.R_OK) == 0 and iv.access(home ++ "syncthing", iv.X_OK) == 0 and iv.access(home ++ "config.xml", iv.R_OK) == 0;
    if (available) poll();
}

fn number(path: [*:0]const u8) c_long {
    const file = iv.fopen(path, "r");
    if (file == null) return 0;
    defer _ = iv.fclose(file);
    var n: c_long = 0;
    return if (iv.fscanf(file, "%ld", &n) == 1) n else 0;
}

fn read() Status {
    var result: Status = .{ .last = number(base ++ ".last") };
    const file = iv.fopen(base ++ ".state", "r");
    if (file == null) return result;
    defer _ = iv.fclose(file);
    var phase: [24]u8 = undefined;
    if (iv.fscanf(file, "%d %23s %u", &result.pid, &phase, &result.count) != 3) return result;
    result.phase = std.meta.stringToEnum(Phase, std.mem.sliceTo(&phase, 0)) orelse .failed;
    if (result.running() and (result.pid <= 1 or number(base ++ ".lock") != result.pid or iv.kill(result.pid, 0) != 0)) result.phase = .failed;
    return result;
}

pub fn poll() void {
    if (!available) return;
    if (child > 0) {
        const rc = iv.waitpid(child, null, iv.WNOHANG);
        if (rc > 0 or (rc < 0 and iv.__errno_location().* == iv.ECHILD)) {
            const previous = child;
            child = 0;
            const state = read();
            if (state.pid != previous and !state.running()) override = .failed;
        }
    }
    var next = read();
    if (child > 0 and next.pid != child and !next.running()) next = .{ .phase = .starting, .pid = child, .last = next.last };
    if (next.running()) {
        override = null;
        if (cancelling) next.phase = .stopping;
    } else {
        cancelling = false;
        if (override == .usb and ink.usbConnected() <= 0) override = null;
        if (override) |phase| next.phase = phase;
    }
    status = next;
}

fn signal(pid: c_int, suffix: [*:0]const u8) bool {
    var path: [80]u8 = undefined;
    _ = iv.snprintf(&path, path.len, base ++ ".%d.%s", pid, suffix);
    const f = iv.fopen(&path, "w");
    if (f == null) return false;
    return iv.fclose(f) == 0;
}

pub fn stop() void {
    if (status.running() and status.pid > 1 and !cancelling) cancelling = signal(status.pid, "stop");
}

fn checkCable(_: ?*anyopaque) callconv(.c) void {
    iv.ClearTimerEx(checkCable, null);
    poll();
    if (!status.running()) return;
    if (ink.usbConnected() > 0) {
        handoff();
    } else {
        iv.SetWeakTimerEx("sync-usb", checkCable, null, 250);
    }
}

pub fn watchCable() void {
    iv.ClearTimerEx(checkCable, null);
    if (child > 0 or status.running()) iv.SetWeakTimerEx("sync-usb", checkCable, null, 250);
}

pub fn handoff() void {
    iv.ClearTimerEx(checkCable, null);
    poll();
    // The shortcut can own the lock before it publishes its first status.
    const owner = number(base ++ ".lock");
    if (owner > 1) _ = signal(owner, "usb");
    if (child > 1 and child != owner) _ = signal(child, "usb");
    if (child <= 1 and owner <= 1) return;
    cancelling = true;
    for (0..60) |_| {
        poll();
        if (child == 0 and number(base ++ ".lock") <= 1) {
            @import("home.zig").trace(if (status.phase == .cancelled) "sync cancelled for USB" else "sync worker released lock");
            return;
        }
        _ = iv.usleep(50000);
    }
    @import("home.zig").trace("sync stop timed out");
}

pub fn manualWifi() void {
    if (status.running()) {
        _ = signal(status.pid, "keep");
        stop();
    }
}

pub fn tap() void {
    const was_running = status.running();
    poll();
    if (was_running) {
        stop();
        return;
    }
    if (!available or status.running() or child > 0) return;
    if (ink.usbConnected() > 0) {
        override = .usb;
        return;
    }
    const radio = wifi.observe();
    if (wifi.active() or radio.state == .unknown) {
        override = .switching;
        return;
    }
    const initial: [*:0]const u8 = if (radio.powered()) "on" else "off";
    override = null;
    const pid = iv.fork();
    if (pid == 0) {
        _ = iv.execl("/bin/sh", "sh", @as([*:0]const u8, worker), @as([*:0]const u8, "--launcher"), initial, @as(?[*:0]const u8, null));
        iv._exit(127);
    }
    if (pid < 0) {
        override = .failed;
        return;
    }
    child = pid;
    watchCable();
}
