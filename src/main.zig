const std = @import("std");
const builtin = @import("builtin");

const random = std.Random;

const terminal = @import("terminal.zig");
const config = @import("config.zig");

const Error = error{
    InvalidOperation,
};

const hand_sign = union(enum) {
    rock,
    paper,
    scissor,
};

pub fn main(init: std.process.Init) !void {
    const arena = init.arena;
    const allocator = arena.allocator();
    const io = init.io;

    const read_buffer = try allocator.alloc(u8, 4096);
    const write_buffer = try allocator.alloc(u8, 4096);

    var reader = std.Io.File.stdin().reader(io, read_buffer);
    var writer = std.Io.File.stdout().writer(io, write_buffer);

    var t = terminal.Terminal{
        .allocator = allocator,
        .reader = &reader.interface,
        .writer = &writer.interface,
    };

    try t.print("{s}\n", .{config.message}); //welcome message

    try t.print("> ", .{});
    const user_select = try t.input();

    if (user_select.len <= 0) {
        return Error.InvalidOperation;
    }

    switch (user_select[0]) {
        '1' => try rpc_init(&t),
        'q' => return,
        else => return Error.InvalidOperation,
    }
}

fn rpc_init(t: *terminal.Terminal) !hand_sign {
    try t.print("{s}\n", .{config.rpc_message});

    try t.print("> ", .{});
    const c = std.fmt.parseInt(u16, try t.input(), 10) catch |err| switch (err) {
        error.Overflow => {
            std.log.err("Overflow!: {}\n", .{err});
            return;
        },
        error.InvalidCharacter => {
            std.log.err("Invalid Character!: {}\n", .{err});
            return;
        },
    };

    // random rock paper scissors
    const user_sign: hand_sign = blk: {
        switch (c) {
            0 => break :blk .rock,
            1 => break :blk .paper,
            2 => break :blk .scissor,
            3 => return,
            else => return Error.InvalidOperation,
        }
    };

    return user_sign;
}

fn enemy_rpc() !hand_sign {
    const seed: u64 = undefined;
    const isaac64 = random.Isaac64.init(seed).random();

    const random_int = isaac64.int(u16);

    const enemy_sign: hand_sign = blk: {
        switch (random_int) {
            0 => break :blk .rock,
            1 => break :blk .paper,
            2 => break :blk .scissor,
            3 => return,
            else => return Error.InvalidOperation,
        }
    };

    return enemy_sign;
}
