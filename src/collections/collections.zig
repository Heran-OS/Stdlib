//! Stdlib Collection Module
const std = @import("std");

/// Lock-free queue implementations
pub const lock_free = struct {
    pub const MpmcQueue = @import("mpmc_queue.zig").MpmcQueue;
    pub const SpmcQueue = @import("spmc_queue.zig").SpmcQueue;
};

/// Tree structures
pub const trees = struct {
    pub const SkipList = @import("skip_list.zig").SkipList;
    pub const BTree = @import("btree.zig").BTree;
    pub const BPlusTree = @import("b+tree.zig").B_plusTree;
    pub const RadixTree = @import("radix_tree.zig").RadixTree;
    pub const RedBlackTree = @import("red_black_tree.zig").RedBlackTree;
};

/// Hash-based structures
pub const hash = struct {
    pub const HashMap = @import("hash_map.zig").HashMap;
};

/// Buffer structures
pub const buffers = struct {
    pub const CircularBuffer = @import("circular_buffer.zig").CircularBuffer;
};

/// Linear structures
pub const linear = struct {
    pub const LinkedList = @import("linked_list.zig").LinkedList;
};
