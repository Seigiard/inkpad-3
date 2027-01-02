const std = @import("std");
const model = @import("state.zig");
const sync = @import("sync.zig");
const wifi = @import("wifi.zig");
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
    label = iv.OpenFont(iv.iv_get_default_font(iv.FONT_STD), 48, 1);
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

fn pill(x: i32, y: i32, w: i32, h: i32, color: i32) void {
    const r = @divTrunc(h, 2);
    var dx: i32 = 0;
    var dy = r;
    while (dy > 0) : (dy -= 1) {
        while ((dx + 1) * (dx + 1) + (dy - 1) * (dy - 1) <= r * r) dx += 1;
        iv.FillArea(x + r - dx, y + r - dy, w - 2 * r + 2 * dx, 1, color);
        iv.FillArea(x + r - dx, y + r + dy - 1, w - 2 * r + 2 * dx, 1, color);
    }
}

fn toggle(id: Control, name: [*:0]const u8, on: bool) void {
    const b = id.box();
    const cy = b.y + @divTrunc(b.h, 2);
    text(.{ .x = 140, .y = b.y, .w = 500, .h = b.h }, label, ink, iv.ALIGN_LEFT, name);
    if (id == .light) {
        pill(76, cy - 14, 28, 28, ink);
        pill(81, cy - 9, 18, 18, paper);
        for ([_]i32{ -1, 1 }) |k| {
            iv.FillArea(88, cy + 24 * k - 5, 4, 10, ink);
            iv.FillArea(90 + 24 * k - 5, cy - 2, 10, 4, ink);
            for ([_]i32{ -1, 1 }) |j| {
                for (0..4) |n| {
                    const d: i32 = @intCast(n);
                    iv.DrawLine(90 + 14 * k + d - 2, cy + 14 * j, 90 + 20 * k + d - 2, cy + 20 * j, ink);
                }
            }
        }
    } else if (id == .wifi) {
        for (0..3) |n| {
            const i: i32 = @intCast(n);
            const w = 30 - i * 10;
            const y = cy - 22 + i * 12;
            var x: i32 = -w;
            while (x <= w) : (x += 1) iv.FillArea(90 + x, y + @divTrunc(x * x, 3 * w), 1, 6, ink);
        }
        pill(85, cy + 15, 10, 10, ink);
    } else {
        pill(64, cy - 24, 48, 48, ink);
        pill(76, cy - 32, 44, 44, paper);
    }
    pill(1190, cy - 40, 154, 80, ink);
    if (!on) pill(1195, cy - 35, 144, 70, paper);
    pill(if (on) 1274 else 1202, cy - 29, 58, 58, if (on) paper else ink);
}

fn primary(notice: [*:0]const u8) void {
    const b = Control.read.box();
    iv.FillArea(b.x, b.y, b.w, b.h, ink);
    for (0..6) |line| {
        const i: i32 = @intCast(line);
        for ([_]i32{ -1, 1 }) |side| {
            const edge = 353 + side * (79 - i);
            iv.DrawLine(353, 258 + i, edge, 237 + i, paper);
            iv.DrawLine(edge, 237, edge, 337, paper);
            iv.DrawLine(353, 358 - i, edge, 337 - i, paper);
            iv.DrawLine(353, 372 - i, edge + side * 13, 351 - i, paper);
            iv.DrawLine(edge + side * 13, 252, edge + side * 13, 351, paper);
        }
    }
    iv.FillArea(350, 258, 6, 100, paper);
    for ([_]i32{ 264, 280, 296 }) |y| {
        for (0..4) |n| {
            const d: i32 = @intCast(n);
            iv.DrawLine(292, y + d, 334, y + 11 + d, paper);
        }
    }
    text(.{ .x = 482, .y = b.y, .w = 842, .h = b.h }, title, paper, iv.ALIGN_LEFT, "Открыть читалку");
    const area = controls.notice_area;
    iv.FillArea(area.x, area.y, area.w, area.h, paper);
    text(area, small, ink, iv.ALIGN_CENTER, notice);
}

