class_name TownMenu
extends CanvasLayer
## The town's plot and crate menus (M10): a title, a few lines of text and a list of actions.
## Pages are rebuilt by the caller (show_page) after each action. Modal like the safe-spot menu:
## pauses the tree (PauseLock) and owns an InputMode MENU token; Esc / pause closes it.

signal closed

var _pause_token: int = 0
var _mode_token: int = 0
var _panel: PanelContainer
var _title: Label
var _body: Label
var _list: VBoxContainer
var _status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## Shows a page: `items` = [{text, cb: Callable, disabled?: bool}]. Opens the menu if needed.
func show_page(title: String, body: String, items: Array) -> void:
	_title.text = title
	_body.text = body
	_body.visible = body != ""
	for c in _list.get_children():
		c.visible = false
		c.queue_free()
	var first: Button = null
	for it: Dictionary in items:
		var b := Button.new()
		b.text = String(it["text"])
		b.disabled = bool(it.get("disabled", false))
		b.custom_minimum_size = Vector2(520, 44)
		b.add_theme_font_size_override("font_size", 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cb: Callable = it["cb"]
		b.pressed.connect(func() -> void: cb.call())
		_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if not is_open():
		_panel.visible = true
		_pause_token = PauseLock.acquire(get_tree())
		_mode_token = InputMode.push(InputMode.MENU)
	if first:
		first.grab_focus()


func set_status(text: String) -> void:
	_status.text = text


func status_text() -> String:
	return _status.text


func title_text() -> String:
	return _title.text


func body_text() -> String:
	return _body.text


## The action buttons on the current page, in order.
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c in _list.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c)
	return out


## Presses the first enabled button whose text starts with `prefix` (tests). False if none.
func press(prefix: String) -> bool:
	for b: Button in buttons():
		if b.text.begins_with(prefix) and not b.disabled:
			b.pressed.emit()
			return true
	return false


func close() -> void:
	if not is_open():
		return
	_panel.visible = false
	_status.text = ""
	_release()
	closed.emit()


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


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(580, 0)
	_panel.position = Vector2(-290, -300)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	box.add_child(_title)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(540, 0)
	_body.add_theme_font_size_override("font_size", 18)
	box.add_child(_body)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	box.add_child(_list)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(540, 0)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)
	var hint := Label.new()
	hint.text = "Esc / (B) close"
	hint.add_theme_font_size_override("font_size", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(hint)
