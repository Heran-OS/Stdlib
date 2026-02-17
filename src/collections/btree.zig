const std = @import("std");
const print = std.debug.print;

pub fn BTree(comptime T: type, comptime Order: usize) type {
    comptime {
        if (Order < 3) @compileError("B-Tree Order must be at least 3");
    }

    return struct {
        const Self = @This();
        const Allocator = std.mem.Allocator;

        const Node = struct {
            keys: [Order - 1]T,
            children: [Order]?*Node,
            n: usize,
            leaf: bool,
        };

        allocator: Allocator,
        root: ?*Node = null,

        // ==========================================
        // Lifecycle & Init
        // ==========================================

        pub fn init(allocator: Allocator) Self {
            return .{ .allocator = allocator, .root = null };
        }

        pub fn deinit(self: *Self) void {
            if (self.root) |r| self.freeNode(r);
            self.root = null;
        }

        fn freeNode(self: *Self, node: *Node) void {
            if (!node.leaf) {
                for (node.children[0 .. node.n + 1]) |child_opt| {
                    if (child_opt) |child| self.freeNode(child);
                }
            }
            self.allocator.destroy(node);
        }

        fn createNode(self: *Self, is_leaf: bool) !*Node {
            const node = try self.allocator.create(Node);
            node.* = .{
                .keys = [_]T{0} ** (Order - 1),
                .children = [_]?*Node{null} ** Order,
                .n = 0,
                .leaf = is_leaf,
            };
            return node;
        }

        // ==========================================
        // Enum & Helpers
        // ==========================================

        const KeyStatus = enum {
            Duplicate,
            SearchFailure,
            Success,
            InsertIt,
            LessKeys,
        };

        fn searchPos(key: T, key_arr: []const T) usize {
            var pos: usize = 0;
            while (pos < key_arr.len and key > key_arr[pos]) {
                pos += 1;
            }
            return pos;
        }

        // ==========================================
        // Insertion
        // ==========================================

        pub fn insert(self: *Self, k: T) !void {
            var upKey: T = undefined;
            var newNode: ?*Node = null;

            const status = try self.ins(self.root, k, &upKey, &newNode);

            if (status == .Duplicate) {
                print("Key already available\n", .{});
                return;
            }

            if (status == .InsertIt) {
                const uproot = self.root;
                // FIX: If root was null, new node is Leaf. Else Internal.
                const isLeaf = (uproot == null);
                const newRoot = try self.createNode(isLeaf);

                newRoot.n = 1;
                newRoot.keys[0] = upKey;
                newRoot.children[0] = uproot;
                newRoot.children[1] = newNode;

                self.root = newRoot;
            }
        }

        fn ins(self: *Self, ptr: ?*Node, key: T, upKey: *T, newNode: *?*Node) !KeyStatus {
            if (ptr == null) {
                upKey.* = key;
                newNode.* = null;
                return .InsertIt;
            }

            const n = ptr.?.n;
            const pos = searchPos(key, ptr.?.keys[0..n]);

            if (pos < n and key == ptr.?.keys[pos]) {
                return .Duplicate;
            }

            var newKey: T = undefined;
            var newPtr: ?*Node = null;
            const value = try self.ins(ptr.?.children[pos], key, &newKey, &newPtr);

            if (value != .InsertIt) return value;

            if (n < Order - 1) {
                var i: isize = @intCast(n);
                while (i > @as(isize, @intCast(pos))) : (i -= 1) {
                    ptr.?.keys[@intCast(i)] = ptr.?.keys[@intCast(i - 1)];
                    ptr.?.children[@intCast(i + 1)] = ptr.?.children[@intCast(i)];
                }
                ptr.?.keys[@intCast(pos)] = newKey;
                ptr.?.children[@intCast(pos + 1)] = newPtr;
                ptr.?.n += 1;
                return .Success;
            }

            var lastKey: T = undefined;
            var lastPtr: ?*Node = null;

            if (pos == Order - 1) {
                lastKey = newKey;
                lastPtr = newPtr;
            } else {
                lastKey = ptr.?.keys[Order - 2];
                lastPtr = ptr.?.children[Order - 1];
                var i: isize = @intCast(Order - 2);
                while (i > @as(isize, @intCast(pos))) : (i -= 1) {
                    ptr.?.keys[@intCast(i)] = ptr.?.keys[@intCast(i - 1)];
                    ptr.?.children[@intCast(i + 1)] = ptr.?.children[@intCast(i)];
                }
                ptr.?.keys[@intCast(pos)] = newKey;
                ptr.?.children[@intCast(pos + 1)] = newPtr;
            }

            const splitPos = (Order - 1) / 2;
            upKey.* = ptr.?.keys[splitPos];

            const rightNode = try self.createNode(ptr.?.leaf);
            newNode.* = rightNode;

            ptr.?.n = splitPos;
            rightNode.n = Order - 1 - splitPos;

            var i: usize = 0;
            while (i < rightNode.n) : (i += 1) {
                rightNode.children[i] = ptr.?.children[i + splitPos + 1];
                if (i < rightNode.n - 1) {
                    rightNode.keys[i] = ptr.?.keys[i + splitPos + 1];
                } else {
                    rightNode.keys[i] = lastKey;
                }
            }
            rightNode.children[rightNode.n] = lastPtr;

            return .InsertIt;
        }

        // ==========================================
        // Deletion
        // ==========================================

        pub fn delete(self: *Self, key: T) !void {
            const value = try self.del(self.root, key);
            switch (value) {
                .SearchFailure => {
                    print("Key {} is not available\n", .{key});
                    return error.KeyNotFound;
                },
                .LessKeys => {
                    // Root has become empty, shrink tree height
                    const uproot = self.root;
                    if (uproot) |ur| {
                        self.root = ur.children[0];
                        self.allocator.destroy(ur);
                    }
                },
                else => {},
            }
        }

        fn del(self: *Self, ptr: ?*Node, key: T) !KeyStatus {
            if (ptr == null) return .SearchFailure;

            const n = ptr.?.n;
            const pos = searchPos(key, ptr.?.keys[0..n]);
            const min = (Order - 1) / 2;

            var status: KeyStatus = undefined;

            // Case 1: Key is in this node
            if (pos < n and key == ptr.?.keys[pos]) {
                if (ptr.?.leaf) {
                    // Remove from leaf
                    for (pos + 1..n) |i| {
                        ptr.?.keys[i - 1] = ptr.?.keys[i];
                        ptr.?.children[i] = ptr.?.children[i + 1];
                    }
                    ptr.?.n -= 1;
                    return if (ptr.?.n >= (if (self.root == ptr) 1 else min)) .Success else .LessKeys;
                } else {
                    // Key in internal node: Replace with predecessor
                    var qp = ptr.?.children[pos].?;
                    while (!qp.leaf) {
                        qp = qp.children[qp.n].?;
                    }
                    const predKey = qp.keys[qp.n - 1];
                    ptr.?.keys[pos] = predKey;

                    // Recursively delete the predecessor, but DO NOT return yet.
                    // We must check if this deletion caused an underflow below us.
                    status = try self.del(ptr.?.children[pos], predKey);
                }
            } else {
                // Case 2: Key is not in this node, recurse down
                status = try self.del(ptr.?.children[pos], key);
            }

            // Handle Underflow (Fix for the leak starts here)
            if (status != .LessKeys) return status;

            if (pos > 0 and ptr.?.children[pos - 1].?.n > min) {
                // Borrow from Left
                self.borrowFromLeft(ptr.?, pos);
                return .Success;
            } else if (pos < n and ptr.?.children[pos + 1].?.n > min) {
                // Borrow from Right
                self.borrowFromRight(ptr.?, pos);
                return .Success;
            } else {
                // Merge
                // Determine pivot. If we are at the end (pos == n), merge with left sibling.
                // Otherwise merge with right sibling.
                const pivot = if (pos == n) pos - 1 else pos;
                _ = try self.mergeNodes(ptr.?, pivot);

                // After merge, check if we removed from the current node (if pos == pivot)
                // or the right child. Logic simplifies to just checking count.
                return if (ptr.?.n >= (if (self.root == ptr) 1 else min)) .Success else .LessKeys;
            }
        }
        fn borrowFromLeft(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos - 1].?;

            // Shift child right
            var i: usize = child.n;
            while (i > 0) : (i -= 1) {
                child.children[i + 1] = child.children[i];
            }
            child.children[1] = child.children[0];

            for (0..child.n) |index| {
                child.keys[index + 1] = child.keys[index];
            }

            // Move parent key down to child
            child.keys[0] = parent.keys[pos - 1];
            child.children[0] = sibling.children[sibling.n];
            child.n += 1;

            // Move sibling key up to parent
            parent.keys[pos - 1] = sibling.keys[sibling.n - 1];
            sibling.n -= 1;
        }

        fn borrowFromRight(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos + 1].?;

            // Move parent key down to child
            child.keys[child.n] = parent.keys[pos];
            child.children[child.n + 1] = sibling.children[0];
            child.n += 1;

            // Move sibling key up to parent
            parent.keys[pos] = sibling.keys[0];

            // Shift sibling left
            for (0..sibling.n - 1) |i| {
                sibling.keys[i] = sibling.keys[i + 1];
            }
            for (0..sibling.n) |i| {
                sibling.children[i] = sibling.children[i + 1];
            }
            sibling.n -= 1;
        }

        fn mergeNodes(self: *Self, parent: *Node, pos: usize) !KeyStatus {
            const left = parent.children[pos].?;
            const right = parent.children[pos + 1].?;
            const old_n = left.n;

            // 1. Pull down parent key to Left
            left.keys[old_n] = parent.keys[pos];

            // 2. Bridge the children
            // The first child of Right becomes the child immediately following the pivot key in Left
            left.children[old_n + 1] = right.children[0];

            // 3. Copy remaining keys and children from Right to Left
            for (0..right.n) |i| {
                left.keys[old_n + 1 + i] = right.keys[i];
                // Copy children starting from right.children[1]
                left.children[old_n + 2 + i] = right.children[i + 1];
            }

            // Update the count for the merged node
            left.n = old_n + 1 + right.n;

            // 4. Free the Right node
            self.allocator.destroy(right);

            // 5. Shift Parent keys and pointers left to fill the gap
            // The gap is at index `pos` (where the pivot key was)
            // and index `pos + 1` (where the Right node pointer was)

            // Shift keys: keys[pos+1] moves to keys[pos], etc.
            for (pos + 1..parent.n) |i| {
                parent.keys[i - 1] = parent.keys[i];
            }

            // Shift children: children[pos+2] moves to children[pos+1], etc.
            // Note: We start shifting from pos+2 because children[pos+1] (Right node) is already gone.
            for (pos + 2..parent.n + 1) |i| {
                parent.children[i - 1] = parent.children[i];
            }

            // Clear the last dangling pointer
            parent.children[parent.n] = null;
            parent.n -= 1;

            return .Success;
        }

        // ==========================================
        // Search (Mapped from C 'search')
        // ==========================================

        pub fn search(self: *Self, key: T) bool {
            var ptr = self.root;
            print("Search path:\n", .{});

            while (ptr != null) {
                // Print current node keys
                for (0..ptr.?.n) |i| {
                    print(" {}", .{ptr.?.keys[i]});
                }
                print("\n", .{});

                const pos = searchPos(key, ptr.?.keys[0..ptr.?.n]);
                if (pos < ptr.?.n and key == ptr.?.keys[pos]) {
                    print("Key {} found\n", .{key});
                    return true;
                }
                ptr = ptr.?.children[pos];
            }

            print("Key {} is not available\n", .{key});
            return false;
        }

        // ==========================================
        // Traversal ('inorder')
        // ==========================================

        pub fn inOrder(self: *const Self) void {
            if (self.root) |r| {
                self.inOrderNode(r);
            }
            print("\n", .{});
        }

        fn inOrderNode(self: *const Self, ptr: *const Node) void {
            var i: usize = 0;
            while (i < ptr.n) : (i += 1) {
                if (ptr.children[i]) |child| {
                    self.inOrderNode(child);
                }
                print("{} ", .{ptr.keys[i]});
            }
            if (ptr.children[i]) |child| {
                self.inOrderNode(child);
            }
        }

        pub fn toOwnedSlice(self: *const Self, allocator: std.mem.Allocator) ![]T {
            var list = std.array_list.Managed(T).init(allocator);
            errdefer list.deinit(); // Ensure cleanup if an error occurs during collection

            if (self.root) |r| {
                try self.inOrderCollect(r, &list);
            }

            return list.toOwnedSlice();
        }

        /// Helper function to recursively collect keys into an ArrayList
        fn inOrderCollect(self: *const Self, ptr: *const Node, list: *std.array_list.Managed(T)) !void {
            var i: usize = 0;
            while (i < ptr.n) : (i += 1) {
                if (ptr.children[i]) |child| {
                    try self.inOrderCollect(child, list);
                }
                // Instead of print, we append to the list
                try list.append(ptr.keys[i]);
            }
            // Handle the last child pointer (ptr.children[ptr.n])
            if (ptr.children[i]) |child| {
                try self.inOrderCollect(child, list);
            }
        }

        // ==========================================
        // Statistics (Mapped from C helpers)
        // ==========================================

        pub fn totalKeys(self: *const Self) usize {
            return self.countNode(self.root);
        }

        fn countNode(self: *const Self, ptr: ?*const Node) usize {
            if (ptr == null) return 0;
            var c = ptr.?.n;
            for (0..ptr.?.n + 1) |i| {
                c += self.countNode(ptr.?.children[i]);
            }
            return c;
        }

        pub fn getMin(self: *const Self) ?T {
            if (self.root == null) return null;
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[0].?;
            }
            return ptr.keys[0];
        }

        pub fn getMax(self: *const Self) ?T {
            if (self.root == null) return null;
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[ptr.n].?;
            }
            return ptr.keys[ptr.n - 1];
        }

        pub fn height(self: *const Self) usize {
            if (self.root == null) return 0;
            return self.nodeHeight(self.root.?) - 1;
        }

        fn nodeHeight(self: *const Self, ptr: *const Node) usize {
            if (ptr.leaf) return 1;

            var max_h: usize = 0;
            for (0..ptr.n + 1) |i| {
                if (ptr.children[i]) |child| {
                    const h = self.nodeHeight(child);
                    if (h > max_h) max_h = h;
                }
            }
            return max_h + 1;
        }

        // ==========================================
        // Formatting (std.fmt)
        // ==========================================

        pub fn format(
            self: Self,
            writer: anytype,
        ) !void {
            if (self.root) |r| {
                try self.formatNode(r, 0, writer);
            } else {
                try writer.writeAll("(Empty)");
            }
        }

        fn formatNode(self: *const Self, node: *const Node, depth: usize, writer: anytype) !void {
            // Indent
            var i: usize = 0;
            while (i < depth) : (i += 1) {
                try writer.writeAll("  ");
            }

            // Print Keys
            try writer.print("[", .{});
            for (0..node.n) |k| {
                if (k > 0) try writer.writeAll(" ");
                try writer.print("{}", .{node.keys[k]});
            }
            try writer.print("] (L={})\n", .{node.leaf});

            // Recurse Children
            if (!node.leaf) {
                for (0..node.n + 1) |c| {
                    if (node.children[c]) |child| {
                        try self.formatNode(child, depth + 1, writer);
                    } else {
                        // Optional: Print null slots
                        var j: usize = 0;
                        while (j < depth + 1) : (j += 1) {
                            try writer.writeAll("  ");
                        }
                        try writer.writeAll("null\n");
                    }
                }
            }
        }
    };
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    var tree = BTree(i32, 3).init(allocator);
    defer tree.deinit();

    const vals = [_]i32{ 10, 20, 30, 40, 50, 60, 70 };
    for (vals) |v| try tree.insert(v);

    // 1. Use the new Format
    print("Tree Structure:\n{f}\n", .{tree});

    // 2. Search
    _ = tree.search(6);

    // 3. In-order Traversal
    print("In-order: ", .{});
    tree.inOrder();

    // 4. Stats
    print("Total Keys: {}\n", .{tree.totalKeys()});
    print("Min: {}, Max: {}\n", .{ tree.getMin().?, tree.getMax().? });
    print("Height: {}\n", .{tree.height()});

    // 5. Delete
    try tree.delete(20);
    print("\nAfter deleting 6:\n{f}\n", .{tree});
}
