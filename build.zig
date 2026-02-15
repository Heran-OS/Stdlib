const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // -------------------------
    // Public library module: @import("Stdlib")
    // -------------------------
    const stdlib_mod = b.addModule("Stdlib", .{
        .root_source_file = b.path("src/root.zig"),
    });

    // -------------------------
    // Executable
    // -------------------------
    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Make library visible in main
    exe_mod.addImport("Stdlib", stdlib_mod);

    const exe = b.addExecutable(.{
        .name = "stdlib-test",
        .root_module = exe_mod,
    });

    b.installArtifact(exe);

    // Run command for executable
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    const run_step = b.step("run", "Run stdlib test executable");
    run_step.dependOn(&run_cmd.step);

    // -------------------------
    // Tests
    // -------------------------

    const lib_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/test_all.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    lib_tests.root_module.addImport("Stdlib", stdlib_mod);

    const run_lib_tests = b.addRunArtifact(lib_tests);
    const test_step = b.step("test", "Run all tests");
    test_step.dependOn(&run_lib_tests.step);
}
