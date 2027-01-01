const model = @import("state.zig");
const home = @import("home.zig");
const iv = @import("ink.zig").iv;
const sync = @import("sync.zig");
const std = @import("std");
const catalog = @import("catalog.zig");

fn item(index: c_short, title: [*:0]const u8) iv.imenu {
    return .{ .type = if (index == 0) iv.ITEM_HEADER else iv.ITEM_ACTIVE, .index = index, .text = @constCast(title), .submenu = null };
}

fn show(items: [*]iv.imenu, handler: iv.iv_menuhandler) void {
    const bounds = iv.GetMenuRect(items);
    const x = @divTrunc(iv.ScreenWidth() - @max(0, bounds.w), 2);
    const y = @divTrunc(iv.ScreenHeight() - @max(0, bounds.h), 2);
    iv.OpenMenu(items, 0, @max(0, x), @max(0, y), handler);
}

fn open(path: [*:0]const u8) bool {
    return iv.access(path, iv.X_OK) == 0 and
        iv.OpenTask(path, 0, null, iv.TASK_MAKEACTIVE | iv.TASK_SINGLEINSTANCE) >= 0;
}

const kaft = "/mnt/ext1/applications/kaft.app";
pub fn openReader(target: model.Target, selected: *const ?catalog.App) enum { opened, missing, reboot, failed } {
    if (target == .kaft) return if (open(kaft)) .opened else .failed;
    const app = if (selected.*) |*app| app else return .missing;
    if (isReboot(app)) return .reboot;
    return if (open(app.file())) .opened else .failed;
}

fn isReboot(app: *const catalog.App) bool {
    return std.ascii.eqlIgnoreCase(app.file(), "/mnt/ext1/applications/reboot.app");
}

pub fn confirmReboot() void {
    confirm(2);
}

pub fn chooseReader() void {
    browse(true);
}

var reader_label: [320]u8 = undefined;
var options = [_]iv.imenu{ item(0, "Настройки"), item(1, "Читалка · Kaft"), item(2, "Настройки PocketBook"), item(3, "Выйти из Launcher"), iv.imenu{}, .{} };

pub fn settings(selected: *const ?catalog.App) void {
    home.trace("settings");
    const name = if (selected.*) |*app| app.name() else "Выбрать";
    options[1] = item(1, std.fmt.bufPrintZ(&reader_label, "Читалка · {s}", .{name}) catch "Читалка");
    options[3] = item(3, if (home.persistent or home.trial) "Вернуться в PocketBook" else "Выйти из Launcher");
    options[4] = if (home.available()) item(4, "Пробный запуск Launcher") else .{};
    show(&options, setting);
}

fn setting(id: c_int) callconv(.c) void {
    switch (id) {
        1 => chooseReader(),
        2 => launchApp("/ebrmain/bin/settings.app"),
        3 => if (home.persistent) {
            if (!blocked()) show(&restore_menu, restoreDesktop);
        } else iv.CloseApp(),
        4 => if (home.available() and !blocked()) show(&trial_menu, startTrial),
        else => {},
    }
}

var restore_menu = [_]iv.imenu{ item(0, "Вернуть рабочий стол PocketBook?"), item(1, "Отмена"), item(2, "Вернуть и перезагрузить"), .{} };

fn restoreDesktop(id: c_int) callconv(.c) void {
    if (id != 2 or blocked()) return;
    if (home.disable()) {
        _ = iv.iv_ipc_request(iv.MSG_REBOOT, 1, null, 0, 0);
    } else {
        iv.Message(iv.ICON_WARNING, "PocketBook", "Не удалось отключить Launcher.", 3500);
    }
}

var trial_menu = [_]iv.imenu{ item(0, "Launcher на одну загрузку?"), item(1, "Отмена"), item(2, "Перезагрузить и попробовать"), .{} };

fn startTrial(id: c_int) callconv(.c) void {
    if (id != 2 or blocked()) return;
    if (home.arm()) {
        _ = iv.iv_ipc_request(iv.MSG_REBOOT, 1, null, 0, 0);
    } else {
        iv.Message(iv.ICON_WARNING, "Пробный запуск", "Проверка не пройдена. Запуск отменён.", 3500);
    }
}

