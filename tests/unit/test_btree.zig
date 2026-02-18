const std = @import("std");
const testing = std.testing;
const Stdlib = @import("Stdlib");
const print = std.debug.print;
const BTree = Stdlib.collections.trees.BTree;

// ==========================================
// TEST & BENCHMARK SUITE
// ==========================================

test "BTree: Edge Case - Empty Tree" {
    var tree = BTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try testing.expect(tree.search(5) == false);

    var out = std.Io.Writer.Allocating.init(testing.allocator);
    defer out.deinit();
    const writer = &out.writer;
    try tree.format(writer);
    const str = out.written();

    try testing.expectEqualStrings("(Empty)", str);
}

test "BTree: Edge Case - Insert and Delete Internal Node" {
    var tree = BTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    // Setup a tree that requires height > 1
    try tree.insert(10);
    try tree.insert(11);
    try tree.insert(12);
    try tree.insert(13);
    try tree.insert(14);
    print("\n{f}\n", .{tree});

    // With Order 3 (Max 2 keys), the tree structure is likely:
    // Root: [11, 13]
    // Children: [10], [12], [14]

    // ACTION: Delete 11.
    // 11 is an internal key. The code must swap it with its predecessor (10),
    // delete 10, causing the left child [10] to underflow.
    // The left child must then merge with the middle child [12].
    // The bug fix ensures 'mergeNodes' is called and memory is freed.
    try tree.delete(11);

    // Verify 11 is gone
    try testing.expect(tree.search(11) == false);

    // Verify Root is updated (should now only contain 13)
    try testing.expect(tree.root.?.n == 1);
    try testing.expect(tree.root.?.keys[0] == 13);

    // Verify the children merged correctly
    // The new left child should contain [10, 12]
    try testing.expect(tree.root.?.children[0].?.n == 2);
}

test "BTree: Edge Case - Root Split (Order 3)" {
    var tree = BTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    // Order 3 allows 1 key per node. Inserting 3 keys forces a root split.
    try tree.insert(10);
    try tree.insert(20);
    try tree.insert(5);

    // Tree structure should be: [10] -> [5], [20]
    try testing.expect(tree.root != null);
    // Root is internal, so n=1 (key 10)
    try testing.expect(tree.root.?.n == 1);
    try testing.expect(tree.root.?.leaf == false);
    try testing.expect(tree.root.?.keys[0] == 10);
}

test "BTree: Edge Case - Duplicate Keys" {
    var tree = BTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try tree.insert(10);
    try tree.insert(10); // Insert duplicate
    try tree.insert(10); // Insert duplicate again

    // Depending on implementation, this might occupy 3 slots or 1.
    // This test checks it doesn't crash.
    const found = tree.search(10);
    try testing.expect(found != false);
}

test "BTree: Deletion - Simple Leaf" {
    var tree = BTree(i32, 4).init(testing.allocator);
    defer tree.deinit();

    const items = [_]i32{ 10, 20, 5, 6 };
    for (items) |i| try tree.insert(i);

    try tree.delete(20); // Remove from leaf

    var out = std.Io.Writer.Allocating.init(testing.allocator);
    defer out.deinit();
    const writer = &out.writer;
    try tree.format(writer);
    const str = out.written();

    // Expect: 5 6 10
    try testing.expect(std.mem.indexOf(u8, str, "5") != null);
    try testing.expect(std.mem.indexOf(u8, str, "6") != null);
    try testing.expect(std.mem.indexOf(u8, str, "10") != null);
    try testing.expect(std.mem.indexOf(u8, str, "20") == null);
}

test "BTree: Deletion - Merge Underflow" {
    // Force a merge scenario.
    // With Order 3 (Min degree t=1), nodes can hold 0 keys (technically t-1).
    // If we use Order 4 (t=2), nodes must have at least 1 key.
    var tree = BTree(i32, 4).init(testing.allocator);
    defer tree.deinit();

    // Fill root, then fill children, then delete to force merge
    // 10, 20, 30, 40, 50, 60, 70...
    // This complex setup is simplified by standard check:
    // Insert 1..10, Delete random until merges happen.

    var i: i32 = 1;
    while (i <= 20) : (i += 1) {
        try tree.insert(i);
    }

    var out = std.Io.Writer.Allocating.init(testing.allocator);
    defer out.deinit();
    const writer = &out.writer;
    try tree.format(writer);
    // const str = out.written();
    // Remove keys to trigger edge cases
    try tree.delete(1);
    try tree.delete(20);
    try tree.delete(10); // Likely internal node -> triggers the fixed merge path

    // If the memory leak bug exists, `tree.deinit()` (called in defer)
    // will detect leaks here and fail the test.
}

test "BTree: Generic Types (u64)" {
    var tree = BTree(u64, 5).init(testing.allocator);
    defer tree.deinit();

    const max: u64 = std.math.maxInt(u64);
    try tree.insert(max);
    try tree.insert(0);

    try testing.expect(tree.search(max) != false);
    try testing.expect(tree.search(0) != false);
}

// Simple Benchmark Function
fn benchmarkInsert(allocator: std.mem.Allocator, comptime Order: usize, count: usize) !void {
    const Timer = std.time.Timer;
    var timer = try Timer.start();

    var tree = BTree(i32, Order).init(allocator);
    defer tree.deinit();

    var rnd = std.Random.DefaultPrng.init(0);
    const random = rnd.random();

    // Insert
    const start = timer.read();
    var i: i32 = 0;
    while (i < @as(i32, @intCast(count))) : (i += 1) {
        try tree.insert(random.int(i32));
    }
    const end = timer.read();

    std.debug.print("Order({d}) Inserted {d} items in {d}ms\n", .{ Order, count, (end - start) / 1_000_000 });

    // Search random sample
    const search_start = timer.read();
    i = 0;
    while (i < 1000) : (i += 1) {
        _ = tree.search(random.int(i32));
    }
    const search_end = timer.read();
    std.debug.print("Order({d}) Searched 1000 items in {d}us\n", .{ Order, (search_end - search_start) / 1000 });

    // print("\n{f}\n", .{tree});
}

test "BTree: Benchmark" {
    try benchmarkInsert(testing.allocator, 50, 1000);
}

test "BTree: toOwnedSlice" {
    var tree = BTree(i32, 4).init(testing.allocator);
    defer tree.deinit();

    // Insert unsorted data
    try tree.insert(10);
    try tree.insert(5);
    try tree.insert(20);
    try tree.insert(15);

    // Get sorted slice
    const slice = try tree.toOwnedSlice(testing.allocator);
    defer testing.allocator.free(slice); // Caller must free the slice

    // Verify it is sorted correctly
    try testing.expectEqualSlices(i32, &[_]i32{ 5, 10, 15, 20 }, slice);
    print("\n{f}\n", .{tree});
}
