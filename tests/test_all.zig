//! Test all Stdlib modules
const std = @import("std");
const Stdlib = @import("Stdlib");

test "stdlib version" {
    try std.testing.expectEqualStrings("0.1.0", Stdlib.version);
}

test "collections module exists" {
    _ = Stdlib.collections;
}

test "async module exists" {
    _ = Stdlib.async_lib;
}

test "crypto module exists" {
    _ = Stdlib.crypto;
}

test "arm_intrinsics module exists" {
    _ = Stdlib.arm_intrinsics;
}

test "integration" {}

test "unit" {
    std.testing.refAllDecls(@import("unit/test_btree.zig"));
    std.testing.refAllDecls(@import("unit/test_b+tree.zig"));
}
