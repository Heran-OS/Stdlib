//! ARM intrinsics and optimizations module
const std = @import("std");

/// NEON SIMD intrinsics
pub const neon = struct {
    pub const NeonOps = @import("neon.zig").NeonOps;
};

/// SVE (Scalable Vector Extension) intrinsics
pub const sve = struct {
    pub const SveOps = @import("sve.zig").SveOps;
};

/// Memory and cache operations
pub const memory = struct {
    pub const MemoryBarrier = @import("memory.zig").MemoryBarrier;
    pub const CacheControl = @import("cache.zig").CacheControl;
};

/// CRC32 hardware acceleration
pub const crc32 = struct {
    pub const Crc32 = @import("crc32.zig").Crc32;
};

/// SIMD-optimized operations
pub const simd = struct {
    pub const SimdString = @import("simd_string.zig").SimdString;
    pub const SimdMemory = @import("simd_memory.zig").SimdMemory;
};

/// Atomic operations
pub const atomic = struct {
    pub const AtomicOps = @import("atomic.zig").AtomicOps;
};
