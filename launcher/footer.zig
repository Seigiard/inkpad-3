const model = @import("state.zig");
const home = @import("home.zig");
const iv = @import("ink.zig").iv;
const sync = @import("sync.zig");
const std = @import("std");
const catalog = @import("catalog.zig");

const view = @import("view.zig");

fn item(index: c_short, title: [*:0]const u8) iv.imenuex {
    return .{ .type = if (index == 0) iv.ITEM_HEADER else iv.ITEM_ACTIVE, .index = index, .text = @constCast(title) };
}
const separator = iv.imenuex{ .type = iv.ITEM_SEPARATOR, .text = @constCast("") };

fn show(items: [*]iv.imenuex, handler: iv.iv_menuhandler) void {
    const bounds = iv.GetMenuRectEx(items);
    const x = @divTrunc(iv.ScreenWidth() - @max(0, bounds.w), 2);
    const y = @divTrunc(iv.ScreenHeight() - @max(0, bounds.h), 2);
    iv.OpenMenuEx(items, 0, @max(0, x), @max(0, y), handler);
}

fn open(path: [*:0]const u8) bool {
    return iv.access(path, iv.X_OK) == 0 and
        iv.OpenTask(path, 0, null, iv.TASK_MAKEACTIVE | iv.TASK_SINGLEINSTANCE) >= 0;
}

const kaft = "/mnt/ext1/applications/kaft.app";
pub fn openReader(target: model.Target, selected: *const ?catalog.App) enum { opened, missing, reboot, sync, failed } {
    if (target == .kaft) return if (open(kaft)) .opened else .failed;
    const app = if (selected.*) |*app| app else return .missing;
    if (iv.access(app.file(), iv.X_OK) != 0) return .missing;
    if (std.ascii.eqlIgnoreCase(app.file(), sync.worker)) return .sync;
    if (isReboot(app)) return .reboot;
    return if (open(app.file())) .opened else .failed;
}

fn isReboot(app: *const catalog.App) bool {
    return std.ascii.eqlIgnoreCase(app.file(), "/mnt/ext1/applications/reboot.app");
}

pub fn confirmReboot() void {
    confirm(.reboot);
}

pub fn chooseReader() void {
    browse(true);
}

var reader_label: [320]u8 = undefined;
var options = [_]iv.imenuex{ item(0, "Настройки"), item(1, "Читалка"), item(5, "Системная шторка"), item(2, "Настройки PocketBook"), separator, item(3, "Выйти из Launcher"), .{}, .{} };

pub fn settings() void {
    home.trace("settings");
    const name = if (selected_reader.*) |*app| app.name() else "Выбрать";
    options[1].text = @constCast(std.fmt.bufPrintZ(&reader_label, "Читалка · {s}", .{name}) catch "Читалка");
    options[5].text = @constCast(if (home.persistent) "Рабочий стол PocketBook" else if (home.trial) "Вернуться в PocketBook" else "Выйти из Launcher");
    options[6] = if (home.available()) item(4, "Пробный запуск Launcher") else .{};
    if (home.canEnable()) options[6] = item(8, "Сделать Launcher основным");
    if (home.armed()) options[6] = item(6, "Имитировать сбой Launcher");
    if (home.stallArmed()) options[6] = item(7, "Приостановить Launcher на 15 с");
    show(&options, setting);
}

fn chooseDesktop() void {
    if (blocked()) return;
    iv.Dialog3(iv.ICON_QUESTION, "Рабочий стол PocketBook", "Открыть до перезагрузки или сделать основным?", "Отмена", "До перезагрузки", "Сделать основным", struct {
        fn answer(id: c_int) callconv(.c) void {
            const op: model.Power = switch (id) {
                2 => .temporary,
                3 => .restore,
                else => return,
            };
            if (!blocked()) dispatch(.{ .confirmed = op });
        }
    }.answer);
}

fn setting(id: c_int) callconv(.c) void {
    switch (id) {
        1 => chooseReader(),
        2 => launchApp("/ebrmain/bin/settings.app"),
        3 => if (home.persistent) chooseDesktop() else iv.CloseApp(),
        4 => if (home.available()) confirm(.trial),
        5 => dispatch(.open_panel),
        8 => if (home.canEnable()) confirm(.enable),
        6 => if (home.armed() and !blocked()) {
            iv.Dialog(iv.ICON_QUESTION, "Проверка восстановления", "Завершить Launcher? Если рабочий стол не вернётся, удерживайте кнопку питания 10–12 секунд.", "Отмена", "Завершить", struct {
                fn answer(button: c_int) callconv(.c) void {
                    if (button == 2 and !blocked()) home.simulateFailure();
                }
            }.answer);
        },
        7 => if (home.stallArmed() and !blocked()) {
            iv.Dialog(iv.ICON_QUESTION, "Проверка отклика", "Приостановить Launcher на 15 секунд? Дождитесь окончания паузы. Не подключайте USB.", "Отмена", "Приостановить", struct {
                fn answer(button: c_int) callconv(.c) void {
                    if (button == 2 and !blocked()) home.simulateStall();
                }
            }.answer);
        },
        else => {},
    }
}

fn launchApp(path: [*:0]const u8) void {
    if (!open(path)) iv.Message(iv.ICON_ERROR, "PocketBook", "Не удалось открыть приложение", 2500);
}