fn slider(input: controls.Input, id: Control) void {
    const name, const value = switch (id) {
        .brightness => .{ "Яркость", input.level },
        .warmth => .{ "Теплота", input.warmth },
        else => unreachable,
    };
    const b = id.box();
    const cy = b.y + @divTrunc(b.h, 2);
    const color = if (input.enabled(id)) ink else gray();
    text(b, label, color, iv.ALIGN_LEFT, name);
    if (value < 0 or value > 100) {
        text(b, small, color, iv.ALIGN_RIGHT, "Недоступно");
        return;
    }
    var buf: [24]u8 = undefined;
    _ = iv.snprintf(&buf, buf.len, "%d %%", value);
    text(b, small, color, iv.ALIGN_RIGHT, @ptrCast(&buf));
    const dx = @divTrunc(controls.track_width * value + 50, 100);
    const x = controls.track_start + dx;
    iv.FillArea(controls.track_start, cy - 4, controls.track_width, 8, gray());
    if (dx > 0) iv.FillArea(controls.track_start, cy - 6, dx, 12, color);
    pill(x - 29, cy - 29, 58, 58, color);
    pill(x - 22, cy - 22, 44, 44, paper);
}

fn gray() i32 {
    return if (paper == iv.BLACK) 0xaaaaaa else 0x777777;
}

fn lighting(input: controls.Input) void {
    const area = controls.light_area;
    iv.FillArea(area.x, area.y, area.w, area.h, paper);
    toggle(.light, "Подсветка", input.level > 0);
    const b = Control.schedule.box();
    if (input.automatic) |automatic| {
        const color = if (input.enabled(.schedule)) ink else gray();
        const y = b.y + @divTrunc(b.h, 2);
        for (0..4) |n| {
            const i: i32 = @intCast(n);
            iv.DrawRect(526 + i, y - 26 + i, 52 - 2 * i, 52 - 2 * i, color);
        }
        if (automatic) {
            iv.FillArea(526, y - 26, 52, 52, color);
            for (0..6) |n| {
                const i: i32 = @intCast(n);
                iv.DrawLine(536, y + i - 4, 547, y + i + 7, paper);
                iv.DrawLine(547, y + i + 7, 568, y + i - 15, paper);
            }
        }
        text(.{ .x = 600, .y = b.y, .w = 544, .h = b.h }, small, color, iv.ALIGN_LEFT, "Теплота по расписанию");
    } else {
        text(b, small, ink, iv.ALIGN_CENTER, "Системная шторка ›");
    }
    slider(input, .brightness);
    slider(input, .warmth);
}

pub fn portrait() bool {
    return iv.ScreenWidth() == 1404 and iv.ScreenHeight() == 1872;
}

fn status(header: model.Header) void {
    iv.FillArea(60, 24, 1284, 104, paper);
    var buf: [96]u8 = undefined;
    const now = header.now;
    const days = [_][*:0]const u8{ "Вс", "Пн", "Вт", "Ср", "Чт", "Пт", "Сб" };
    const months = [_][*:0]const u8{ "января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря" };
    if (iv.localtime(&now)) |time| {
        const t = time.*;
        _ = iv.snprintf(&buf, buf.len, "%02d:%02d", t.tm_hour, t.tm_min);
        text(row(24, 104), label, ink, iv.ALIGN_LEFT, @ptrCast(&buf));
        _ = iv.snprintf(&buf, buf.len, "%s, %d %s", days[@intCast(t.tm_wday)], t.tm_mday, months[@intCast(t.tm_mon)]);
        text(.{ .x = 228, .y = 24, .w = 435, .h = 104 }, small, ink, iv.ALIGN_LEFT, @ptrCast(&buf));
    }
    if (header.free_tenths) |tenths| {
        const gb: c_uint = @intCast(tenths / 10);
        const part: c_uint = @intCast(tenths % 10);
        _ = iv.snprintf(&buf, buf.len, "Свободно %u,%u ГБ", gb, part);
        text(.{ .x = 646, .y = 24, .w = 402, .h = 104 }, small, ink, iv.ALIGN_RIGHT, @ptrCast(&buf));
    }
    const battery = header.battery;
    if (battery >= 0 and battery <= 100) {
        _ = iv.snprintf(&buf, buf.len, "%d %%", battery);
        text(.{ .x = 1060, .y = 24, .w = 166, .h = 104 }, small, ink, iv.ALIGN_RIGHT, @ptrCast(&buf));
        frame(.{ .x = 1252, .y = 53, .w = 82, .h = 46 }, 4);
        iv.FillArea(1334, 65, 10, 22, ink);
        if (battery > 0) iv.FillArea(1260, 61, @divTrunc(66 * battery + 99, 100), 30, ink);
        if (header.charging) {
            iv.FillArea(1280, 56, 28, 40, paper);
            for (0..5) |n| {
                const i: i32 = @intCast(n);
                iv.DrawLine(1296 + i, 58, 1284 + i, 76, ink);
                iv.DrawLine(1284, 74 + i, 1303, 74 + i, ink);
                iv.DrawLine(1298 + i, 76, 1286 + i, 94, ink);
            }
        }
    }
}

