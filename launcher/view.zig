const iv = @import("ink.zig").iv;
const controls = @import("controls.zig");
const Box = controls.Box;
const Control = controls.Control;
const row = controls.row;

var small: ?*iv.ifont = null;
var label: ?*iv.ifont = null;
var title: ?*iv.ifont = null;
var ink: i32 = iv.BLACK;
var paper: i32 = iv.WHITE;

pub fn init() bool {
    small = iv.OpenFont(iv.iv_get_default_font(iv.FONT_STD), 40, 1);
    label = iv.OpenFont(iv.iv_get_default_font(iv.FONT_STD), 52, 1);
    title = iv.OpenFont(iv.iv_get_default_font(iv.FONT_BOLD), 68, 1);
    return small != null and label != null and title != null;
}

pub fn close() void {
    if (small) |f| iv.CloseFont(f);
    if (label) |f| iv.CloseFont(f);
    if (title) |f| iv.CloseFont(f);
}

fn text(b: Box, font: ?*iv.ifont, color: i32, align_flags: i32, s: [*:0]const u8) void {
    iv.SetFont(font, color);
    _ = iv.DrawTextRect(b.x, b.y, b.w, b.h, s, align_flags | iv.VALIGN_MIDDLE);
}

fn frame(b: Box, thickness: i32) void {
    var i: i32 = 0;
    while (i < thickness) : (i += 1)
        iv.DrawRect(b.x + i, b.y + i, b.w - 2 * i, b.h - 2 * i, ink);
}

fn toggle(id: Control, name: [*:0]const u8, on: bool) void {
    const b = id.box();
    text(b, label, ink, iv.ALIGN_LEFT, name);
    const y = b.y + @divTrunc(b.h, 2) - 42;
    frame(.{ .x = 1164, .y = y, .w = 180, .h = 84 }, 5);
    iv.FillArea(if (on) 1254 else 1176, y + 12, 78, 60, ink);
    text(.{ .x = 900, .y = y, .w = 228, .h = 84 }, small, ink, iv.ALIGN_RIGHT, if (on) "Вкл." else "Выкл.");
}

pub fn primary(opening: bool, notice: [*:0]const u8) void {
    const b = Control.read.box();
    iv.FillArea(b.x, b.y, b.w, b.h, ink);
    for (0..7) |line| {
        const i: i32 = @intCast(line);
        for ([_]i32{ -1, 1 }) |side| {
            const edge = 702 + side * (96 - i);
            iv.DrawLine(702, 336 + i, edge, 310 + i, paper);
            iv.DrawLine(edge, 310, edge, 438, paper);
            iv.DrawLine(702, 464 - i, edge, 438 - i, paper);
        }
    }
    iv.FillArea(699, 336, 7, 128, paper);
    text(row(488, 110), title, paper, iv.ALIGN_CENTER, if (opening) "Открываем…" else "Открыть читалку");
    iv.FillArea(60, 650, 1284, 88, paper);
    text(row(650, 88), small, ink, iv.ALIGN_CENTER, notice);
}

pub fn lighting(level: i32) void {
    var value: [24]u8 = undefined;
    iv.FillArea(60, 742, 1284, 428, paper);
    toggle(.light, "Подсветка", level > 0);
    const b = row(910, 96);
    text(b, label, ink, iv.ALIGN_LEFT, "Яркость");
    _ = iv.snprintf(&value, value.len, "%d %%", level);
    text(b, label, ink, iv.ALIGN_RIGHT, @ptrCast(&value));
    frame(.{ .x = 90, .y = 1074, .w = 1224, .h = 32 }, 4);
    if (level > 0) {
        const width = @divTrunc(1224 * level + 50, 100);
        iv.FillArea(90, 1074, width, 32, ink);
        iv.FillArea(90 + width - 18, 1044, 36, 92, ink);
    }
}

pub fn portrait() bool {
    return iv.ScreenWidth() == 1404 and iv.ScreenHeight() == 1872;
}

pub fn draw(input: controls.Input, night: bool, notice: [*:0]const u8) void {
    paper = if (night) iv.BLACK else iv.WHITE;
    ink = if (night) iv.WHITE else iv.BLACK;
    iv.FillArea(0, 0, iv.ScreenWidth(), iv.ScreenHeight(), paper);
    if (!portrait()) {
        text(.{ .x = 0, .y = 0, .w = iv.ScreenWidth(), .h = iv.ScreenHeight() }, label, ink, iv.ALIGN_CENTER, "Нужен портретный режим. Коснитесь экрана для выхода.");
        iv.FullUpdate();
        return;
    }
    var info: [48]u8 = undefined;
    const now = iv.time(null);
    if (iv.strftime(&info, info.len, "%H:%M", iv.localtime(&now)) > 0)
        text(row(48, 100), label, ink, iv.ALIGN_LEFT, @ptrCast(&info));
    const battery = iv.GetBatteryPower();
    if (battery >= 0 and battery <= 100) {
        _ = iv.snprintf(&info, info.len, "%d %%", battery);
        text(.{ .x = 900, .y = 48, .w = 330, .h = 100 }, small, ink, iv.ALIGN_RIGHT, @ptrCast(&info));
        frame(.{ .x = 1252, .y = 75, .w = 82, .h = 46 }, 4);
        iv.FillArea(1334, 87, 10, 22, ink);
        if (battery > 0) iv.FillArea(1260, 83, @divTrunc(66 * battery + 99, 100), 30, ink);
    }
    primary(input.opening, notice);
    lighting(input.level);
    iv.FillArea(60, 1208, 1284, 3, ink);
    toggle(.theme, "Тёмная тема", night);
    frame(Control.exit.box(), 4);
    text(Control.exit.box(), label, ink, iv.ALIGN_CENTER, "Выйти");
    iv.FullUpdate();
}
