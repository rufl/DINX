// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    module.linkSystemLibrary("gio-2.0", .{});
    module.linkSystemLibrary("gobject-2.0", .{});
    module.linkSystemLibrary("glib-2.0", .{});
    const exe = b.addExecutable(.{ .name = "redbeanctl", .root_module = module });
    b.installArtifact(exe);

    const run_step = b.step("run", "Run Redbean backend");
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.addPassthruArgs();
    run_step.dependOn(&run_cmd.step);
}
