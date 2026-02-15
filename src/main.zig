//! Stdlib Test Executable
const std = @import("std");
const Stdlib = @import("Stdlib");

pub fn main() !void {
    const stdout = std.io.getStdOut().writer();
    try stdout.print("Stdlib version: {s}\n", .{Stdlib.version});
    try stdout.print("HeranOS Extended Standard Library\n", .{});
}
