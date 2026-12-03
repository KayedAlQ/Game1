class_name InventoryScreen
extends CanvasLayer
## The bag (M09): [I] / (Back) opens a placeholder grid of what Humaid carries — materials, then
## items — each with a colour swatch, its name and count; the focused slot's description shows
## below, and the storeroom total at the foot. Modal (PauseLock + InputMode); opens only during
## free exploration, closes with [I] / Esc / (Back).

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")

## Set by the owning scene (M09 review): returns false while that scene isn't in free control
## (a hand-off, ladder/room travel, build placement, its own menus). Scene fades are always refused.
var can_open: Callable = Callable()
var _pause_token: int = 0
var _had_capture: bool = false
var _mode_token: int = 0
var _panel: PanelContainer
var _grid: GridContainer
var _desc: Label
var _footer: Label
var _palette: Image


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 53
	_palette = PALETTE.get_image()
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## True when the bag may open now: free exploration, nothing paused, no scene fade, and the owning
## scene agrees.
func may_open() -> bool:
	if not InputMode.is_explore() or get_tree().paused or SceneRouter.is_transitioning():
		return false
	return not can_open.is_valid() or bool(can_open.call())


func open() -> void:
	if is_open():
		return
	# Free the pointer for the bag; it's captured again on close if exploration had it.
	_had_capture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _had_capture:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	_panel.visible = true
	_pause_token = PauseLock.acquire(get_tree())
	_mode_token = InputMode.push(InputMode.MENU)
	var first := _grid.get_child(0) as Control if _grid.get_child_count() > 0 else null
	if first:
		first.grab_focus()


func close() -> void:
	_panel.visible = false
	_release()
	# Only hand the mouse back to exploration if that same scene now has control again.
	if _had_capture and is_inside_tree() and may_open():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_had_capture = false


func slot_texts() -> Array[String]:
	var out: Array[String] = []
	for c in _grid.get_children():
		if c is Button:
			out.append((c as Button).text)
	return out


## The footer: storeroom total and what sits in site crates (M10).
func footer_text() -> String:
	return _footer.text


func description_text() -> String:
	return _desc.text


func _exit_tree() -> void:
	_release()


func _release() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func _unhandled_input(event: InputEvent) -> void:
	if is_open():
		if event.is_action_pressed("inventory") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			close()
		return
	if event.is_action_pressed("inventory") and may_open():
		get_viewport().set_input_as_handled()
		open()


func _refresh() -> void:
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var entries: Array[Dictionary] = Inventory.entries()
	for e: Dictionary in entries:
		var d: ItemDef = e["def"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(250, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 20)
		b.text = "         %s  ×%d" % [(d.display_name if d else e["id"]).capitalize(), e["count"]]
		var swatch := ColorRect.new()
		swatch.color = _palette.get_pixel(clampi(d.icon_color if d else 0, 0, _palette.get_width() - 1), 0)
		swatch.custom_minimum_size = Vector2(26, 26)
		swatch.position = Vector2(10, 15)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(swatch)
		var text: String = d.description if d else ""
		b.focus_entered.connect(func() -> void: _desc.text = text)
		_grid.add_child(b)
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Nothing in the bag."
		_grid.add_child(empty)
	_desc.text = ""
	var stored: int = 0
	for id: Variant in GameState.data["storage"]:
		stored += int(GameState.data["storage"][id])
	var lines: PackedStringArray = []
	if stored > 0:
		lines.append("In the storeroom: %d" % stored)
	var crates: String = TownRules.crate_totals_text(GameState.data)
	if crates != "":
		lines.append("In site crates: " + crates) # reserved for town buildings (M10)
	_footer.text = "\n".join(lines)


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(820, 0)
	_panel.position = Vector2(-410, -230)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Bag"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(_grid)
	_desc = Label.new()
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(780, 52)
	_desc.add_theme_font_size_override("font_size", 18)
	box.add_child(_desc)
	_footer = Label.new()
	_footer.add_theme_font_size_override("font_size", 16)
	box.add_child(_footer)
	var hint := Label.new()
	hint.text = "[I] / Esc / (Back) close"
	hint.add_theme_font_size_override("font_size", 14)
	box.add_child(hint)
