class_name PauseMenu
extends CanvasLayer
## Placeholder pause menu (M04): Resume · Save (slot 1) · Load (slot 1) · Back to menu.
## Pauses the tree while open; runs with PROCESS_MODE_ALWAYS. Real save UI comes in M25.

signal back_requested

const DEBUG_SLOT: int = 1

var _panel: PanelContainer
var _status: Label
var _resume: Button
var _back: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	_status.text = ""
	_panel.visible = true
	get_tree().paused = true
	_resume.grab_focus()


func close() -> void:
	_panel.visible = false
	get_tree().paused = false


func back_button() -> Button:
	return _back


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _on_save() -> void:
	var err: Error = SaveService.save(DEBUG_SLOT)
	_status.text = "Saved to slot %d." % DEBUG_SLOT if err == OK else SaveService.last_error()


func _on_load() -> void:
	var err: Error = SaveService.load(DEBUG_SLOT)
	if err == OK:
		close()
	else:
		_status.text = SaveService.last_error()


func _on_back() -> void:
	close()
	back_requested.emit()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(380, 0)
	_panel.position = Vector2(-190, -150)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	_resume = _button(box, "Resume", close)
	_button(box, "Save (slot %d)" % DEBUG_SLOT, _on_save)
	_button(box, "Load (slot %d)" % DEBUG_SLOT, _on_load)
	_back = _button(box, "Back to menu", _on_back)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 48)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b
