// SPDX-FileCopyrightText: 2026 DINX Contributors
// SPDX-License-Identifier: Apache-2.0
// Keep Files' existing headless decoder without shipping the video player UI.
const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const args = init.minimal.args.vector;
    if (args.len != 3 or !std.mem.eql(u8, std.mem.span(args[1]), "--thumbnail")) {
        return error.InvalidArguments;
    }
    try @import("video/thumbnail.zig").run(std.mem.span(args[2]));
}
