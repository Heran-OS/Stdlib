//! Cryptographic utilities module
const std = @import("std");

/// Hash functions
pub const hash = struct {
    pub const Sha256 = @import("sha256.zig").Sha256;
    pub const Sha512 = @import("sha512.zig").Sha512;
};

/// Encryption
pub const cipher = struct {
    pub const AesGcm = @import("aes_gcm.zig").AesGcm;
    pub const ChaCha20Poly1305 = @import("chacha20_poly1305.zig").ChaCha20Poly1305;
};

/// Password hashing
pub const kdf = struct {
    pub const Argon2 = @import("argon2.zig").Argon2;
};

/// Random number generation
pub const random = struct {
    pub const Csprng = @import("csprng.zig").Csprng;
};

/// Utility functions
pub const utils = struct {
    pub const secureCompare = @import("utils.zig").secureCompare;
};
