const std = @import("std");
const builtin = @import("builtin");

const random = std.Random;

const terminal = @import("terminal.zig");
const config = @import("config.zig");

const escape_code = "\x1b[2J\x1b[H";

const Error = error{
    InvalidOperation,
};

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

const outcome = union(enum) {
    win,
    lose,
    tie,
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

    // main game loop
    while (true) {
        try clear_terminal(&t);

        try t.print("{s}\n", .{config.message}); //welcome message
        try t.print("> ", .{});
        const user_select = try t.input();

        if (user_select.len <= 0) {
            return Error.InvalidOperation;
        }

        try clear_terminal(&t);

        const output = switch (user_select[0]) {
            '1' => game_flow(&t, io) catch |err| switch (err) {
                error.InvalidCharacter => {
                    try t.print("Please pick a valid option!\n", .{});
                    _ = try t.input();
                    continue;
                },
                else => {
                    continue;
                },
            },
            'q' => {
                try t.print("Bye bye!!\n", .{});
                break;
            },
            else => {
                try t.print("\nPlease pick a valid option!\n", .{});
                _ = try t.input();
                continue;
            },
        };

        switch (output) {
            .win => try t.print("You win!!\n", .{}),
            .lose => try t.print("You lose..\n", .{}),
            .tie => try t.print("Its a tie!\n", .{}),
        }

        _ = try t.input();
    }
}

fn clear_terminal(t: *terminal.Terminal) !void {
    try t.print("{s}\n", .{escape_code});
}

fn game_flow(t: *terminal.Terminal, io: std.Io) !outcome {
    try t.print("Game Start!\n", .{});
    try t.print("0. Rock\n" ++
        "1. Paper\n" ++
        "2. Scissors\n", .{});

    try t.print("> ", .{});
    const c = std.fmt.parseInt(u8, try t.input(), 10) catch |err| switch (err) {
        error.Overflow => {
            return err;
        },
        error.InvalidCharacter => {
            return err;
        },
    };

    const player = player_rpc(c) catch |err| switch (err) {
        Error.InvalidOperation => {
            std.log.err("Invalid Character! Enter a valid character.\n", .{});
            return err;
        },
    };
    const opponent = try opponent_rpc(io);

    if (std.meta.eql(player, opponent)) {
        return .tie;
    }
    if (std.meta.eql(player.beats(), opponent)) {
        return .win;
    } else {
        return .lose;
    }
}

fn player_rpc(c: u8) !hand_sign {
    // random rock paper scissors
    const user_sign: hand_sign = blk: {
        switch (c) {
            0 => break :blk .rock,
            1 => break :blk .paper,
            2 => break :blk .scissor,
            else => return Error.InvalidOperation,
        }
    };

    return user_sign;
}

fn opponent_rpc(io: std.Io) !hand_sign {
    const source: std.Random.IoSource = .{ .io = io };
    const rng = source.interface();

    const number = rng.intRangeAtMost(u8, 0, 2);

    const opponent_sign: hand_sign = @fromBackingInt(@intCast(number));

    return opponent_sign;
}
