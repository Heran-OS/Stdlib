//! Stdlib - Extended Standard Library for HeranOS
//!
//! This module provides extended data structures, async primitives,
//! crypto utilities, and ARM-specific intrinsics for HeranOS development.

const std = @import("std");

/// Advanced data structures
pub const collections = @import("collections/collections.zig");

/// Async primitives
pub const async_lib = @import("async/async.zig");

/// Cryptographic utilities
pub const crypto = @import("crypto/crypto.zig");

/// ARM intrinsics and optimizations
pub const arm_intrinsics = @import("arm-intrinsics/arm.zig");

pub const generic = @import("utils/generic_functions.zig");

/// Library version
pub const version = "0.1.0";