fn launchApp(path: [*:0]const u8) void {
    if (!open(path)) iv.Message(iv.ICON_ERROR, "PocketBook", "Не удалось открыть приложение", 2500);
}

const page_size = 8;
var menu: [page_size + 5]iv.imenu = undefined;
var entries: []const catalog.App = &.{};
var choosing = false;
var offset: usize = 0;

var dispatch: *const fn (model.Action) void = undefined;

pub fn init(send: *const fn (model.Action) void) void {
    dispatch = send;
}

pub fn applications() void {
    browse(false);
}

fn browse(select: bool) void {
    choosing = select;
    offset = 0;
    entries = catalog.scan() catch {
        iv.Message(iv.ICON_ERROR, "Приложения", "Не удалось загрузить список", 2500);
        return;
    };
    if (choosing and entries.len == 0) {
        iv.Message(iv.ICON_INFORMATION, "Читалка", "Нет доступных приложений", 2500);
        return;
    }
    page();
}

fn page() void {
    menu[0] = item(0, if (choosing) "Читалка" else "Приложения");
    var count: usize = 1;
    const end = @min(entries.len, offset + page_size);
    for (entries[offset..end], 1..) |*app, i| {
        menu[count] = item(@intCast(i), app.name());
        count += 1;
    }
    if (!choosing and offset == 0) {
        menu[count] = item(101, "Библиотека PocketBook");
        count += 1;
    }
    if (offset > 0) {
        menu[count] = item(102, "Назад");
        count += 1;
    }
    if (end < entries.len) {
        menu[count] = item(103, "Далее");
        count += 1;
    }
    menu[count] = .{};
    show(&menu, pick);
}

fn pick(id: c_int) callconv(.c) void {
    switch (id) {
        101 => if (!choosing) {
            _ = iv.SendGlobalRequest(iv.REQ_EXPLORER);
        },
        102 => if (offset >= page_size) {
            offset -= page_size;
            page();
        },
        103 => if (offset + page_size < entries.len) {
            offset += page_size;
            page();
        },
        1...page_size => {
            const index = offset + @as(usize, @intCast(id - 1));
            if (index >= entries.len) return;
            const app = &entries[index];
            if (choosing) {
                dispatch(.{ .choose = app.* });
            } else if (isReboot(app)) {
                confirmReboot();
            } else if (std.ascii.eqlIgnoreCase(app.file(), kaft)) {
                dispatch(.open_kaft);
            } else launchApp(app.file());
        },
        else => {},
    }
}

var actions = [_]iv.imenu{ item(0, "Питание"), item(3, "Сон"), item(1, "Выключить"), item(2, "Перезагрузить"), .{} };
var confirmation = [_]iv.imenu{ item(0, ""), item(1, "Отмена"), item(2, ""), .{} };

pub fn power() void {
    show(&actions, powerAction);
}

fn powerAction(id: c_int) callconv(.c) void {
    if (id == 3) {
        if (!blocked()) _ = iv.SendGlobalRequest(iv.REQ_KEYLOCK);
    } else {
        confirm(id);
    }
}

fn blocked() bool {
    sync.poll();
    if (!sync.status.running()) return false;
    iv.Message(iv.ICON_WARNING, "Питание", "Сначала остановите синхронизацию", 2500);
    return true;
}

fn confirm(id: c_int) callconv(.c) void {
    if ((id != 1 and id != 2) or blocked()) return;
    confirmation[0] = item(0, if (id == 1) "Выключить устройство?" else "Перезагрузить устройство?");
    confirmation[2] = if (id == 1) item(2, "Выключить") else item(3, "Перезагрузить");
    show(&confirmation, execute);
}

fn execute(id: c_int) callconv(.c) void {
    if ((id != 2 and id != 3) or blocked()) return;
    home.beforePowerChange();
    if (id == 2) iv.PowerOff() else _ = iv.iv_ipc_request(iv.MSG_REBOOT, 1, null, 0, 0);
}
