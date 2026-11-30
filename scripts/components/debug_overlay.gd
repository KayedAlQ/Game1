extends CanvasLayer
## F3 debug overlay: real frame times (median / p95 over the last 300 frames), FPS,
## draw calls and primitives (ALL passes, incl. shadows), VRAM, viewport size, VSync.

@export var start_visible: bool = true

var _label: Label
var _stats: FrameStats = FrameStats.new(300)


func _ready() -> void:
	layer = 100
	_label = Label.new()
	_label.position = Vector2(16, 16)
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	visible = start_visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_F3:
		visible = not visible


func _process(delta: float) -> void:
	_stats.push(delta)
	if not visible:
		return
	var fps: float = Engine.get_frames_per_second()
	var draws: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var vram_mb: float = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
	var size: Vector2i = get_viewport().get_visible_rect().size
	var vsync: String = "on" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "off"
	var lines: PackedStringArray = [
		"Frame %.1f ms median · %.1f ms p95  (FPS %d)" % [_stats.median_ms(), _stats.p95_ms(), fps],
		"Draw calls %d · Primitives %d (all passes)" % [draws, prims],
		"VRAM %.0f MB · %dx%d · VSync %s" % [vram_mb, size.x, size.y, vsync],
	]
	var scene: Node = get_tree().current_scene
	if scene and scene.has_method("mode_text"):
		lines.append(scene.call("mode_text"))
	lines.append("[F3] toggle")
	_label.text = "\n".join(lines)
