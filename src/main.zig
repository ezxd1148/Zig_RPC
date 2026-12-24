const std = @import("std");
const builtin = @import("builtin");

const stats = @import("stats.zig");
const analyze = @import("analyze.zig");
const random = std.Random;

const terminal = @import("terminal.zig");
const config = @import("config.zig");

const escape_code = "\x1b[2J\x1b[H";

const Error = error{
    InvalidOperation,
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

    try clear_terminal(&t);

    try t.print("Enter Player Name: ", .{});
    const user_name = try allocator.dupe(u8, try t.input());

    // main game loop
    while (true) {
        try clear_terminal(&t);
        try t.print("{s}\n>", .{config.message});

        const user_select = try t.input();
        const choice: u8 = if (user_select.len > 0) user_select[0] else 0;

        switch (choice) {
            '1' => {}, //continue below
            '2' => {
                const read_user = try stats.read_stats(allocator, io);

                if (read_user.value.len <= 0) {
                    try t.print("No game history yet. Go play some rock, paper, scissors first.\n", .{});
                    _ = try t.input();
                    continue;
                }

                for (read_user.value) |value| {
                    try t.print("Name: {s}\n", .{value.user_name});
                    try t.print("Sign used: {any}\n", .{value.sign});
                    try t.print("Game outcome: {any}\n", .{value.status});
                    try t.print("\n", .{});
                }
                _ = try t.input();
                continue;
            },
            '3' => {
                analyze.analyze_stats(&t, allocator, io) catch |err| switch (err) {
                    error.FileEmpty => {
                        try t.print("No game history yet. Go play some rock, paper, scissors first.\n", .{});
                    },
                    else => {
                        std.log.err("Error has occured: {any}\n", .{err});
                    },
                };
                _ = try t.input();
                continue;
            },
            '4' => {
                try stats.reset_stats(io);
                try t.print("History cleared!\n", .{});
                _ = try t.input();
                continue;
            },
            'q' => {
                try t.print("Bye bye!\n", .{});
                break;
            },
            else => {
                try t.print("Invalid choice: pick 1-4 only\n", .{});
                _ = try t.input();
                continue;
            },
        }

        try clear_terminal(&t);
        try t.print("Game Start!\n0. Rock\n1. Paper\n2. Scissors\n ", .{});

        const c = std.fmt.parseInt(u8, try t.input(), 10) catch 255;
        const sign = player_rpc(c) catch {
            try t.print("Please pick a valid option!\n", .{});
            _ = try t.input();
            continue;
        };
        const output = try game_flow(sign, io);

        switch (output) {
            .win => try t.print("You win!!\n", .{}),
            .lose => try t.print("You lose..\n", .{}),
            .tie => try t.print("Its a tie!\n", .{}),
        }

        try t.print("Saving for {s}...\n", .{user_name});
        try stats.save_stats(stats.User.init(user_name, sign, output), allocator, io);

        _ = try t.input();
    }
}

fn clear_terminal(t: *terminal.Terminal) !void {
    try t.print("{s}\n", .{escape_code});
}

fn game_flow(sign: stats.hand_sign, io: std.Io) !stats.Outcome {
    const opponent = try opponent_rpc(io);

    if (std.meta.eql(sign, opponent)) {
        return .tie;
    }
    if (std.meta.eql(sign.beats(), opponent)) {
        return .win;
    } else {
        return .lose;
    }
}

fn player_rpc(c: u8) !stats.hand_sign {
    // random rock paper scissors
    const user_sign: stats.hand_sign = blk: {
        switch (c) {
            0 => break :blk .rock,
            1 => break :blk .paper,
            2 => break :blk .scissor,
            else => return Error.InvalidOperation,
        }
    };

    return user_sign;
}

fn opponent_rpc(io: std.Io) !stats.hand_sign {
    const source: std.Random.IoSource = .{ .io = io };
    const rng = source.interface();

    const number = rng.intRangeAtMost(u8, 0, 2);

    const opponent_sign: stats.hand_sign = @fromBackingInt(@intCast(number));

    return opponent_sign;
}
