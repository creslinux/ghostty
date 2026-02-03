const std = @import("std");
const mem = std.mem;
const testing = std.testing;

pub const Color = struct {
    r: u8,
    g: u8,
    b: u8,
    a: u8,

    pub fn rgb(r: u8, g: u8, b: u8) Color {
        return .{ .r = r, .g = g, .b = b, .a = 255 };
    }

    pub fn rgba(r: u8, g: u8, b: u8, a: u8) Color {
        return .{ .r = r, .g = g, .b = b, .a = a };
    }

    pub fn toU32(self: Color) u32 {
        return @as(u32, self.r) << 24 |
            @as(u32, self.g) << 16 |
            @as(u32, self.b) << 8 |
            @as(u32, self.a);
    }

    pub fn fromU32(val: u32) Color {
        return .{
            .r = @truncate(val >> 24),
            .g = @truncate(val >> 16),
            .b = @truncate(val >> 8),
            .a = @truncate(val),
        };
    }

    pub fn lerp(self: Color, other: Color, t: f32) Color {
        const clamped = @max(0.0, @min(1.0, t));
        return .{
            .r = lerpU8(self.r, other.r, clamped),
            .g = lerpU8(self.g, other.g, clamped),
            .b = lerpU8(self.b, other.b, clamped),
            .a = lerpU8(self.a, other.a, clamped),
        };
    }

    fn lerpU8(a: u8, b: u8, t: f32) u8 {
        const fa: f32 = @floatFromInt(a);
        const fb: f32 = @floatFromInt(b);
        return @intFromFloat(fa + (fb - fa) * t);
    }

    pub fn eql(self: Color, other: Color) bool {
        return self.r == other.r and
            self.g == other.g and
            self.b == other.b and
            self.a == other.a;
    }
};

pub const Palette = struct {
    colors: [256]Color,

    pub fn default() Palette {
        var p: Palette = undefined;
        for (0..16) |i| {
            p.colors[i] = ansiColor(@intCast(i));
        }
        for (16..232) |i| {
            const idx = i - 16;
            const r: u8 = @intCast(if (idx / 36 > 0) (idx / 36) * 40 + 55 else 0);
            const g: u8 = @intCast(if ((idx % 36) / 6 > 0) ((idx % 36) / 6) * 40 + 55 else 0);
            const b: u8 = @intCast(if (idx % 6 > 0) (idx % 6) * 40 + 55 else 0);
            p.colors[i] = Color.rgb(r, g, b);
        }
        for (232..256) |i| {
            const v: u8 = @intCast((i - 232) * 10 + 8);
            p.colors[i] = Color.rgb(v, v, v);
        }
        return p;
    }

    pub fn get(self: *const Palette, idx: u8) Color {
        return self.colors[idx];
    }

    pub fn set(self: *Palette, idx: u8, color: Color) void {
        self.colors[idx] = color;
    }

    fn ansiColor(idx: u4) Color {
        return switch (idx) {
            0 => Color.rgb(0, 0, 0),
            1 => Color.rgb(205, 0, 0),
            2 => Color.rgb(0, 205, 0),
            3 => Color.rgb(205, 205, 0),
            4 => Color.rgb(0, 0, 238),
            5 => Color.rgb(205, 0, 205),
            6 => Color.rgb(0, 205, 205),
            7 => Color.rgb(229, 229, 229),
            8 => Color.rgb(127, 127, 127),
            9 => Color.rgb(255, 0, 0),
            10 => Color.rgb(0, 255, 0),
            11 => Color.rgb(255, 255, 0),
            12 => Color.rgb(92, 92, 255),
            13 => Color.rgb(255, 0, 255),
            14 => Color.rgb(0, 255, 255),
            15 => Color.rgb(255, 255, 255),
        };
    }
};

pub const ThemeColors = struct {
    foreground: Color,
    background: Color,
    cursor: Color,
    selection_fg: Color,
    selection_bg: Color,
    bold: Color,
    underline: Color,
    palette: Palette,

    pub fn default() ThemeColors {
        return .{
            .foreground = Color.rgb(229, 229, 229),
            .background = Color.rgb(0, 0, 0),
            .cursor = Color.rgb(229, 229, 229),
            .selection_fg = Color.rgb(0, 0, 0),
            .selection_bg = Color.rgb(229, 229, 229),
            .bold = Color.rgb(255, 255, 255),
            .underline = Color.rgb(229, 229, 229),
            .palette = Palette.default(),
        };
    }

    pub fn invert(self: ThemeColors) ThemeColors {
        var result = self;
        result.foreground = self.background;
        result.background = self.foreground;
        return result;
    }
};

test "color rgb" {
    const c = Color.rgb(255, 128, 0);
    try testing.expectEqual(@as(u8, 255), c.r);
    try testing.expectEqual(@as(u8, 128), c.g);
    try testing.expectEqual(@as(u8, 0), c.b);
    try testing.expectEqual(@as(u8, 255), c.a);
}

test "color u32 roundtrip" {
    const original = Color.rgba(100, 200, 50, 128);
    const converted = Color.fromU32(original.toU32());
    try testing.expect(original.eql(converted));
}

test "color lerp" {
    const black = Color.rgb(0, 0, 0);
    const white = Color.rgb(255, 255, 255);
    const mid = black.lerp(white, 0.5);
    try testing.expectEqual(@as(u8, 127), mid.r);
}

test "palette default" {
    const p = Palette.default();
    try testing.expect(p.get(0).eql(Color.rgb(0, 0, 0)));
    try testing.expect(p.get(7).eql(Color.rgb(229, 229, 229)));
}

test "theme invert" {
    const theme = ThemeColors.default();
    const inverted = theme.invert();
    try testing.expect(inverted.foreground.eql(theme.background));
    try testing.expect(inverted.background.eql(theme.foreground));
}
