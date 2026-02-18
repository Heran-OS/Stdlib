const std = @import("std");
const Allocator = std.mem.Allocator;
const Generic = @import("../root.zig").generic;

pub fn LinkedList(comptime T: type) type {
    return struct {
        const Self = @This();
        head: ?*Node,
        tail: ?*Node,
        count: usize,
        allocator: Allocator,

        pub const Node = struct {
            next: ?*Node,
            prev: ?*Node,
            value: T,
        };

        pub fn init(allocator: Allocator) Self {
            return .{
                .head = null,
                .tail = null,
                .count = 0,
                .allocator = allocator,
            };
        }

        pub fn deinit(self: *Self) void {
            var current = self.head;
            while (current) |cur| {
                current = cur.next;
                self.allocator.destroy(cur);
            }
            self.head = undefined;
            self.tail = undefined;
        }

        pub fn addLast(self: *Self, value: T) !void {
            const node = try self.allocator.create(Node);
            node.* = .{
                .next = null,
                .prev = self.tail,
                .value = value,
            };

            if (self.tail) |t| {
                t.next = node;
            }
            self.tail = node;
            if (self.head == null) {
                self.head = node;
            }

            self.count += 1;
        }

        pub fn addFirst(self: *Self, value: T) !void {
            const node = try self.allocator.create(Node);
            node.* = .{
                .next = self.head,
                .prev = null,
                .value = value,
            };

            if (self.head) |h| {
                h.prev = node;
            } else {
                self.tail = node;
            }

            self.head = node;
            self.count += 1;
        }

        pub fn find(self: *Self, value: T) ?*Node {
            var front = self.head;
            var back = self.tail;

            while (front != null and back != null) {
                if (front.? == back.? and !std.meta.eql(front.?.value, value))
                    break; // searched all elements

                if (std.meta.eql(front.?.value, value))
                    return front.?;

                if (std.meta.eql(back.?.value, value))
                    return back.?;

                // move pointers inward
                front = front.?.next;
                back = back.?.prev;
            }
            return null;
        }

        pub fn addAfter(self: *Self, after: T, value: T) !bool {
            const find_node = self.find(after);
            if (find_node) |n| {
                const node = try self.allocator.create(Node);
                node.* = .{
                    .next = n.next,
                    .prev = n,
                    .value = value,
                };
                if (n.next) |next_node| {
                    next_node.prev = node;
                } else {
                    self.tail = node;
                }
                n.next = node;
                self.count += 1;
                return true;
            }
            return false;
        }

        pub fn remove(self: *Self, value: T) bool {
            const find_node = self.find(value);
            if (find_node == null) return false;
            const n = find_node.?;

            if (n.prev) |prev| {
                prev.next = n.next;
            } else {
                self.head = n.next;
            }

            if (n.next) |next| {
                next.prev = n.prev;
            } else {
                self.tail = n.prev;
            }

            self.allocator.destroy(n);
            self.count -= 1;
            return true;
        }

        /// Remove the first element (head)
        pub fn removeFirst(self: *Self) ?T {
            if (self.head) |h| {
                const value = h.value;
                self.head = h.next;

                if (self.head) |new_head| {
                    new_head.prev = null;
                } else {
                    // list became empty
                    self.tail = null;
                }

                self.allocator.destroy(h);
                self.count -= 1;
                return value;
            }
            return null;
        }

        /// Remove the last element (tail)
        pub fn removeLast(self: *Self) ?T {
            if (self.tail) |t| {
                const value = t.value;
                self.tail = t.prev;

                if (self.tail) |new_tail| {
                    new_tail.next = null;
                } else {
                    // list became empty
                    self.head = null;
                }

                self.allocator.destroy(t);
                self.count -= 1;
                return value;
            }
            return null;
        }

        pub fn removeAll(self: *Self) void {
            var current = self.head;
            while (current) |c| {
                current = c.next;
                self.allocator.destroy(c);
            }
            self.head = null;
            self.tail = null;
            self.count = 0;
        }

        pub fn toOwnedSlice(self: *Self) ![]T {
            const result: []T = try self.allocator.alloc(T, self.count);
            if (self.count > 0) {
                var current = self.head;
                var count: usize = 0;
                while (current) |c| {
                    current = c.next;
                    result[count] = c.value;
                    count += 1;
                }
            }
            return result;
        }

        pub fn format(
            self: Self,
            writer: anytype,
        ) !void {
            var current = self.head;
            while (current) |c| {
                try Generic.gPrint(T, c.value, writer);
                current = c.next;
                if (current) |cur| {
                    if (cur.next) |next| {
                        if (self.tail) |tail| {
                            if (next != tail) {
                                try writer.print(" -> ", .{});
                            }
                        }
                    }
                }
            }
            try writer.print("\n", .{});
        }
    };
}
