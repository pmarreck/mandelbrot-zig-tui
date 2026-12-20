// One instance per worker. The returned bytes live until the next render.
const std = @import("std");
const core = @import("mandelbrot");
const renderer = @import("renderer");

var arena: [2 * 1024 * 1024]u8 = undefined;
var output: []const u8 = &.{};

export fn frame() [*]const u8 {
	return output.ptr;
}

// @big_o {"function":"web.renderer.render","id":"ansi_frame","n":"terminal cells","m":"iteration limit","work":"orbit steps","model":"O(n*m)"}
export fn render(w: u32, h: u32, x: f64, y: f64, zoom: f64, limit: u32, blocks: u32) usize {
	output = &.{};
	if (w == 0 or w > 160 or h == 0 or h > 48 or blocks > 1 or
		!(zoom >= 1 and zoom <= 1e9) or limit < 32 or limit > 1024 or
		!(@abs(x) <= 4 and @abs(y) <= 4)) return 0;
	var buffer = std.heap.FixedBufferAllocator.init(&arena);
	const alloc = buffer.allocator();
	const state = renderer.RenderState{
		.center_re = x, .center_im = y, .zoom = zoom,
		.max_iter = limit, .show_info = false,
		.glyph_mode = if (blocks == 1) .blocks else .density,
	};
	if (blocks == 0) {
		output = renderer.renderFrame(state, @intCast(w), @intCast(h), alloc) catch return 0;
	} else {
		const samples = alloc.alloc(f64, w * h * 4) catch return 0;
		core.computeRegion(.{
			.width = @intCast(2 * w), .height = @intCast(2 * h),
			.center_re = x, .center_im = y, .zoom = zoom,
			.max_iter = limit, .aspect_ratio = 0.5,
		}, samples);
		output = renderer.renderFrameFromBlocksBuffer(state, @intCast(w), @intCast(h), samples, alloc) catch return 0;
	}
	return output.len;
}
