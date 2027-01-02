const Mode = @import("stock.zig").Mode;

export fn main(argc: c_int, _: [*][*:0]const u8) c_int {
    const mode: Mode = if (argc == 1) .temporary else .permanent;
    if (!mode.prepare()) return 2;
    mode.replace();
    return 3;
}
