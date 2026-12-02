class_name PartyMenu
extends CanvasLayer
## Party board in a safe room (M08 playtest): Humaid always leads; tick two companions.
## Modal like the other menus (PauseLock + InputMode MENU token). Keyboard/gamepad friendly:
## each companion is a toggle button; "Done" applies when exactly two are chosen.

signal changed(ids: Array[String])

var _pause_token: int = 0
var _mode_token: int = 0
var _panel: PanelContainer
var _toggles: Dictionary = {} ## id → CheckButton
var _status: Label
var _done: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 52
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	if is_open():
		return
	var current: Array[String] = Party.ids()
	for id: String in _toggles:
		(_toggles[id] as CheckButton).button_pressed = current.has(id)
	_status.text = ""
	_panel.visible = true
	_pause_token = PauseLock.acquire(get_tree())
	_mode_token = InputMode.push(InputMode.MENU)
	(_toggles[Party.companions()[0]] as CheckButton).grab_focus()


func close() -> void:
	_release()
	_panel.visible = false


func toggle(id: String) -> CheckButton:
	return _toggles.get(id)


func done_button() -> Button:
	return _done


func status_text() -> String:
	return _status.text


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
	if is_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _chosen() -> Array[String]:
	var out: Array[String] = []
	for id: String in Party.companions():
		if (_toggles[id] as CheckButton).button_pressed:
			out.append(id)
	return out


func _on_done() -> void:
	var pick: Array[String] = _chosen()
	if pick.size() != Party.SIZE - 1:
		_status.text = "Choose exactly %d companions." % (Party.SIZE - 1)
		return
	Party.set_companions(pick[0], pick[1])
	changed.emit(Party.ids())
	close()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(420, 0)
	_panel.position = Vector2(-210, -190)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	var title := Label.new()
	title.text = "Party"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	var lead := Label.new()
	lead.text = "Humaid (always leads)"
	lead.add_theme_font_size_override("font_size", 20)
	box.add_child(lead)
	for id: String in Party.companions():
		var c := load(Party.DIR + id + ".tres") as CharacterDef
		var t := CheckButton.new()
		t.text = c.display_name if c else id.capitalize()
		t.add_theme_font_size_override("font_size", 22)
		t.custom_minimum_size = Vector2(360, 44)
		box.add_child(t)
		_toggles[id] = t
	_done = Button.new()
	_done.text = "Done"
	_done.custom_minimum_size = Vector2(360, 48)
	_done.add_theme_font_size_override("font_size", 22)
	_done.pressed.connect(_on_done)
	box.add_child(_done)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
