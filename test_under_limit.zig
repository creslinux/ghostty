const std = @import("std");

pub const TestConfig = struct {
    width: u32,
    height: u32,
    title: []const u8,
    vsync: bool,
    fps_limit: u32,
    fullscreen: bool,
    resizable: bool,
    decorated: bool,
    transparent: bool,
    font_size: f32,
    line_height: f32,
    cursor_style: CursorStyle,

    pub const CursorStyle = enum {
        block,
        bar,
        underline,
    };

    pub fn default() TestConfig {
        return .{
            .width = 800,
            .height = 600,
            .title = "ghostty",
            .vsync = true,
            .fps_limit = 60,
            .fullscreen = false,
            .resizable = true,
            .decorated = true,
            .transparent = false,
            .font_size = 14.0,
            .line_height = 1.2,
            .cursor_style = .block,
        };
    }

    pub fn isValid(self: TestConfig) bool {
        if (self.width == 0 or self.height == 0) return false;
        if (self.font_size <= 0) return false;
        if (self.line_height <= 0) return false;
        if (self.fps_limit == 0 and !self.vsync) return false;
        return true;
    }
};

test "default config is valid" {
    const config = TestConfig.default();
    try std.testing.expect(config.isValid());
    try std.testing.expectEqual(@as(u32, 800), config.width);
    try std.testing.expectEqual(@as(u32, 600), config.height);
}
