const std = @import("std");

const Quote = struct {
    _id: []const u8,
    content: []const u8,
    author: []const u8,
    tags: []const []const u8,
    authorId: []const u8,
    authorSlug: []const u8,
    length: u32,
};

pub fn main() !void {
    var arena_state = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const args = try std.process.argsAlloc(arena);

    if (args.len != 3) fatal("incorrect number of arguments", .{});

    const input_file_path = args[1];
    const output_file_path = args[2];

    var buf: [131072]u8 = undefined;

    const input_file = try std.fs.cwd().openFile(input_file_path, .{});
    defer input_file.close();
    var fileReader = input_file.reader(&buf);
    const reader = &fileReader.interface;

    var jsonReader = std.json.Reader.init(arena, reader);
    const jsonVals = try std.json.parseFromTokenSourceLeaky([]const Quote, arena, &jsonReader, .{});

    var output_file = std.fs.cwd().createFile(output_file_path, .{}) catch |err| {
        fatal("unable to open '{s}': {s}", .{ output_file_path, @errorName(err) });
    };
    defer output_file.close();
    var fileWriter = output_file.writer(&buf);
    const writer = &fileWriter.interface;

    try std.zon.stringify.serialize(jsonVals, .{ .whitespace = false }, writer);
    try writer.flush();

    return std.process.cleanExit();
}

fn fatal(comptime format: []const u8, args: anytype) noreturn {
    std.debug.print(format, args);
    std.process.exit(1);
}
