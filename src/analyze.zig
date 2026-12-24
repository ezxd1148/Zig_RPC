const std = @import("std");
const stats = @import("stats.zig");
const terminal = @import("terminal.zig");

const Error = error{
    FileEmpty,
};

const user_stats = struct {
    wins: u32 = 0,
    losses: u32 = 0,
    ties: u32 = 0,
};

const Map = std.StringHashMap(user_stats);

fn record(allocator: std.mem.Allocator, map: *Map, user: stats.User) !void {
    const gop = try map.getOrPut(user.user_name);
    if (!gop.found_existing) {
        // if the user name is found then we put the name
        gop.key_ptr.* = allocator.dupe(u8, user.user_name) catch |err| {
            map.removeByPtr(gop.key_ptr);
            return err;
        };
        gop.value_ptr.* = .{}; // honestly this one is tricky
    }

    switch (user.status) {
        .win => gop.value_ptr.wins += 1,
        .lose => gop.value_ptr.losses += 1,
        .tie => gop.value_ptr.ties += 1,
    }
}

pub fn analyze_stats(t: *terminal.Terminal, allocator: std.mem.Allocator, io: std.Io) !void {
    var map = Map.init(allocator);
    defer {
        var keys = map.keyIterator();
        while (keys.next()) |key| allocator.free(key.*); //free verything inside map
        map.deinit();
    }

    const parsed = try stats.read_stats(allocator, io);
    defer parsed.deinit();

    if (parsed.value.len <= 0) {
        try t.print("No game history yet. Go play some rock, paper, scissors first.\n", .{});
        _ = try t.input();
        return error.FileEmpty;
    }

    for (parsed.value) |user| {
        try record(allocator, &map, user);
    }

    var it = map.iterator();
    while (it.next()) |entry| {
        const s = entry.value_ptr.*;
        const total = s.wins + s.losses + s.ties;
        const rate = @as(f64, @floatFromInt(s.wins)) / @as(f64, @floatFromInt(total)) * 100; // (wins / total game) * 100 = winrate

        try t.print("{s}: {d} Wins, {d} Losses, {d} Ties, win rate: {d:.1}%\n", .{ entry.key_ptr.*, s.wins, s.losses, s.ties, rate });
    }
}
