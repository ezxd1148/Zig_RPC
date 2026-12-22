const std = @import("std");
const random = std.Random;

const hand_sign = union(enum) {
    rock,
    paper,
    scissor,
};

const Error = error{
    InvalidOperation,
};

fn enemy_rpc() !?hand_sign {
    const seed: u64 = undefined;
    var isaac64 = random.Isaac64.init(seed);

    const random_int = isaac64.random().intRangeAtMost(u16, 0, 2);

    std.debug.print("{d}\n", .{random_int});

    const enemy_sign: hand_sign = blk: {
        switch (random_int) {
            0 => break :blk .rock,
            1 => break :blk .paper,
            2 => break :blk .scissor,
            3 => return null,
            else => return Error.InvalidOperation,
        }
    };

    return enemy_sign;
}

pub fn main(init: std.process.Init) !void {
    _ = init;

    const sign = try enemy_rpc();

    std.debug.print("{any}\n", .{sign});
}