fn network(display: wifi.Display) void {
    const b = Control.wifi.box();
    iv.FillArea(b.x, b.y, b.w, b.h, paper);
    toggle(.wifi, "Wi-Fi", display.powered());
    text(controls.network_status, small, ink, iv.ALIGN_RIGHT | iv.DOTS, display.label());
}

fn syncRow(state: sync.Status) void {
    const area = controls.sync_content;
    iv.FillArea(area.x, area.y, area.w, area.h, paper);
    const changes = state.count > 0 or state.phase == .done;
    const top = area.y + @as(i32, if (changes) 9 else 38);
    var buf: [96]u8 = undefined;
    text(.{ .x = 60, .y = top, .w = 290, .h = 54 }, label, ink, iv.ALIGN_LEFT, "Syncthing");
    if (state.last > 0) {
        if (iv.localtime(&state.last)) |stamp| {
            _ = iv.strftime(&buf, buf.len, "%d.%m %H:%M", stamp);
            text(.{ .x = 365, .y = top, .w = 370, .h = 54 }, small, ink, iv.ALIGN_RIGHT, @ptrCast(&buf));
        }
    }
    text(.{ .x = 60, .y = top + 64, .w = 682, .h = 50 }, small, ink, iv.ALIGN_LEFT | iv.DOTS, state.message());
    if (changes) {
        _ = iv.snprintf(&buf, buf.len, "Изменений: %u", state.count);
        text(.{ .x = 60, .y = top + 122, .w = 682, .h = 50 }, small, ink, iv.ALIGN_LEFT, @ptrCast(&buf));
    }
    const b = Control.sync.box();
    iv.DrawFrameCertifiedEx(b.x, b.y, b.w, b.h, 4, iv.SIDE_ALL, iv.ROUND_ALL, 18, ink, paper);
    text(b, small, ink, iv.ALIGN_CENTER, if (state.phase == .stopping) "Остановка…" else if (state.running()) "Остановить" else "Синхронизировать");
}

fn partial(b: Box) void {
    iv.PartialUpdate(b.x, b.y, b.w, b.h);
}

pub fn render(previous: *const model.State, state: *const model.State, force: bool) void {
    if (!state.visible) return;
    if (force or state.night != previous.night or state.busy() != previous.busy()) {
        draw(state);
        return;
    }
    if (!state.portrait or state.busy()) return;
    if (!std.meta.eql(state.header, previous.header)) {
        status(state.header);
        partial(row(24, 104));
    }
    const before = previous.input;
    const after = state.input;
    const brightness = before.level != after.level;
    const warmth = before.warmth != after.warmth;
    if (before.automatic != after.automatic or (before.level > 0) != (after.level > 0) or (brightness and warmth)) {
        lighting(after);
        partial(controls.light_area);
    } else if (brightness or warmth) {
        const id: Control = if (brightness) .brightness else .warmth;
        const b = id.box();
        iv.FillArea(b.x, b.y, b.w, b.h, paper);
        slider(after, id);
        partial(b);
    }
    if (!std.meta.eql(previous.network, state.network)) {
        network(state.network);
        partial(Control.wifi.box());
    }
    if (!std.meta.eql(previous.session, state.session)) {
        if (state.session) |session| syncRow(session);
        partial(controls.sync_content);
    }
}

