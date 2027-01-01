pub const iv = @cImport({
    @cDefine("_LARGEFILE64_SOURCE", "1");
    @cInclude("inkview.h");
    @cInclude("sys/statvfs.h");
    @cInclude("dlfcn.h");
});

// The SDK exports these functions without declarations. Older firmware may omit them.
const GetAuto = *align(1) const fn () callconv(.c) c_int;
const SetAuto = *align(1) const fn (c_int) callconv(.c) void;
var get_auto: ?GetAuto = null;
var set_auto: ?SetAuto = null;

pub fn initSchedule() void {
    get_auto = @ptrCast(iv.dlsym(null, "hw_is_frontlight_color_auto"));
    set_auto = @ptrCast(iv.dlsym(null, "hw_set_frontlight_color_auto_enabled"));
}

pub fn scheduled() ?bool {
    const read = get_auto orelse return null;
    if (set_auto == null) return null;
    return read() != 0;
}

pub fn changeSchedule() void {
    if (scheduled()) |on| {
        set_auto.?(@intFromBool(!on));
    } else {
        openPanel();
    }
}

pub fn usbConnected() c_int {
    const Usb = *align(1) const fn () callconv(.c) c_int;
    const connected: ?Usb = @ptrCast(iv.dlsym(null, "IsUSBconnected"));
    return if (connected) |get| get() else -1;
}

pub fn openPanel() void {
    var ctx = iv.control_panel{ .flags = 0 };
    iv.OpenControlPanel(&ctx);
    if (iv.FindTaskByAppName(iv.CONTROL_PANEL_APP_PATH) < 1)
        iv.Message(iv.ICON_WARNING, "PocketBook", "Не удалось открыть системную шторку", 3000);
}
