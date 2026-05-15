const std = @import("std");
const Build = std.Build;

pub fn build(b: *Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{
        .preferred_optimize_mode = .ReleaseFast,
    });
    const name = "please2";

    const no_bin = b.option(bool, "no-bin", "Do not emit binaries") orelse false;

    // Global
    const fmt_step = b.step("fmt", "Format all zig code");
    const check_fmt_step = b.step("check-fmt", "Check formatting of all zig code");

    const fmt_paths = .{ "src", "build.zig", "build.zig.zon" };
    const fmt = b.addFmt(.{ .paths = &fmt_paths });
    fmt_step.dependOn(&fmt.step);

    const check_fmt = b.addFmt(.{ .paths = &fmt_paths, .check = true });
    check_fmt_step.dependOn(&check_fmt.step);

    // Dependencies
    const zeit = b.dependency("zeit", .{});
    const zeit_mod = zeit.module("zeit");

    // Quotes
    const quotes_tool = b.addExecutable(.{
        .name = "quotes",
        .root_module = b.createModule(.{
            .root_source_file = b.path("tools/quotes.zig"),
            .target = b.graph.host,
        }),
    });

    const quotes_tool_step = b.addRunArtifact(quotes_tool);
    quotes_tool_step.addFileArg(b.path("data/quotes.json"));
    const output = quotes_tool_step.addOutputFileArg("quotes.zon");

    // Build
    const exe_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "zeit", .module = zeit_mod },
            .{
                .name = "quotes",
                .module = b.createModule(.{
                    .root_source_file = output,
                }),
            },
        },
    });

    const exe = b.addExecutable(.{
        .name = name,
        .root_module = exe_mod,
    });
    if (no_bin) {
        b.getInstallStep().dependOn(&exe.step);
    } else {
        b.installArtifact(exe);
    }

    // Run
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());

    if (b.args) |args| run_cmd.addArgs(args);

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);
}
