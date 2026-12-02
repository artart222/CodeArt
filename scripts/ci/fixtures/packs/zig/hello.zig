const std = @import("std");

pub fn main() void {
    std.debug.print("hello from zig\n", .{});
}

test "adds" {
    try std.testing.expect(1 + 1 == 2);
}
