const std = @import("std");
const stats = @import("stats.zig");

pub const user_statistics = struct {
    name: []const u8,
    outcome_list: []stats.Outcome,
    sign_list: []stats.hand_sign,
};
