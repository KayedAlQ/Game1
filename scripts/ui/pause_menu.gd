class_name PauseMenu
extends CanvasLayer
## Placeholder pause menu (M04): Resume · Load (slot 1) · Back to menu.
## No Save here (M06 playtest, Kayed): saving happens only at safe spots (SafeSpotMenu).
## Pauses the tree while open; runs with PROCESS_MODE_ALWAYS. Real save UI comes in M25.

signal back_requested

const DEBUG_SLOT: int = 1

var _pause_token: int = 0 ## PauseLock token while open
var _mode_token: int = 0 ## InputMode owner token while open (0 = not holding one)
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
	if is_open():
		return # idempotent
	_status.text = ""
	_panel.visible = true
	_pause_token = PauseLock.acquire(get_tree()) # shared with other modals (M06 review #3)
	_mode_token = InputMode.push(InputMode.MENU)
	_resume.grab_focus()


func close() -> void:
	_release_mode()
	_panel.visible = false


func back_button() -> Button:
	return _back


## Pause ownership ends with the menu (M04 review #8): never leave the next scene frozen.
func _exit_tree() -> void:
	_release_mode()


func _release_mode() -> void:
	if _mode_token != 0:
		InputMode.release(_mode_token)
		_mode_token = 0
	if _pause_token != 0:
		PauseLock.release(get_tree(), _pause_token)
		_pause_token = 0


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _on_load() -> void:
	if SceneRouter.is_transitioning():
		_status.text = "Can't load right now." # never swap state mid-hand-off (M06 review #1)
		return
	var err: Error = SaveService.load(DEBUG_SLOT)
	if err == OK and SaveService.last_warning() == "":
		close()
	elif err == OK:
		_status.text = SaveService.last_warning() # loaded, but say it was recovered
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
