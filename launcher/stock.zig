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

    pub fn prepare(self: Mode) error{ MissingDesktop, CreateMarker, CloseMarker }!void {
        if (iv.access(desktop, iv.X_OK) != 0) return error.MissingDesktop;
        const file = iv.fopen(self.marker(), "wx") orelse return error.CreateMarker;
        if (iv.fclose(file) != 0) {
            self.undo();
            return error.CloseMarker;
        }
        if (self == .permanent) linux.sync();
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

const expected = @embedFile("home.sh");

fn matches(path: [*:0]const u8, bytes: []const u8) bool {
    const file = iv.fopen(path, "rb") orelse return false;
    defer _ = iv.fclose(file);
    var buf: [expected.len + 1]u8 = undefined;
    const n = iv.fread(&buf, 1, bytes.len + 1, file);
    return iv.feof(file) != 0 and iv.ferror(file) == 0 and @import("std").mem.eql(u8, buf[0..n], bytes);
}

pub fn canEnable() bool {
    return linux.E.init(linux.access("/mnt/ext1/applications/launcher-poc/home.pending", 0)) == .NOENT and
        iv.access("/mnt/ext1/system/kaft-autostart.disabled", iv.F_OK) == 0 and
        iv.access("/mnt/ext1/applications/Launcher.app", iv.X_OK) == 0 and
        iv.access(wrapper, iv.X_OK) == 0 and
        matches(Mode.permanent.marker(), "") and matches(wrapper, expected);
}

pub fn enable() bool {
    if (!canEnable() or iv.unlink(Mode.permanent.marker()) != 0) return false;
    linux.sync();
    return true;
}
