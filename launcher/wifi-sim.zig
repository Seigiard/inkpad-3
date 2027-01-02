const std = @import("std");
const iv = @import("ink.zig").iv;
const wifi = @import("wifi.zig");

var now: c_long = 100;
var powered = true;

export fn QueryNetwork() c_int {
    return iv.NET_WIFI | @as(c_int, if (powered) iv.NET_WIFIREADY else 0);
}

export fn GetNetState() c_int {
    return iv.DISCONNECTED;
}

export fn NetInfo() ?*iv.iv_netinfo {
    _ = iv.sleep(10);
    return null;
}

export fn clock_gettime(_: c_int, out: *iv.struct_timespec) c_int {
    out.* = .{ .tv_sec = now, .tv_nsec = 0 };
    return 0;
}

fn tick() wifi.Display {
    _ = iv.usleep(100000);
    now += 1;
    return wifi.observe();
}

export fn main(argc: c_int, args: [*][*:0]const u8) c_int {
    // #given
    if (argc > 1 and std.mem.eql(u8, std.mem.span(args[1]), "resume")) {
        // #when
        _ = wifi.observe();
        wifi.cancelQuery();
        _ = iv.usleep(100000);
        var result = wifi.observe();
        for (0..10) |_| {
            if (!wifi.reading()) break;
            result = tick();
        }
        // #then
        return if (std.mem.eql(u8, std.mem.sliceTo(&result.name, 0), "Test Network")) 0 else 4;
    }
    if (argc == 1) {
        // #when
        _ = wifi.observe();
        // #then
        for (0..15) |_| {
            const result = tick();
            if (result.state == .connected and std.mem.eql(u8, std.mem.sliceTo(&result.name, 0), "Test Network")) return 0;
        }
        return 1;
    }
    // #when
    powered = false;
    wifi.toggle();
    for (0..70) |_| {
        _ = tick();
        if (!wifi.active()) break;
    }
    // #then
    if (wifi.active()) return 2;
    wifi.toggle();
    powered = true;
    for (0..10) |_| {
        const result = tick();
        if (!wifi.active() and !result.failed and result.powered()) return 0;
    }
    return 3;
}
