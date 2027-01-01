const std = @import("std");
const iv = @import("ink.zig").iv;
const linux = std.os.linux;
const root = "/mnt/ext1/applications/";
const preference = root ++ "launcher-poc/reader";
const legacy = root ++ "launcher-poc/koreader";
const max_path = root.len + 255;

pub const App = struct {
    path: [max_path + 1]u8 = undefined,
    title: [256]u8 = undefined,

    pub fn file(self: *const App) [:0]const u8 {
        return std.mem.span(@as([*:0]const u8, @ptrCast(&self.path)));
    }

    pub fn name(self: *const App) [:0]const u8 {
        return std.mem.span(@as([*:0]const u8, @ptrCast(&self.title)));
    }

    fn before(_: void, a: App, b: App) bool {
        return std.ascii.lessThanIgnoreCase(a.name(), b.name());
    }
};

const Shortcut = struct { name: [:0]const u8, path: [:0]const u8 };
const builtins = [_]Shortcut{
    .{ .name = "Заметки", .path = "/ebrmain/bin/notes.app" },
    .{ .name = "Словарь", .path = "/ebrmain/bin/Dictionary.app" },
    .{ .name = "Галерея", .path = "/ebrmain/bin/picviewer.app" },
    .{ .name = "Калькулятор", .path = "/ebrmain/bin/calc.app" },
    .{ .name = "Календарь", .path = "/ebrmain/bin/calendar.app" },
    .{ .name = "Браузер", .path = "/ebrmain/bin/browser.app" },
    .{ .name = "Настройки PocketBook", .path = "/ebrmain/bin/settings.app" },
};

var list: std.ArrayList(App) = .empty;

fn userApp(filename: []const u8) ?App {
    if (filename.len <= 4 or filename.len > 255 or filename[0] == '.' or
        !std.ascii.endsWithIgnoreCase(filename, ".app") or
        std.ascii.eqlIgnoreCase(filename, "Launcher.app") or
        !std.unicode.utf8ValidateSlice(filename)) return null;
    for (filename) |ch| if (ch < 32 or ch == '/') return null;
    var app: App = .{};
    const path = std.fmt.bufPrintZ(&app.path, root ++ "{s}", .{filename}) catch return null;
    var info: linux.Stat = undefined;
    if (linux.lstat(path, &info) != 0 or !linux.S.ISREG(info.mode) or iv.access(path, iv.X_OK) != 0) return null;
    const stem = filename[0 .. filename.len - 4];
    const label = if (std.ascii.eqlIgnoreCase(stem, "kaft")) "Kaft" else if (std.ascii.eqlIgnoreCase(stem, "koreader")) "KOReader" else stem;
    _ = std.fmt.bufPrintZ(&app.title, "{s}", .{label}) catch return null;
    return app;
}

fn systemApp(shortcut: Shortcut) ?App {
    if (iv.access(shortcut.path, iv.X_OK) != 0) return null;
    var app: App = .{};
    @memcpy(app.path[0 .. shortcut.path.len + 1], shortcut.path.ptr[0 .. shortcut.path.len + 1]);
    @memcpy(app.title[0 .. shortcut.name.len + 1], shortcut.name.ptr[0 .. shortcut.name.len + 1]);
    return app;
}

pub fn scan() ![]const App {
    list.clearRetainingCapacity();
    if (iv.opendir(root)) |dir| {
        defer _ = iv.closedir(dir);
        while (iv.readdir64(dir)) |entry| {
            const filename = std.mem.sliceTo(&entry.*.d_name, 0);
            if (userApp(filename)) |app| try list.append(std.heap.c_allocator, app);
        }
    }
    std.mem.sort(App, list.items, {}, App.before);
    for (builtins) |shortcut| {
        if (systemApp(shortcut)) |app| try list.append(std.heap.c_allocator, app);
    }
    return list.items;
}

pub fn selected() ?App {
    const f = iv.fopen(preference, "rb") orelse
        return userApp(if (iv.access(legacy, iv.F_OK) == 0) "koreader.app" else "kaft.app");
    defer _ = iv.fclose(f);
    var buf: [max_path + 1]u8 = undefined;
    const n = iv.fread(&buf, 1, buf.len, f);
    if (n > max_path or iv.ferror(f) != 0) return null;
    const path = buf[0..n];
    if (std.mem.startsWith(u8, path, root)) return userApp(path[root.len..]);
    for (builtins) |shortcut| {
        if (std.mem.eql(u8, shortcut.path, path)) return systemApp(shortcut);
    }
    return null;
}

pub fn save(app: *const App) bool {
    const tmp = preference ++ ".new";
    const f = iv.fopen(tmp, "wb") orelse return false;
    const path = app.file();
    const written = iv.fwrite(path.ptr, 1, path.len, f);
    if (iv.fclose(f) == 0 and written == path.len and iv.rename(tmp, preference) == 0) return true;
    _ = iv.unlink(tmp);
    return false;
}
