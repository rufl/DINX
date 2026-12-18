// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: MIT
const std = @import("std");
const builtin = @import("builtin");

pub fn build(b: *std.Build) void {
    var target = b.standardTargetOptions(.{});
    if (target.query.isNative() and builtin.target.os.tag == .linux) {
        target = b.resolveTargetQuery(.{ .cpu_model = .baseline });
        b.addSearchPrefix("/usr");
    }
    const optimize = b.standardOptimizeOption(.{});
    const strip = b.option(bool, "strip", "Strip debug and symbol sections") orelse false;

    const tree_sitter_translate = b.addTranslateC(.{
        .root_source_file = b.path("src/tree_sitter.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });
    tree_sitter_translate.addIncludePath(b.path("vendor/tree-sitter/lib/include"));
    const tree_sitter_c_mod = tree_sitter_translate.createModule();

    const compat_mod = b.createModule(.{
        .root_source_file = b.path("src/Compat.zig"),
        .target = target,
        .optimize = optimize,
    });

    const nocted_core_mod = b.createModule(.{
        .root_source_file = b.path("src/nocted/root.zig"),
        .target = target,
        .optimize = optimize,
        .strip = strip,
    });

    const release_mod = b.createModule(.{
        .root_source_file = b.path("src/release.zig"),
        .target = target,
        .optimize = optimize,
    });

    const tree_sitter_mod = b.createModule(.{
        .root_source_file = b.path("src/TreeSitter.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .strip = strip,
    });
    tree_sitter_mod.addImport("c", tree_sitter_c_mod);
    tree_sitter_mod.addIncludePath(b.path("vendor/tree-sitter/lib/include"));
    tree_sitter_mod.addIncludePath(b.path("vendor/tree-sitter/lib/src"));
    tree_sitter_mod.addIncludePath(b.path("vendor/tree-sitter-zig/src"));
    tree_sitter_mod.addCSourceFile(.{
        .file = b.path("vendor/tree-sitter/lib/src/lib.c"),
        .flags = &.{ "-std=c11", "-D_GNU_SOURCE" },
    });
    for ([_][]const u8{
        "vendor/tree-sitter-json/src/parser.c",
        "vendor/tree-sitter-c/src/parser.c",
        "vendor/tree-sitter-bash/src/parser.c",
        "vendor/tree-sitter-bash/src/scanner.c",
        "vendor/tree-sitter-markdown/tree-sitter-markdown/src/parser.c",
        "vendor/tree-sitter-markdown/tree-sitter-markdown/src/scanner.c",
        "vendor/tree-sitter-markdown/tree-sitter-markdown-inline/src/parser.c",
        "vendor/tree-sitter-markdown/tree-sitter-markdown-inline/src/scanner.c",
        "vendor/tree-sitter-zig/src/parser.c",
    }) |file| tree_sitter_mod.addCSourceFile(.{ .file = b.path(file), .flags = &.{"-std=c11"} });

    const nocted_mod = b.createModule(.{
        .root_source_file = b.path("src/nocted/main.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .strip = strip,
    });
    const nocted_runtime_options = b.addOptions();
    nocted_runtime_options.addOption(bool, "enable_smoke", false);
    nocted_mod.addOptions("build_options", nocted_runtime_options);
    nocted_mod.addImport("nocted_core", nocted_core_mod);
    nocted_mod.addImport("deetty_release", release_mod);
    nocted_mod.addImport("tree_sitter", tree_sitter_mod);
    nocted_mod.addImport("compat", compat_mod);
    nocted_mod.linkSystemLibrary("gtk+-3.0", .{ .use_pkg_config = .force });
    nocted_mod.linkSystemLibrary("gtksourceview-4", .{ .use_pkg_config = .force });

    const dintor_exe = b.addExecutable(.{
        .name = "dintor",
        .root_module = nocted_mod,
        .use_llvm = true,
    });
    b.installArtifact(dintor_exe);

    b.installFile("resources/com.deetty.NoctEd.desktop", "share/applications/org.dinx.Dintor.desktop");
    b.installFile("resources/com.deetty.NoctEd.metainfo.xml", "share/metainfo/org.dinx.Dintor.metainfo.xml");
    b.installFile("resources/com.deetty.NoctEd.svg", "share/icons/hicolor/scalable/apps/org.dinx.Dintor.svg");
    b.installFile("resources/nocted/language-specs/zig.lang", "share/dintor/language-specs/zig.lang");
    b.installFile("resources/nocted/language-specs/svelte.lang", "share/dintor/language-specs/svelte.lang");
    b.installFile("resources/nocted/language-specs/kof.lang", "share/dintor/language-specs/kof.lang");
    b.installFile("resources/nocted/language-specs/kof.tmLanguage.json", "share/dintor/language-specs/kof.tmLanguage.json");
    b.installFile("resources/nocted/styles/nocted-dark.xml", "share/dintor/styles/dintor-dark.xml");
    b.installFile("resources/nocted/styles/nocted-light.xml", "share/dintor/styles/dintor-light.xml");
    b.installFile("LICENSE", "share/licenses/dintor/LICENSE");
}
