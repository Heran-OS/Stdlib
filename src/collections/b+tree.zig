const std = @import("std");
const print = std.debug.print;
const Generic = @import("../root.zig").generic;

pub fn B_plusTree(comptime T: type, comptime Order: usize) type {
    comptime {
        if (Order < 3) @compileError("B-Tree Order must be at least 3");
    }

    return struct {
        const Self = @This();
        const Allocator = std.mem.Allocator;

        const Node = struct {
            keys: [Order - 1]T,
            children: [Order]?*Node,
            next: ?*Node = null, // Used for leaf linking in B+ Tree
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
            // We rely on the tree structure (children pointers) to free everything.
            // The 'next' pointers are auxiliary for iteration.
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
                .next = null,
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
            while (pos < key_arr.len and Generic.greaterThan(T, key, key_arr[pos])) {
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

            if (ptr.?.leaf) {
                if (pos < n and Generic.gEqual(T, key, ptr.?.keys[pos])) {
                    return .Duplicate;
                }
            } else {
                const value = try self.ins(ptr.?.children[pos], key, upKey, newNode);
                if (value != .InsertIt) return value;

                if (n < Order - 1) {
                    var i: isize = @intCast(n);
                    while (i > @as(isize, @intCast(pos))) : (i -= 1) {
                        ptr.?.keys[@intCast(i)] = ptr.?.keys[@intCast(i - 1)];
                        ptr.?.children[@intCast(i + 1)] = ptr.?.children[@intCast(i)];
                    }
                    ptr.?.keys[@intCast(pos)] = upKey.*;
                    ptr.?.children[@intCast(pos + 1)] = newNode.*;
                    ptr.?.n += 1;
                    return .Success;
                }

                // INTERNAL NODE SPLIT
                var lastKey: T = undefined;
                var lastPtr: ?*Node = null;

                if (pos == Order - 1) {
                    lastKey = upKey.*;
                    lastPtr = newNode.*;
                } else {
                    lastKey = ptr.?.keys[Order - 2];
                    lastPtr = ptr.?.children[Order - 1];
                    var i: isize = @intCast(Order - 2);
                    while (i > @as(isize, @intCast(pos))) : (i -= 1) {
                        ptr.?.keys[@intCast(i)] = ptr.?.keys[@intCast(i - 1)];
                        ptr.?.children[@intCast(i + 1)] = ptr.?.children[@intCast(i)];
                    }
                    ptr.?.keys[@intCast(pos)] = upKey.*;
                    ptr.?.children[@intCast(pos + 1)] = newNode.*;
                }

                const splitPos = (Order - 1) / 2;
                upKey.* = ptr.?.keys[splitPos];

                const rightNode = try self.createNode(false);
                newNode.* = rightNode;

                ptr.?.n = splitPos;

                // Calculate based on the total temporary size (Order)
                // because we just inserted a new key effectively making it Order keys wide before split.
                // Right node gets keys from splitPos + 1 to Order - 1.
                rightNode.n = Order - splitPos - 1;

                rightNode.children[0] = ptr.?.children[splitPos + 1];

                var j: usize = 0;
                while (j < rightNode.n) : (j += 1) {
                    const src_idx = splitPos + 1 + j;
                    if (src_idx < Order - 1) {
                        rightNode.keys[j] = ptr.?.keys[src_idx];
                    } else {
                        rightNode.keys[j] = lastKey;
                    }

                    const child_src_idx = splitPos + 2 + j;
                    if (child_src_idx < Order) {
                        rightNode.children[j + 1] = ptr.?.children[child_src_idx];
                    } else {
                        rightNode.children[j + 1] = lastPtr;
                    }
                }

                return .InsertIt;
            }

            // LEAF NODE LOGIC
            if (pos < n and key == ptr.?.keys[pos]) return .Duplicate;

            if (n < Order - 1) {
                var i: isize = @intCast(n);
                while (i > @as(isize, @intCast(pos))) : (i -= 1) {
                    ptr.?.keys[@intCast(i)] = ptr.?.keys[@intCast(i - 1)];
                }
                ptr.?.keys[@intCast(pos)] = key;
                ptr.?.n += 1;
                return .Success;
            }

            // LEAF SPLIT
            const splitPos = Order / 2; // split point (right node starts here)
            const rightNode = try self.createNode(true);
            newNode.* = rightNode;

            rightNode.next = ptr.?.next;
            ptr.?.next = rightNode;

            // Temporary buffer holding all keys after insertion (size = Order)
            var temp: [Order]T = undefined;
            var ti: usize = 0;
            var i: usize = 0;
            while (i <= n) : (i += 1) {
                if (i == pos) {
                    temp[ti] = key;
                } else {
                    const src = if (i < pos) i else i - 1;
                    temp[ti] = ptr.?.keys[src];
                }
                ti += 1;
            }

            // Copy first half to left node
            for (0..splitPos) |j| {
                ptr.?.keys[j] = temp[j];
            }
            ptr.?.n = splitPos;

            // Copy second half to right node
            for (splitPos..Order) |j| {
                rightNode.keys[j - splitPos] = temp[j];
            }
            rightNode.n = Order - splitPos;

            // The key to be inserted into the parent is the first key of the right node
            upKey.* = rightNode.keys[0];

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
                        if (ur.n == 0) {
                            self.root = ur.children[0];
                            self.allocator.destroy(ur);
                        }
                    }
                },
                else => {},
            }
        }

        fn del(self: *Self, ptr: ?*Node, key: T) !KeyStatus {
            if (ptr == null) return .SearchFailure;

            const node = ptr.?;
            const n = node.n;
            const pos = searchPos(key, node.keys[0..n]);
            const min = (Order - 1) / 2;

            // =====================================
            // CASE 1: LEAF NODE
            // =====================================
            if (node.leaf) {
                if (pos >= n or !Generic.gEqual(T, key, node.keys[pos])) {
                    return .SearchFailure;
                }

                // Remove key
                for (pos + 1..n) |i| {
                    node.keys[i - 1] = node.keys[i];
                }

                node.n -= 1;

                // Root leaf
                if (node == self.root.?) {
                    return if (node.n > 0) .Success else .LessKeys;
                }

                // Normal leaf
                if (node.n >= min) return .Success;

                return .LessKeys;
            }

            // =====================================
            // CASE 2: INTERNAL NODE
            // =====================================

            // In B+ Tree: If key == keys[pos], go RIGHT
            const child_idx: usize =
                if (pos < n and Generic.gEqual(T, key, node.keys[pos]))
                    pos + 1
                else
                    pos;

            const status = try self.del(node.children[child_idx], key);

            // =====================================
            // ALWAYS update separator after delete
            // =====================================
            if (child_idx > 0) {
                const child = node.children[child_idx].?;

                if (child.n > 0) {
                    node.keys[child_idx - 1] = child.keys[0];
                }
            }

            // If child still OK → done
            if (status != .LessKeys) {
                return .Success;
            }

            // =====================================
            // UNDERFLOW HANDLING
            // =====================================

            // Try borrow from left
            if (child_idx > 0 and node.children[child_idx - 1].?.n > min) {
                if (node.children[child_idx].?.leaf) {
                    self.borrowFromLeftLeaf(node, child_idx);
                } else {
                    self.borrowFromLeftInternal(node, child_idx);
                }

                return .Success;
            }

            // Try borrow from right
            if (child_idx < n and node.children[child_idx + 1].?.n > min) {
                if (node.children[child_idx].?.leaf) {
                    self.borrowFromRightLeaf(node, child_idx);
                } else {
                    self.borrowFromRightInternal(node, child_idx);
                }

                return .Success;
            }

            // =====================================
            // MERGE
            // =====================================

            const pivot: usize =
                if (child_idx < n) child_idx else child_idx - 1;

            if (node.children[pivot].?.leaf) {
                _ = try self.mergeNodesLeaf(node, pivot);
            } else {
                _ = try self.mergeNodesInternal(node, pivot);
            }

            // =====================================
            // Check parent underflow
            // =====================================

            if (node == self.root.?) {
                return if (node.n > 0) .Success else .LessKeys;
            }

            if (node.n >= min) return .Success;

            return .LessKeys;
        }

        // Borrow Left for LEAF
        fn borrowFromLeftLeaf(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos - 1].?;

            // Shift child right
            var i: isize = @intCast(child.n);
            while (i > 0) : (i -= 1) {
                child.keys[@intCast(i)] = child.keys[@intCast(i - 1)];
            }

            // Move sibling's last key to child's first
            child.keys[0] = sibling.keys[sibling.n - 1];
            child.n += 1;
            sibling.n -= 1;

            // UPDATE PARENT KEY
            // Parent key at pos-1 separates these two. It must become the new min of child.
            parent.keys[pos - 1] = child.keys[0];
        }

        // Borrow Right for LEAF
        fn borrowFromRightLeaf(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos + 1].?;

            // Move sibling's first key to child's last
            child.keys[child.n] = sibling.keys[0];
            child.n += 1;

            // Shift sibling left
            for (0..sibling.n - 1) |i| {
                sibling.keys[i] = sibling.keys[i + 1];
            }
            sibling.n -= 1;

            // UPDATE PARENT KEY
            // Parent key at pos separates child and sibling. It must become the new min of sibling.
            parent.keys[pos] = sibling.keys[0];
        }

        // Merge for LEAF
        fn mergeNodesLeaf(self: *Self, parent: *Node, pos: usize) !KeyStatus {
            const left = parent.children[pos].?;
            const right = parent.children[pos + 1].?;
            const old_n = left.n;

            // B+ Tree Merge Logic:
            // Simply copy all keys from right to left.
            // The separator key in the parent is redundant (it's just a copy of right.keys[0]),
            // so we do NOT pull it down.

            for (0..right.n) |i| {
                left.keys[old_n + i] = right.keys[i];
            }

            // Update links
            left.n = old_n + right.n;
            left.next = right.next;

            // Free right node
            self.allocator.destroy(right);

            // Remove separator from parent
            // Since we discarded the separator key (it was a duplicate of right.keys[0]),
            // we just remove the entry from the parent.

            for (pos + 1..parent.n) |i| {
                parent.keys[i - 1] = parent.keys[i];
                parent.children[i] = parent.children[i + 1];
            }
            parent.children[parent.n] = null;
            parent.n -= 1;

            return .Success;
        }

        // Helper to handle underflow at internal node
        fn borrowFromLeftInternal(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos - 1].?;

            // Shift child right
            var i: isize = @intCast(child.n);
            while (i >= 0) : (i -= 1) {
                child.children[@intCast(i + 1)] = child.children[@intCast(i)];
                if (i > 0) child.keys[@intCast(i)] = child.keys[@intCast(i - 1)];
            }

            // Bring down parent key
            child.keys[0] = parent.keys[pos - 1];

            // Move up sibling's max key
            parent.keys[pos - 1] = sibling.keys[sibling.n - 1];

            // Move sibling's last child
            child.children[0] = sibling.children[sibling.n];

            child.n += 1;
            sibling.n -= 1;
        }

        fn borrowFromRightInternal(self: *Self, parent: *Node, pos: usize) void {
            _ = self;
            const child = parent.children[pos].?;
            const sibling = parent.children[pos + 1].?;

            // Bring down parent key to child's end
            child.keys[child.n] = parent.keys[pos];

            // Move up sibling's min key
            parent.keys[pos] = sibling.keys[0];

            // Move sibling's first child to child's end
            child.children[child.n + 1] = sibling.children[0];

            // Shift sibling left
            for (0..sibling.n - 1) |i| {
                sibling.keys[i] = sibling.keys[i + 1];
            }
            for (0..sibling.n) |i| {
                sibling.children[i] = sibling.children[i + 1];
            }

            child.n += 1;
            sibling.n -= 1;
        }

        fn mergeNodesInternal(self: *Self, parent: *Node, pos: usize) !KeyStatus {
            const left = parent.children[pos].?;
            const right = parent.children[pos + 1].?;

            // Pull down parent key
            left.keys[left.n] = parent.keys[pos];

            // Copy right keys/children
            for (0..right.n) |i| {
                left.keys[left.n + 1 + i] = right.keys[i];
                left.children[left.n + 1 + i] = right.children[i];
            }
            left.children[left.n + 1 + right.n] = right.children[right.n];

            left.n += 1 + right.n;

            self.allocator.destroy(right);

            // Remove key from parent
            for (pos + 1..parent.n) |i| {
                parent.keys[i - 1] = parent.keys[i];
                parent.children[i] = parent.children[i + 1];
            }
            parent.children[parent.n] = null;
            parent.n -= 1;

            return .Success;
        }

        // ==========================================
        // Search
        // ==========================================

        pub fn search(self: *Self, key: T) bool {
            if (self.root == null) return false;
            var ptr = self.root.?;

            // B+ Tree: Always traverse to leaf
            while (!ptr.leaf) {
                const pos = searchPos(key, ptr.keys[0..ptr.n]);

                // B+ Tree FIX: If key matches the separator, go to the Right child
                var child_idx = pos;
                if (pos < ptr.n and Generic.gEqual(T, key, ptr.keys[pos])) {
                    child_idx = pos + 1;
                }

                ptr = ptr.children[child_idx].?;
            }

            // Now ptr is a leaf
            const pos = searchPos(key, ptr.keys[0..ptr.n]);
            if (pos < ptr.n and Generic.gEqual(T, key, ptr.keys[pos])) {
                return true;
            }
            return false;
        }
        // ==========================================
        // Traversal
        // ==========================================

        pub fn inOrder(self: *const Self) void {
            if (self.root == null) return;

            // B+ Tree Optimization: Start at leftmost leaf and follow `next` pointers
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[0].?;
            }

            while (true) {
                for (0..ptr.n) |i| {
                    print("{} ", .{ptr.keys[i]});
                }
                if (ptr.next == null) break;
                ptr = ptr.next.?;
            }
            print("\n", .{});
        }

        // Recursive InOrder (for internal debugging/tree structure)
        fn inOrderNode(self: *const Self, ptr: *const Node) void {
            var i: usize = 0;
            if (!ptr.leaf) {
                while (i < ptr.n) : (i += 1) {
                    self.inOrderNode(ptr.children[i].?);
                    print("{} ", .{ptr.keys[i]});
                }
                self.inOrderNode(ptr.children[i].?);
            } else {
                while (i < ptr.n) : (i += 1) {
                    print("{} ", .{ptr.keys[i]});
                }
            }
        }

        pub fn toOwnedSlice(self: *const Self, allocator: std.mem.Allocator) ![]T {
            var list = std.array_list.Managed(T).init(allocator);
            errdefer list.deinit();

            if (self.root) |r| {
                var ptr = r;
                while (!ptr.leaf) {
                    ptr = ptr.children[0].?;
                }

                while (true) {
                    try list.appendSlice(ptr.keys[0..ptr.n]);
                    if (ptr.next == null) break;
                    ptr = ptr.next.?;
                }
            }

            return list.toOwnedSlice();
        }

        // ==========================================
        // Statistics
        // ==========================================

        pub fn totalKeys(self: *const Self) usize {
            if (self.root == null) return 0;

            // FIX: Go all the way down to the left-most leaf
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[0].?; // Follow the leftmost child
            }

            // Now 'ptr' is guaranteed to be a leaf.
            var count: usize = 0;
            while (true) {
                count += ptr.n;
                if (ptr.next == null) break;
                ptr = ptr.next.?;
            }
            return count;
        }

        pub fn getMin(self: *const Self) ?T {
            if (self.root == null) return null;
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[0].?;
            }
            if (ptr.n == 0) return null;
            return ptr.keys[0];
        }

        pub fn getMax(self: *const Self) ?T {
            if (self.root == null) return null;
            var ptr = self.root.?;
            while (!ptr.leaf) {
                ptr = ptr.children[ptr.n].?;
            }
            if (ptr.n == 0) return null;
            return ptr.keys[ptr.n - 1];
        }

        pub fn getPredecessor(self: *const Self, node: *Node, idx: i32) T {
            _ = self;
            var curr = node.children[idx];
            while (!curr.leaf) {
                curr = curr.children[curr.n];
            }
            return curr.keys[curr.n - 1];
        }

        pub fn height(self: *const Self) usize {
            if (self.root == null) return 0;
            return self.nodeHeight(self.root.?) - 1;
        }

        fn nodeHeight(self: *const Self, ptr: *const Node) usize {
            if (ptr.leaf) return 1;
            return self.nodeHeight(ptr.children[0].?) + 1;
        }

        // ==========================================
        // Formatting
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
            var i: usize = 0;
            while (i < depth) : (i += 1) {
                try writer.writeAll("  ");
            }

            try writer.print("[", .{});
            for (0..node.n) |k| {
                if (k > 0) try writer.writeAll(" ");
                try Generic.gPrint(@TypeOf(node.keys[k]), node.keys[k], writer);
            }
            try writer.print("] (L={})\n", .{node.leaf});

            if (!node.leaf) {
                for (0..node.n + 1) |c| {
                    if (node.children[c]) |child| {
                        try self.formatNode(child, depth + 1, writer);
                    } else {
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
