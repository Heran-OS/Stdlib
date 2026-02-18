/// Generic comparison function that handles various types
pub fn lessThan(comptime T: type, a: T, b: T) bool {
    return switch (@typeInfo(T)) {
        // All integer types (signed, unsigned, C ints, usize, etc.)
        .int => a < b,

        // Floating-point types
        .float => a < b,

        // Booleans: false < true
        .bool => @intFromBool(a) < @intFromBool(b),

        // Enums: compare by tag value
        .@"enum" => @intFromEnum(a) < @intFromEnum(b),

        else => blk: {
            // User-defined comparison methods
            if (@hasDecl(T, "compare")) {
                break :blk a.compare(b) == .lt;
            }
            if (@hasDecl(T, "cmp")) {
                break :blk a.cmp(b) == .lt;
            }

            @compileError("Type " ++ @typeName(T) ++
                " is not supported. Use primitive, enum, or implement compare/cmp.");
        },
    };
}

pub fn greaterThan(comptime T: type, a: T, b: T) bool {
    return switch (@typeInfo(T)) {
        // All integer types (signed, unsigned, C ints, usize, etc.)
        .int => a > b,

        // Floating-point types
        .float => a > b,

        // Booleans: false < true
        .bool => @intFromBool(a) > @intFromBool(b),

        // Enums: compare by tag value
        .@"enum" => @intFromEnum(a) > @intFromEnum(b),

        else => blk: {
            // User-defined comparison methods
            if (@hasDecl(T, "compare")) {
                break :blk a.compare(b) == .gt;
            }
            if (@hasDecl(T, "cmp")) {
                break :blk a.cmp(b) == .gt;
            }

            @compileError("Type " ++ @typeName(T) ++
                " is not supported. Use primitive, enum, or implement compare/cmp.");
        },
    };
}

pub fn gEqual(comptime T: type, a: T, b: T) bool {
    return switch (@typeInfo(T)) {
        // All integer types (signed, unsigned, C ints, usize, etc.)
        .int => a == b,

        // Floating-point types
        .float => a == b,

        // Booleans: false < true
        .bool => @intFromBool(a) == @intFromBool(b),

        // Enums: compare by tag value
        .@"enum" => @intFromEnum(a) == @intFromEnum(b),

        else => blk: {
            // User-defined comparison methods
            if (@hasDecl(T, "compare")) {
                break :blk a.compare(b) == .eq;
            }
            if (@hasDecl(T, "cmp")) {
                break :blk a.cmp(b) == .eq;
            }

            @compileError("Type " ++ @typeName(T) ++
                " is not supported. Use primitive, enum, or implement compare/cmp.");
        },
    };
}

pub fn gPrint(comptime T: type, item: T, writer: anytype) !void {
    return switch (@typeInfo(T)) {
        // All integer types (signed, unsigned, C ints, usize, etc.)
        .int => writer.print("{d}", .{item}),

        // Floating-point types
        .float => writer.print("{any}", .{item}),

        // Booleans: false , true
        .bool => writer.print("{}", .{item}),

        // Enums: tag value
        .@"enum" => writer.print("{}", .{@intFromEnum(item)}),

        else => blk: {
            // User-defined comparison methods
            if (@hasDecl(T, "format")) {
                break :blk writer.print("{f}", .{item});
            }

            @compileError("Type " ++ @typeName(T) ++
                " is not supported. Use primitive, enum, or implement compare/cmp.");
        },
    };
}
