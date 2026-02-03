const std = @import("std");

pub const Rect = struct {
    x: i32,
    y: i32,
    width: u32,
    height: u32,

    pub fn contains(self: Rect, px: i32, py: i32) bool {
        return px >= self.x and
            px < self.x + @as(i32, @intCast(self.width)) and
            py >= self.y and
            py < self.y + @as(i32, @intCast(self.height));
    }

    pub fn intersects(self: Rect, other: Rect) bool {
        return self.x < other.x + @as(i32, @intCast(other.width)) and
            self.x + @as(i32, @intCast(self.width)) > other.x and
            self.y < other.y + @as(i32, @intCast(other.height)) and
            self.y + @as(i32, @intCast(self.height)) > other.y;
    }

    pub fn intersection(self: Rect, other: Rect) ?Rect {
        if (!self.intersects(other)) return null;
        const x1 = @max(self.x, other.x);
        const y1 = @max(self.y, other.y);
        const x2 = @min(
            self.x + @as(i32, @intCast(self.width)),
            other.x + @as(i32, @intCast(other.width)),
        );
        const y2 = @min(
            self.y + @as(i32, @intCast(self.height)),
            other.y + @as(i32, @intCast(other.height)),
        );
        return Rect{
            .x = x1,
            .y = y1,
            .width = @intCast(x2 - x1),
            .height = @intCast(y2 - y1),
        };
    }

    pub fn area(self: Rect) u64 {
        return @as(u64, self.width) * @as(u64, self.height);
    }

    pub fn translate(self: Rect, dx: i32, dy: i32) Rect {
        return .{
            .x = self.x + dx,
            .y = self.y + dy,
            .width = self.width,
            .height = self.height,
        };
    }

    pub fn scale(self: Rect, factor: u32) Rect {
        return .{
            .x = self.x,
            .y = self.y,
            .width = self.width * factor,
            .height = self.height * factor,
        };
    }

    pub fn isEmpty(self: Rect) bool {
        return self.width == 0 or self.height == 0;
    }

    pub fn center(self: Rect) struct { x: i32, y: i32 } {
        return .{
            .x = self.x + @as(i32, @intCast(self.width / 2)),
            .y = self.y + @as(i32, @intCast(self.height / 2)),
        };
    }

    pub fn eql(self: Rect, other: Rect) bool {
        return self.x == other.x and
            self.y == other.y and
            self.width == other.width and
            self.height == other.height;
    }
};

test "rect contains" {
    const r = Rect{ .x = 10, .y = 10, .width = 100, .height = 100 };
    try std.testing.expect(r.contains(50, 50));
    try std.testing.expect(!r.contains(0, 0));
    try std.testing.expect(!r.contains(110, 110));
    try std.testing.expect(r.contains(10, 10));
    try std.testing.expect(!r.contains(110, 50));
}

test "rect intersects" {
    const a = Rect{ .x = 0, .y = 0, .width = 100, .height = 100 };
    const b = Rect{ .x = 50, .y = 50, .width = 100, .height = 100 };
    const c = Rect{ .x = 200, .y = 200, .width = 10, .height = 10 };
    try std.testing.expect(a.intersects(b));
    try std.testing.expect(!a.intersects(c));
}

test "rect area" {
    const r = Rect{ .x = 0, .y = 0, .width = 10, .height = 20 };
    try std.testing.expectEqual(@as(u64, 200), r.area());
}