fn draw(state: *const model.State) void {
    const night = state.night;
    const input = state.input;
    paper = if (night) iv.BLACK else iv.WHITE;
    ink = if (night) iv.WHITE else iv.BLACK;
    iv.FillArea(0, 0, iv.ScreenWidth(), iv.ScreenHeight(), paper);
    if (!state.portrait) {
        text(.{ .x = 0, .y = 0, .w = iv.ScreenWidth(), .h = iv.ScreenHeight() }, label, ink, iv.ALIGN_CENTER, "Нужен портретный режим. Коснитесь экрана для выхода.");
        iv.FullUpdate();
        return;
    }
    status(state.header);
    lighting(input);
    iv.FillArea(60, controls.Control.theme.box().y - 4, 1284, 3, gray());
    toggle(.theme, "Тёмная тема", night);
    iv.FillArea(60, controls.Control.wifi.box().y - 4, 1284, 3, gray());
    network(state.network);
    iv.FillArea(60, controls.sync_area.y, 1284, 3, gray());
    if (state.session) |session| syncRow(session);
    iv.FillArea(60, controls.footer_top, 1284, 4, ink);
    inline for (.{ Control.apps, Control.settings, Control.power }, .{ "Приложения", "Настройки", "Питание" }) |id, name| {
        const b = id.box();
        const cx = b.x + @divTrunc(b.w, 2);
        const cy = b.y + 79;
        switch (id) {
            .apps => for ([_]i32{ -29, 5 }) |dx| {
                for ([_]i32{ -29, 5 }) |dy| {
                    iv.DrawFrameCertifiedEx(cx + dx, cy + dy, 24, 24, 4, iv.SIDE_ALL, iv.ROUND_ALL, 5, ink, paper);
                }
            },
            .settings => for ([_]i32{ 2, -13, 14 }, 0..) |dx, n| {
                const y = cy - 22 + @as(i32, @intCast(n)) * 22;
                iv.FillArea(cx - 31, y - 2, 62, 5, ink);
                iv.FillArea(cx + dx - 8, y - 3, 16, 7, paper);
                iv.DrawCircleQuarter(cx + dx, y, 10, iv.ROUND_ALL, 4, ink, paper);
            },
            .power => {
                iv.DrawCircleQuarter(cx, cy + 3, 29, iv.ROUND_ALL, 5, ink, paper);
                iv.FillArea(cx - 14, cy - 30, 28, 17, paper);
                iv.FillArea(cx - 2, cy - 31, 5, 33, ink);
            },
            else => unreachable,
        }
        text(.{ .x = b.x, .y = b.y + 122, .w = b.w, .h = 58 }, small, ink, iv.ALIGN_CENTER, name);
    }
    primary(state.phase.notice());
    if (state.phase.overlayText()) |caption| {
        iv.DimArea(0, 0, iv.ScreenWidth(), iv.ScreenHeight(), if (night) iv.BLACK else iv.DGRAY);
        const panel = row(826, 220);
        iv.FillArea(panel.x, panel.y, panel.w, panel.h, paper);
        frame(panel, 4);
        text(panel, title, ink, iv.ALIGN_CENTER, caption);
    }
    iv.FullUpdate();
}

pub fn menuIcon(symbol: c_int) ?*iv.ibitmap {
    iv.FillArea(0, 0, 72, 72, iv.WHITE);
    iv.SetFont(label, iv.BLACK);
    _ = iv.DrawSymbol(12, 12, symbol);
    return iv.BitmapFromScreen(0, 0, 72, 72);
}

pub fn listRow(x: i32, y: i32, height: i32, name: [*:0]const u8, selected: bool) void {
    const w = iv.ScreenWidth() - 100;
    text(.{ .x = x + 36, .y = y, .w = w - 80, .h = height }, label, iv.BLACK, iv.ALIGN_LEFT | iv.DOTS, name);
    if (selected) _ = iv.DrawSymbol(x + w - 16, y + @divTrunc(height, 2) - 20, iv.SYMBOL_OK);
}
