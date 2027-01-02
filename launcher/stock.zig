const iv = @import("ink.zig").iv;
const linux = @import("std").os.linux;
const desktop = "/ebrmain/bin/bookshelf.app";
const wrapper = "/mnt/ext1/system/bin/bookshelf.app";

pub const Mode = enum {
    temporary,
    permanent,

    fn marker(self: Mode) [*:0]const u8 {
        return switch (self) {
            .temporary => "/tmp/inkpad-home/stock",
            .permanent => "/mnt/ext1/applications/launcher-poc/home.disabled",
        };
    }

    pub fn prepare(self: Mode) bool {
        if (iv.access(desktop, iv.X_OK) != 0) return false;
        const file = iv.fopen(self.marker(), "wx") orelse return false;
        if (iv.fclose(file) != 0) {
            self.undo();
            return false;
        }
        if (self == .permanent) linux.sync();
        return true;
    }

    fn undo(self: Mode) void {
        _ = iv.unlink(self.marker());
        if (self == .permanent) linux.sync();
    }

    pub fn replace(self: Mode) void {
        _ = iv.execl(desktop, desktop, @as(?[*:0]const u8, null));
        // InkView has closed. Re-enter through the guarded Home path if exec fails.
        self.undo();
        _ = iv.execl(wrapper, wrapper, @as(?[*:0]const u8, null));
    }
};
