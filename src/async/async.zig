//! Async primitives module
const std = @import("std");

/// Future/Promise types
pub const futures = struct {
    pub const Future = @import("future.zig").Future;
    pub const Promise = @import("promise.zig").Promise;
};

/// Task management
pub const tasks = struct {
    pub const TaskQueue = @import("task_queue.zig").TaskQueue;
    pub const WorkStealingQueue = @import("work_stealing_queue.zig").WorkStealingQueue;
};

/// Async I/O
pub const io = struct {
    pub const AsyncIo = @import("async_io.zig").AsyncIo;
};

/// Coroutine/Fiber primitives
pub const fibers = struct {
    pub const Coroutine = @import("coroutine.zig").Coroutine;
    pub const Fiber = @import("fiber.zig").Fiber;
};

/// Event loops
pub const event_loops = struct {
    pub const EventLoop = @import("event_loop.zig").EventLoop;
};
