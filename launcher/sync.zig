const std = @import("std");
const ink = @import("ink.zig");
const iv = ink.iv;
const wifi = @import("wifi.zig");

const base = "/tmp/inkpad-sync";
pub const worker = "/mnt/ext1/applications/sync.app";
const home = "/mnt/ext1/applications/syncthing/";
const Phase = enum { idle, starting, wifi, peer, transfer, quiet, stopping, done, cancelled, busy, offline, @"unreachable", cleanup, errors, failed, missing, timeout, switching };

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
            .timeout => "Время ожидания истекло",
            .switching => "Проверьте Wi-Fi",
        };
    }
};

pub var status: Status = .{};
pub var available = false;
var child: c_int = 0;
var cancelling: c_int = 0;
var override: ?Phase = null;

pub fn resumeStorage() void {
    if (ink.usbConnected() == 0) _ = iv.unlink(base ++ ".export");
}

pub fn init() void {
    resumeStorage();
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
    if (result.running() and (result.pid <= 1 or liveOwner() != result.pid)) result.phase = .failed;
    return result;
}

fn liveOwner() c_int {
    const file = iv.fopen(base ++ ".lock", "r") orelse return 0;
    defer _ = iv.fclose(file);
    var pid: c_int = 0;
    var stamp: c_ulonglong = 0;
    const count = iv.fscanf(file, "%d %llu", &pid, &stamp);
    if (count < 1 or pid <= 1 or iv.kill(pid, 0) != 0) return 0;
    if (count == 1) return pid;
    var buf: [512]u8 = undefined;
    const path = std.fmt.bufPrintZ(&buf, "/proc/{d}/stat", .{pid}) catch return pid;
    const stat = iv.fopen(path, "r") orelse return pid;
    defer _ = iv.fclose(stat);
    if (iv.fgets(&buf, buf.len, stat) == null) return pid;
    const line = std.mem.sliceTo(&buf, 0);
    const end = std.mem.lastIndexOfScalar(u8, line, ')') orelse return pid;
    var fields = std.mem.tokenizeScalar(u8, line[end + 1 ..], ' ');
    for (0..19) |_| _ = fields.next() orelse return pid;
    const birth = std.fmt.parseInt(u64, fields.next() orelse return pid, 10) catch return pid;
    return if (stamp == birth) pid else 0;
}

pub fn observeNetwork(network: wifi.Display) void {
    if (override == .switching and !wifi.active() and network.state != .unknown) override = null;
    poll();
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
    const owner = liveOwner();
    if (owner > 1 and !next.running()) next = .{ .phase = .starting, .pid = owner, .last = next.last };
    if (child > 0 and next.pid != child and !next.running()) next = .{ .phase = .starting, .pid = child, .last = next.last };
    if (next.running()) {
        override = null;
        if (cancelling == next.pid) next.phase = .stopping else cancelling = 0;
    } else {
        cancelling = 0;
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
    if (status.running() and status.pid > 1 and cancelling != status.pid and signal(status.pid, "stop")) cancelling = status.pid;
}

pub fn requestHandoff() void {
    if (iv.fopen(base ++ ".export", "w")) |file| _ = iv.fclose(file);
    poll();
    // The shortcut can own the lock before it publishes its first status.
    const owner = liveOwner();
    if (owner > 1) _ = signal(owner, "usb");
    if (child > 1 and child != owner) _ = signal(child, "usb");
    if (child <= 1 and owner <= 1) return;
    cancelling = if (owner > 1) owner else child;
}

// Only the final USB event or exit may wait. Background and hide can both precede it.
pub fn finishHandoff() void {
    if (cancelling == 0 and child == 0 and liveOwner() == 0) return;
    for (0..60) |_| {
        poll();
        if (child == 0 and liveOwner() == 0) {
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
    start();
}

pub fn start() void {
    poll();
    if (!available) {
        iv.Message(iv.ICON_WARNING, "Syncthing", "Syncthing не настроен", 2500);
        return;
    }
    if (status.running() or child > 0) return;
    if (ink.usbConnected() > 0) {
        iv.Message(iv.ICON_WARNING, "Syncthing", "Отключите USB-кабель", 2500);
        return;
    }
    resumeStorage();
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
}