var dispatch: *const fn (model.Action) void = undefined;
var entries: []const catalog.App = &.{};
var choosing = false;
var selected_reader: *const ?catalog.App = undefined;
var previous: iv.iv_handler = null;
var panel_separator: c_int = 0;
var pending: ?usize = null;
const row_height = 132;

pub fn init(send: *const fn (model.Action) void, selected: *const ?catalog.App) void {
    selected_reader = selected;
    dispatch = send;
    for ([_]usize{ 1, 2, 3, 5 }, [_]c_int{ iv.SYMBOL_MENU, iv.ARROW_DOWN, iv.ARROW_RIGHT, iv.ARROW_LEFT }) |index, symbol| {
        options[index].icon = view.menuIcon(symbol);
    }
}

pub fn close() void {
    for (&options) |*entry| {
        if (entry.icon != null) iv.free(entry.icon);
        entry.icon = null;
    }
}

pub fn applications() void {
    browse(false);
}

fn browse(select: bool) void {
    choosing = select;
    entries = catalog.scan() catch {
        iv.Message(iv.ICON_ERROR, "Приложения", "Не удалось загрузить список", 2500);
        return;
    };
    if (choosing and entries.len == 0) {
        iv.Message(iv.ICON_INFORMATION, "Читалка", "Нет доступных приложений", 2500);
        return;
    }
    previous = iv.GetEventHandler();
    panel_separator = iv.IsPanelSeparatorEnabled();
    pending = null;
    iv.OpenList(if (choosing) "Читалка" else "Приложения", null, iv.ScreenWidth(), row_height, @intCast(lastRow() + 1), 0, listEvent);
}

fn lastRow() usize {
    return entries.len + 1 + @as(usize, @intFromBool(!choosing));
}

fn leaveList(row: ?usize) void {
    const handler = previous orelse return;
    previous = null;
    pending = row;
    _ = iv.SetPanelSeparatorEnabled(panel_separator);
    _ = iv.SetEventHandler(handler);
}

fn listEvent(action: c_int, x: c_int, y: c_int, idx: c_int, _: c_int) callconv(.c) c_int {
    if (action == iv.LIST_EXIT) {
        leaveList(null);
        return 0;
    }
    if (previous == null or idx < 0) return 0;
    const row: usize = @intCast(idx);
    if (row > lastRow()) return 0;
    const back = row == 0 or row == lastRow();
    if (action == iv.LIST_OPEN) {
        leaveList(if (back) null else row);
    } else if (action == iv.LIST_PAINT) {
        const app = if (!back and row <= entries.len) &entries[row - 1] else null;
        const name = if (back) "Назад" else if (app) |a| a.name().ptr else "Библиотека PocketBook";
        const selected = choosing and if (selected_reader.*) |*r| app != null and std.mem.eql(u8, r.file(), app.?.file()) else false;
        view.listRow(x, y, row_height, name, selected);
    }
    return 0;
}

// OpenList hides the desktop. Dispatch only after InkView restores the visible handler.
pub fn shown() void {
    const row = pending orelse return;
    pending = null;
    if (row > entries.len) {
        _ = iv.SendGlobalRequest(iv.REQ_EXPLORER);
        return;
    }
    const app = &entries[row - 1];
    if (choosing) {
        dispatch(.{ .choose = app.* });
    } else if (std.ascii.eqlIgnoreCase(app.file(), sync.worker)) {
        dispatch(.start_sync);
    } else if (isReboot(app)) {
        confirmReboot();
    } else if (std.ascii.eqlIgnoreCase(app.file(), kaft)) {
        dispatch(.open_kaft);
    } else launchApp(app.file());
}

var actions = [_]iv.imenuex{ item(0, "Питание"), item(3, "Сон"), separator, item(1, "Выключить"), item(2, "Перезагрузить"), .{} };

pub fn power() void {
    show(&actions, powerAction);
}

fn powerAction(id: c_int) callconv(.c) void {
    switch (id) {
        1 => confirm(.shutdown),
        2 => confirm(.reboot),
        3 => if (!blocked()) {
            _ = iv.SendGlobalRequest(iv.REQ_KEYLOCK);
        },
        else => {},
    }
}

fn blocked() bool {
    sync.poll();
    if (!sync.status.running()) return false;
    iv.Message(iv.ICON_WARNING, "Питание", "Сначала остановите синхронизацию", 2500);
    return true;
}

fn confirm(comptime op: model.Power) void {
    if (blocked()) return;
    const prompt, const button = switch (op) {
        .shutdown => .{ "Выключить устройство?", "Выключить" },
        .reboot => .{ "Перезагрузить устройство?", "Перезагрузить" },
        .temporary, .restore => unreachable,
        .enable => .{ "Сделать Launcher основным и перезагрузить устройство?", "Перезагрузить" },
        .trial => .{ "Перезагрузить устройство для пробного запуска Launcher?", "Попробовать" },
    };
    iv.Dialog(iv.ICON_QUESTION, "PocketBook", prompt, "Отмена", button, struct {
        fn answer(id: c_int) callconv(.c) void {
            if (id == 2 and !blocked()) dispatch(.{ .confirmed = op });
        }
    }.answer);
}
