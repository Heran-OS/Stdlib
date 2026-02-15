# Stdlib 🦎

[![Language: Zig](https://img.shields.io/badge/language-Zig-f7a41d?logo=zig&logoColor=white)](https://ziglang.org)
[![Library: Standalone](https://img.shields.io/badge/library-standalone-orange?style=flat-square)](#)
[![OS: Heran-OS](https://img.shields.io/badge/OS-Heran-OS-6f42c1?style=flat-square)](https://github.com/Heran-OS)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Build Status](https://img.shields.io/badge/build-passing-brightgreen?style=flat-square&logo=github)](#)
[![Platform: ARM](https://img.shields.io/badge/platform-ARM-blue?style=flat-square&logo=arm)](#)

Extended Standard Library for [HeranOS](https://github.com/Heran-OS) - A specialized operating system for ARM CPUs combining cloud infrastructure, AI agent orchestration, and self-improving security through machine learning.

## Overview

`Stdlib` provides foundational utilities and data structures that extend Zig's standard library, specifically designed for kernel and system development in the Heran-OS ecosystem.

## Standalone Library

**This library is designed to be modular and independent.** Each module can be used separately in your own Zig projects without depending on the entire Heran-OS ecosystem:

```zig
// Use only what you need - no dependencies on Heran-OS!
const collections = @import("Stdlib").collections;
const crypto = @import("Stdlib").crypto;
const async_lib = @import("Stdlib").async_lib;

// Or import specific modules directly
const MpmcQueue = @import("Stdlib").collections.lock_free.MpmcQueue;
```

### Use Cases
- **Embedded systems** - Use ARM intrinsics and collections on bare metal
- **Application development** - Async primitives and crypto for userland apps
- **Kernel development** - Lock-free data structures and memory-safe utilities
- **Cross-platform** - Works on Linux, macOS, Windows, and bare metal

## Modules

### 📦 Collections
Advanced data structures optimized for kernel use:
- **Lock-free Queues** - MPMC/SPMC implementations
- **Tree Structures** - Skip lists, B-trees, Radix trees, Red-black trees
- **Hash Maps** - Custom allocator support
- **Circular Buffers** - I/O optimized

### ⚡ Async Primitives
Asynchronous programming utilities:
- **Futures/Promises** - Async coordination
- **Task Queues** - Work-stealing schedulers
- **Async I/O** - Non-blocking I/O abstractions
- **Coroutines/Fibers** - Lightweight concurrency
- **Event Loops** - Kernel-safe event handling

### 🔐 Crypto
Cryptographic utilities for secure operations:
- **Hash Functions** - SHA-256, SHA-512
- **Encryption** - AES-GCM, ChaCha20-Poly1305
- **KDF** - Argon2 password hashing
- **CSPRNG** - Cryptographically secure RNG
- **Secure Compare** - Constant-time comparison

### 🎯 ARM Intrinsics
ARM-specific optimizations:
- **NEON** - SIMD operations
- **SVE** - Scalable Vector Extension
- **Memory Barriers** - Cache coherency
- **CRC32** - Hardware acceleration
- **SIMD String/Memory** - Optimized operations

## Usage

Add to your `build.zig`:

```zig
const std = @import("std");

pub fn build(b: *std.Build) void {
    const stdlib_dep = b.dependency("Stdlib", .{});
    const stdlib_mod = stdlib_dep.module("Stdlib");
    
    exe.root_module.addImport("Stdlib", stdlib_mod);
}
```

Import in your code:

```zig
const Stdlib = @import("Stdlib");

// Use collections
const queue = Stdlib.collections.lock_free.MpmcQueue;

// Use crypto
const sha256 = Stdlib.crypto.hash.Sha256;

// Use ARM intrinsics
const neon = Stdlib.arm_intrinsics.neon;
```

## Building

```bash
# Build the library
zig build

# Run tests
zig build test

# Run example executable
zig build run

# Using Makefile
make build
make test
make run
```

## Project Structure

```
Stdlib/
├── src/
│   ├── root.zig              # Library entry point
│   ├── main.zig              # Test executable
│   ├── collections/          # Data structures
│   ├── async/                # Async primitives
│   ├── crypto/               # Cryptographic utilities
│   └── arm-intrinsics/       # ARM optimizations
├── tests/
│   └── test_all.zig          # Test suite
├── build.zig                 # Build configuration
├── makefile                  # Makefile for common tasks
└── README.md                 # This file
```

## Dependencies

This library is designed to work with:
- [kernel-core](https://github.com/Heran-OS/kernel-core) - Core kernel
- [kernel-scheduler](https://github.com/Heran-OS/kernel-scheduler) - CPU scheduler
- [kernel-mm](https://github.com/Heran-OS/kernel-mm) - Memory management
- [kernel-security](https://github.com/Heran-OS/kernel-security) - Security subsystem

**But can also be used standalone in any Zig project!**

## TODO / Roadmap

### Phase 1: Core Collections
- [ ] MPMC Lock-free Queue implementation
- [ ] SPMC Lock-free Queue implementation
- [ ] Circular Buffer with ring buffer optimizations
- [ ] Hash Map with custom allocator support
- [ ] Basic unit tests for all collections
- [ ] Benchmark suite for performance comparison

### Phase 2: Tree Structures
- [ ] B-Tree implementation for database/index operations
- [ ] Red-Black Tree for ordered maps/sets
- [ ] Radix Tree (compressed trie) for routing/prefix matching
- [ ] Skip List for concurrent ordered structures
- [ ] Memory-efficient node allocation

### Phase 3: Async Primitives
- [ ] Future/Promise implementation
- [ ] Task Queue with work-stealing
- [ ] Coroutine/Fiber primitives
- [ ] Event Loop with epoll/kqueue/IOCP backends
- [ ] Async I/O abstractions

### Phase 4: Cryptographic Utilities
- [ ] SHA-256 implementation (software + hardware accelerated)
- [ ] SHA-512 implementation
- [ ] AES-GCM authenticated encryption
- [ ] ChaCha20-Poly1305 stream cipher
- [ ] Argon2 password hashing (Argon2id)
- [ ] CSPRNG with OS entropy
- [ ] Constant-time comparison utilities

### Phase 5: ARM Optimizations
- [ ] NEON intrinsics wrapper
- [ ] SVE (Scalable Vector Extension) support
- [ ] Memory barrier operations
- [ ] Cache control instructions
- [ ] CRC32 hardware acceleration
- [ ] SIMD-optimized string operations
- [ ] SIMD-optimized memory operations
- [ ] Atomic operations for AArch64

### Phase 6: Integration & Polish
- [ ] Comprehensive documentation
- [ ] Full test coverage (>90%)
- [ ] Performance benchmarks vs std
- [ ] Cross-platform testing (Linux, macOS, Windows)
- [ ] Bare metal testing (QEMU ARM)
- [ ] Package manager integration (zig fetch)
- [ ] API stability guarantee

### Phase 7: Advanced Features
- [ ] Persistent data structures
- [ ] Concurrent hash maps
- [ ] Lock-free memory allocators
- [ ] GPU compute primitives (OpenCL/Vulkan)
- [ ] Post-quantum cryptography options
- [ ] Real-time extensions

## License

MIT License - See [LICENSE](LICENSE) for details.

## Contributing

Please read our [Contributing Guide](https://github.com/Heran-OS/community/blob/main/CONTRIBUTING.md) before submitting PRs.

---

Part of the [HeranOS](https://github.com/Heran-OS) organization
