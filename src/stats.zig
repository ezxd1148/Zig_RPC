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

    // step 1 read old data first
    const file_data = try std.Io.Dir.cwd().readFileAlloc(io, "player_stats.json", allocator, .limited(1024 * 1024));
    defer allocator.free(file_data);

    // step 2 parse the file data to []User first
    const parsed = try std.json.parseFromSlice([]User, allocator, file_data, .{});
    defer parsed.deinit();

    // step 3 make new slice
    const users = try allocator.alloc(User, parsed.value.len + 1); //literally just after the parsed value cursor pos
    defer allocator.free(users);

    @memcpy(users[0..parsed.value.len], parsed.value);
    users[parsed.value.len] = user_data;

    const file = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
    defer file.close(io);

    var write_buffer: [4096]u8 = undefined;
    var writer = file.writer(io, &write_buffer);

    try std.json.Stringify.value(users, .{ .whitespace = .indent_2 }, &writer.interface);
    try writer.interface.flush();
}

pub fn reset_stats(io: std.Io) !void {
    const file = try std.Io.Dir.cwd().openFile(io, "player_stats.json", .{ .mode = .read_write });
    defer file.close(io);

    var buffer: [4096]u8 = undefined;

    var writer = file.writer(io, &buffer);

    _ = try writer.interface.writeAll("[]");
    try writer.flush();
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    const test_user = User.init("Jabulani", .paper, .tie);

    // _ = allocator;
    // try reset_stats(io);

    try save_stats(test_user, allocator, io);
}
