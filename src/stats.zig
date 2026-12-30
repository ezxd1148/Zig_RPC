const std = @import("std");

pub const hand_sign = enum {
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

pub const Outcome = enum {
    win,
    lose,
    tie,
};

pub const User = struct {
    user_name: []const u8,
    sign: hand_sign,
    status: Outcome,

    pub fn init(name: []const u8, sign: hand_sign, outcome: Outcome) User {
        return .{ .user_name = name, .sign = sign, .status = outcome };
    }
};

pub const max_file_size = 10 * 1024 * 1024;

pub fn save_stats(user_data: User, allocator: std.mem.Allocator, io: std.Io) !void {

    // step 1 read old data first
    const file_data = std.Io.Dir.cwd().readFileAlloc(io, "player_stats.json", allocator, .limited(max_file_size)) catch |err| blk: {
        if (err != error.FileNotFound) {
            return err;
        }

        const file = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
        defer file.close(io);

        try reset_stats(io);

        break :blk try std.Io.Dir.cwd().readFileAlloc(io, "player_stats.json", allocator, .limited(max_file_size));
    };
    defer allocator.free(file_data);

    // step 2 parse the file data to []User first
    const parsed = try std.json.parseFromSlice([]User, allocator, file_data, .{});
    defer parsed.deinit();

    // step 3 make new slice
    const users = try allocator.alloc(User, parsed.value.len + 1); //literally just after the parsed value cursor pos

    @memcpy(users[0..parsed.value.len], parsed.value);
    users[parsed.value.len] = user_data;

    const file = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
    defer file.close(io);

    var write_buffer: [4096]u8 = undefined;
    var writer = file.writer(io, &write_buffer);

    try std.json.Stringify.value(users, .{ .whitespace = .indent_2 }, &writer.interface);
    try writer.interface.flush();
}

pub fn read_stats(allocator: std.mem.Allocator, io: std.Io) !std.json.Parsed([]User) {
    // read data
    const file_data = std.Io.Dir.cwd().readFileAlloc(io, "player_stats.json", allocator, .limited(max_file_size)) catch |err| blk: {
        // if file is not present then create the file first

        if (err != error.FileNotFound) {
            return err;
        }

        const file = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
        defer file.close(io);

        try reset_stats(io);

        break :blk try std.Io.Dir.cwd().readFileAlloc(io, "player_stats.json", allocator, .limited(max_file_size));
    };
    defer allocator.free(file_data);

    return try std.json.parseFromSlice([]User, allocator, file_data, .{ .allocate = .alloc_always });
}

pub fn reset_stats(io: std.Io) !void {
    const file = try std.Io.Dir.cwd().createFile(io, "player_stats.json", .{});
    defer file.close(io);

    var buffer: [4096]u8 = undefined;

    var writer = file.writer(io, &buffer);

    _ = try writer.interface.writeAll("[]");
    try writer.flush();
}

fn main(init: std.process.Init) !void {
    // test

    const allocator = init.gpa;
    const io = init.io;

    // const test_user = User.init("Jabulani", .paper, .tie);

    // _ = allocator;
    // try reset_stats(io);

    // try save_stats(test_user, allocator, io);

    const n = try read_stats(allocator, io);
    defer n.deinit();

    std.debug.print("{s}\n", .{n.value[0].user_name});
}
