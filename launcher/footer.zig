const iv = @import("ink.zig").iv;
const sync = @import("sync.zig");
const kaft = "/mnt/ext1/applications/kaft.app";
const koreader = "/mnt/ext1/applications/koreader.app";
const marker = "/mnt/ext1/applications/launcher-poc/koreader";

fn item(index: c_short, title: [*:0]const u8) iv.imenu {
    return .{ .type = if (index == 0) iv.ITEM_HEADER else iv.ITEM_ACTIVE, .index = index, .text = @constCast(title), .submenu = null };
}

fn show(menu: [*]iv.imenu, handler: iv.iv_menuhandler) void {
    iv.OpenMenu(menu, 0, 702, 1400, handler);
}

fn open(path: [*:0]const u8) bool {
    return iv.access(path, iv.X_OK) == 0 and
        iv.OpenTask(path, 0, null, iv.TASK_MAKEACTIVE | iv.TASK_SINGLEINSTANCE) >= 0;
}

fn preferKO() bool {
    return iv.access(marker, iv.F_OK) == 0;
}

pub fn openReader() bool {
    return open(if (preferKO()) koreader else kaft);
}

var readers = [_]iv.imenu{ item(0, "Читалка"), item(1, "Kaft"), item(2, "KOReader"), .{} };

pub fn chooseReader() void {
    readers[1].type = if (iv.access(kaft, iv.X_OK) == 0) iv.ITEM_ACTIVE else iv.ITEM_INACTIVE;
    readers[2].type = if (iv.access(koreader, iv.X_OK) == 0) iv.ITEM_ACTIVE else iv.ITEM_INACTIVE;
    show(&readers, selectReader);
}

fn selectReader(id: c_int) callconv(.c) void {
    if (id != 1 and id != 2) return;
    if (id == 2 and !preferKO()) {
        if (iv.fopen(marker, "w")) |file| _ = iv.fclose(file);
    } else if (id == 1 and preferKO()) {
        _ = iv.unlink(marker);
    }
    if (preferKO() != (id == 2)) iv.Message(iv.ICON_ERROR, "Читалка", "Не удалось сохранить выбор", 2500);
}

var options = [_]iv.imenu{ item(0, "Настройки"), item(1, "Читалка · Kaft"), item(2, "Настройки PocketBook"), item(3, "Выйти из Launcher"), .{} };

pub fn settings() void {
    options[1] = item(1, if (preferKO()) "Читалка · KOReader" else "Читалка · Kaft");
    show(&options, setting);
}

fn setting(id: c_int) callconv(.c) void {
    switch (id) {
        1 => chooseReader(),
        2 => launchApp("/ebrmain/bin/settings.app"),
        3 => iv.CloseApp(),
        else => {},
    }
}

fn launchApp(path: [*:0]const u8) void {
    if (!open(path)) iv.Message(iv.ICON_ERROR, "PocketBook", "Не удалось открыть приложение", 2500);
}

const App = struct { name: [*:0]const u8, path: [*:0]const u8 };
const builtins = [_]App{
    .{ .name = "Заметки", .path = "/ebrmain/bin/notes.app" },
    .{ .name = "Словарь", .path = "/ebrmain/bin/Dictionary.app" },
    .{ .name = "Галерея", .path = "/ebrmain/bin/picviewer.app" },
    .{ .name = "Калькулятор", .path = "/ebrmain/bin/calc.app" },
    .{ .name = "Календарь", .path = "/ebrmain/bin/calendar.app" },
    .{ .name = "Браузер", .path = "/ebrmain/bin/browser.app" },
};
var apps: [builtins.len + 3]iv.imenu = undefined;

pub fn applications() void {
    apps[0] = item(0, "Приложения");
    apps[1] = item(1, "Библиотека PocketBook");
    var count: usize = 2;
    for (builtins, 0..) |app, i| {
        if (iv.access(app.path, iv.X_OK) != 0) continue;
        apps[count] = item(@intCast(i + 2), app.name);
        count += 1;
    }
    apps[count] = .{};
    show(&apps, launch);
}

fn launch(id: c_int) callconv(.c) void {
    if (id == 1) {
        _ = iv.SendGlobalRequest(iv.REQ_EXPLORER);
    } else if (id >= 2 and id < builtins.len + 2) {
        launchApp(builtins[@intCast(id - 2)].path);
    }
}

var actions = [_]iv.imenu{ item(0, "Питание"), item(1, "Выключить"), item(2, "Перезагрузить"), .{} };
var confirmation = [_]iv.imenu{ item(0, ""), item(1, "Отмена"), item(2, ""), .{} };

pub fn power() void {
    show(&actions, confirm);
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
    if (id == 2) iv.PowerOff() else _ = iv.iv_ipc_request(iv.MSG_REBOOT, 1, null, 0, 0);
}
