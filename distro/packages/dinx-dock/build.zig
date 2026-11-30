const std = @import("std");
const qt6 = @import("libqt6zig");

pub fn build(b: *std.Build) !void {
    const optimize = b.standardOptimizeOption(.{});
    const target = b.standardTargetOptions(.{});
    const empty_paths: []const []const u8 = &.{};
    const qt6zig = b.dependency("libqt6zig", .{ .target = target, .optimize = optimize, .@"extra-paths" = empty_paths });

    const exe = b.addExecutable(.{
        .name = "dinx-dock",
        .root_module = b.createModule(.{ .root_source_file = b.path("src/main.zig"), .target = target, .optimize = optimize, .link_libc = true }),
    });
    exe.root_module.addImport("libqt6zig", qt6zig.module("libqt6zig"));
    exe.root_module.linkSystemLibrary("LayerShellQtInterface", .{});

    const wrapper_libs: []const []const u8 = &.{
        "qapplication", "qwidget", "qicon", "qpushbutton", "qboxlayout", "qabstractbutton", "qprocess", "qtimer", "qmenu", "qaction", "shell", "window",
    };
    for (wrapper_libs) |lib| exe.root_module.linkLibrary(qt6zig.artifact(lib));

    try qt6.configureQtExeRootModule(b, exe, .{
        .extra_paths = empty_paths,
        .macos_libraries = empty_paths,
        .win_libs = empty_paths,
        .win_qt_dir = "",
        .win_root = "",
        .win_steps = &.{},
    });
    b.installArtifact(exe);

    const run_step = b.step("run", "Run DINX Dock");
    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);
    run_cmd.addPassthruArgs();
}