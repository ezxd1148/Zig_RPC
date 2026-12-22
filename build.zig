const std = @import("std");

const targets = [_]std.Target.Query{
    .{ .cpu_arch = .x86_64, .os_tag = .linux, .abi = .gnu },
    .{ .cpu_arch = .aarch64, .os_tag = .linux, .abi = .gnu },
    .{ .cpu_arch = .x86_64, .os_tag = .windows, .abi = .gnu },
    .{ .cpu_arch = .aarch64, .os_tag = .windows, .abi = .gnu },
    .{ .cpu_arch = .x86_64, .os_tag = .macos },
    .{ .cpu_arch = .aarch64, .os_tag = .macos },
};

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    const user_target = b.option([]const u8, "target", "Build a specific target triple");

    for (targets) |query| {
        const resolved_target = b.resolveTargetQuery(query);
        const triple = query.zigTriple(b.allocator) catch @panic("OUT OF MEMORY");

        if (user_target) |filter| {
            if (!std.mem.eql(u8, filter, triple)) {
                continue;
            }
        }

        const root_mod = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = resolved_target,
            .optimize = optimize,
        });

        const exe_name = b.fmt("Zig_RPC-{s}-{s}", .{ @tagName(query.os_tag.?), @tagName(query.cpu_arch.?) });
        const exe = b.addExecutable(.{ .name = exe_name, .root_module = root_mod });

        const install_step = b.addInstallArtifact(exe, .{
            .dest_dir = .{
                .override = .{
                    .custom = triple,
                },
            },
        });

        b.getInstallStep().dependOn(&install_step.step);
    }
}
