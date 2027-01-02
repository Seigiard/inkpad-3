const stock = @import("stock.zig");

export fn main(argc: c_int, _: [*][*:0]const u8) c_int {
    if (argc == 3) return if (stock.enable()) 0 else 2;
    const mode: stock.Mode = if (argc == 1) .temporary else .permanent;
    mode.prepare() catch return 2;
    mode.replace();
    return 3;
}
