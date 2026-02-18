const std = @import("std");
const Stdlib = @import("Stdlib");
const testing = std.testing;
const print = std.debug.print;
const BPlusTree = Stdlib.collections.trees.BPlusTree;

// ==========================================
// TEST & BENCHMARK SUITE
// ==========================================

test "B+Tree: Edge Case - Empty Tree" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try testing.expect(tree.search(5) == false);

    var out = std.Io.Writer.Allocating.init(testing.allocator);
    defer out.deinit();
    const writer = &out.writer;
    try tree.format(writer);
    const str = out.written();

    try testing.expectEqualStrings("(Empty)", str);
}

test "B+Tree: Edge Case - Insert and Delete Internal Node" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    // Setup a tree that requires height > 1
    // Order 3 -> Max 2 keys.
    // Insert 10, 11 -> Root [10, 11]
    // Insert 12 -> Split Root -> [11] -> [10], [12]
    // Insert 13 -> Right leaf [12, 13]
    // Insert 14 -> Split Right Leaf -> Root becomes [11, 13] -> Children [10], [12], [14]

    try tree.insert(10);
    try tree.insert(11);
    try tree.insert(12);
    try tree.insert(13);
    try tree.insert(14);

    print("Tree:\n{f}\n", .{tree});

    // ACTION: Delete 11.
    try tree.delete(11);
    print("After Delete: \n{f}\n", .{tree});

    // Verify 11 is gone
    try testing.expect(tree.search(11) == false);

    try testing.expect(tree.root.?.n == 2);

    // Verify the children merged correctly
    try testing.expect(tree.root.?.children[0].?.n == 1);
}

test "B+Tree: Edge Case - Root Split (Order 3)" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    // Order 3 allows 2 keys per node (max).
    // Inserting 3 keys forces a split.
    try tree.insert(10);
    try tree.insert(20);
    print("Tree:\n{f}\n", .{tree});

    try tree.insert(5);

    print("Tree:\n{f}\n", .{tree});

    // Tree structure should be:
    // Internal Root: [10]
    // Left Leaf: [5]
    // Right Leaf: [10, 20] (Note: B+ copies the separator up, but keeps it in the leaf)

    try testing.expect(tree.root != null);
    try testing.expect(tree.root.?.leaf == false);
    try testing.expect(tree.root.?.n == 1);
    try testing.expect(tree.root.?.keys[0] == 10);

    // Verify leaf linkage
    try testing.expect(tree.root.?.children[0].?.next != null);
    try testing.expect(tree.root.?.children[0].?.next == tree.root.?.children[1].?);
}

test "B+Tree: Edge Case - Duplicate Keys" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try tree.insert(10);
    try tree.insert(10); // Attempt duplicate
    try tree.insert(10); // Attempt duplicate again
    print("Tree:\n{f}\n", .{tree});

    // Search for the key
    const found = tree.search(10);
    try testing.expect(found == true);

    // B+ Tree usually does not store duplicate keys in standard implementations
    // unless configured for it. Our implementation returns .Duplicate.
    // Total keys should be 1.
    const count = tree.totalKeys();
    print("Count {d}\n", .{count});
    try testing.expect(count == 1);
}

test "B+Tree: Deletion - Simple Leaf" {
    var tree = BPlusTree(i32, 4).init(testing.allocator);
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

test "B+Tree: Deletion - Merge Underflow" {
    // Force a merge scenario with Order 4 (t=2).
    // Nodes must have at least 1 key.
    var tree = BPlusTree(i32, 4).init(testing.allocator);
    defer tree.deinit();

    var i: i32 = 1;
    while (i <= 20) : (i += 1) {
        try tree.insert(i);
    }
    print("Tree:\n{f}\n", .{tree});

    // Verify initial state
    try testing.expect(tree.totalKeys() == 20);
    try testing.expect(tree.search(10) == true);

    // Remove keys to trigger edge cases (underflow and merges)
    try tree.delete(1);
    try tree.delete(20);
    try tree.delete(10);
    try tree.delete(2);
    try tree.delete(3);

    print("Tree:\n{f}\n", .{tree});

    // // Verify structure is still valid
    try testing.expect(tree.search(10) == false);
    try testing.expect(tree.search(15) == true);
    try testing.expect(tree.search(1) == false);

    i = 20;
    while (i <= 30) : (i += 1) {
        if (@mod(i, 2) == 0) {
            try tree.insert(-1 * i);
        } else {
            try tree.insert(i);
        }
    }
    print("Tree:\n{f}\n", .{tree});
    tree.inOrder();
}

test "B+Tree: Generic Types (u64)" {
    var tree = BPlusTree(u64, 5).init(testing.allocator);
    defer tree.deinit();

    const max: u64 = std.math.maxInt(u64);
    try tree.insert(max);
    try tree.insert(0);

    try testing.expect(tree.search(max) == true);
    try testing.expect(tree.search(0) == true);
}

test "B+Tree: Leaf Traversal (Linked List)" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try tree.insert(50);
    try tree.insert(10);
    try tree.insert(30);
    try tree.insert(20);
    try tree.insert(40);

    tree.inOrder();

    // we trust it doesn't crash.
    // But let's verify totalKeys.
    try testing.expect(tree.totalKeys() == 5);
}

fn benchmarkInsert(allocator: std.mem.Allocator, comptime Order: usize, count: usize) !void {
    const Timer = std.time.Timer;
    var timer = try Timer.start();

    var tree = BPlusTree(i32, Order).init(allocator);
    defer tree.deinit();

    var rnd = std.Random.DefaultPrng.init(0);
    const random = rnd.random();

    const start = timer.read();
    var i: i32 = 0;
    while (i < @as(i32, @intCast(count))) : (i += 1) {
        try tree.insert(random.int(i32));
    }
    const end = timer.read();

    std.debug.print("Order({d}) Inserted {d} items in {d}ms\n", .{ Order, count, (end - start) / 1_000_000 });

    const search_start = timer.read();
    i = 0;
    while (i < 1000) : (i += 1) {
        _ = tree.search(random.int(i32));
    }
    const search_end = timer.read();
    std.debug.print("Order({d}) Searched 1000 items in {d}us\n", .{ Order, (search_end - search_start) / 1000 });
}

test "B+Tree: Benchmark" {
    try benchmarkInsert(testing.allocator, 50, 1000);
}

test "B+Tree: toOwnedSlice" {
    var tree = BPlusTree(i32, 3).init(testing.allocator);
    defer tree.deinit();

    try tree.insert(10);
    try tree.insert(5);
    try tree.insert(20);
    try tree.insert(15);

    const slice = try tree.toOwnedSlice(testing.allocator);
    defer testing.allocator.free(slice);

    try testing.expectEqualSlices(i32, &[_]i32{ 5, 10, 15, 20 }, slice);
}
