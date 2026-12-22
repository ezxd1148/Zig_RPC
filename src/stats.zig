const std = @import("std");

const hand_sign = enum {
    rock,
    paper,
    scissor,

    pub fn beats(self: hand_sign) hand_sign {
        return switch (self) {
            .rock => .scissor,
            .paper => .rock,
            .scissor => .paper,
        };
    }
};

const Outcome = enum {
    win,
    lose,
    tie,
};

const User = struct {
    user_name: []const u8,
    sign: hand_sign,
    status: Outcome,

    pub fn init(name: []const u8, sign: hand_sign, outcome: Outcome) User {
        return .{ .user_name = name, .sign = sign, .status = outcome };
    }
};

pub fn save_stats(user_data: User, allocator: std.mem.Allocator, io: std.Io) !void {
    _ = allocator; //temp
    const file_data = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
    defer file_data.close(io);

    var write_buffer: [4096]u8 = undefined;
    var writer = file_data.writer(io, &write_buffer);

    try std.json.Stringify.value(user_data, .{ .whitespace = .indent_2 }, &writer.interface);
    try writer.interface.flush();
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const test_user = User.init("Jabulani", .paper, .tie);

    try save_stats(test_user, allocator, io);
}
