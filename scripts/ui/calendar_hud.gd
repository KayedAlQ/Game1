class_name CalendarHud
extends CanvasLayer
## Calendar HUD (M07), top-right: date + slot, week (+ summer), moon icon + days to the full moon.
## Reads Calendar.current(); refreshes on slot_changed / day_advanced / state_loaded / flag_set.

const MOON_SIZE: float = 44.0

var _panel: PanelContainer
var _date: Label
var _week: Label
var _moon_label: Label
var _moon: MoonIcon


func _ready() -> void:
	layer = 40
	_build()
	EventBus.slot_changed.connect(func(_s: StringName) -> void: refresh())
	EventBus.day_advanced.connect(func(_d: int) -> void: refresh())
	EventBus.state_loaded.connect(refresh)
	EventBus.flag_set.connect(func(_f: StringName, _v: Variant) -> void: refresh()) # moon task done
	refresh()


func refresh() -> void:
	var c: Dictionary = Calendar.current()
	_date.text = "%s · %s" % [c["date"], c["slot_name"]]
	_week.text = "Week %d%s" % [c["week"], " · Summer" if c["summer"] else ""]
	var left: int = int(c["days_until_moon"])
	if c["moon_done"]:
		_moon_label.text = "The moon's task is done"
	elif left > 1:
		_moon_label.text = "Full moon in %d days" % left
	elif left == 1:
		_moon_label.text = "Full moon tomorrow"
	elif left == 0:
		_moon_label.text = "Full moon tonight!"
	else:
		_moon_label.text = "The moon has passed"
	_moon_label.add_theme_color_override("font_color",
		Color(1.0, 0.55, 0.45) if left <= 3 and not c["moon_done"] else Color(0.92, 0.9, 0.82))
	_moon.illumination = float(c["moon"])
	_moon.waxing = bool(c["moon_waxing"])
	_moon.queue_redraw()


func date_text() -> String:
	return _date.text


func moon_text() -> String:
	return _moon_label.text


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -330.0
	_panel.offset_right = -16.0
	_panel.offset_top = 16.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.1, 0.72)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_date = _label(26, Color(0.98, 0.93, 0.8))
	box.add_child(_date)
	_week = _label(18, Color(0.78, 0.74, 0.7))
	box.add_child(_week)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_moon = MoonIcon.new()
	_moon.custom_minimum_size = Vector2(MOON_SIZE, MOON_SIZE)
	row.add_child(_moon)
	_moon_label = _label(20, Color(0.92, 0.9, 0.82))
	_moon_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_moon_label)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	l.add_theme_constant_override("outline_size", 6)
	return l


## Draws the moon's phase: a dark disc with the lit part (waxing = lit on the right).
class MoonIcon:
	extends Control
	var illumination: float = 0.0
	var waxing: bool = true

	func _draw() -> void:
		var r: float = minf(size.x, size.y) * 0.5 - 2.0
		var c := size * 0.5
		draw_circle(c, r + 2.0, Color(0.05, 0.04, 0.08))
		draw_circle(c, r, Color(0.22, 0.24, 0.32))
		var k: float = clampf(illumination, 0.0, 1.0)
		if k <= 0.01:
			return
		var pts := PackedVector2Array()
		var steps: int = 24
		var side: float = 1.0 if waxing else -1.0
		for i in steps + 1: # the bright limb, top → bottom
			var a: float = -PI * 0.5 + PI * float(i) / steps
			pts.append(c + Vector2(side * r * cos(a), r * sin(a)))
		for i in steps + 1: # the terminator, bottom → top
			var a: float = PI * 0.5 - PI * float(i) / steps
			pts.append(c + Vector2(side * r * cos(a) * (1.0 - 2.0 * k), r * sin(a)))
		draw_colored_polygon(pts, Color(0.98, 0.94, 0.78))
