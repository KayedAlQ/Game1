class_name SafeSpotMenu
extends CanvasLayer
## The safe-spot menu (M06 playtest, Kayed).
##   In the dungeon: Short rest (N left) · Save · Go back to town (long rest; the day's trip ends,
##                   it's evening in town) · Leave.
##   In town:        Sleep until tomorrow (long rest) · Rest until evening (M13) · Save · Leave.
## Saving happens ONLY here (the pause menu can load but not save). Pauses the tree while open,
## like PauseMenu; owns an InputMode MENU token.

signal rested ## short rest or sleep
signal saved
signal town_requested

const SLOT: int = 1 ## one slot until the real save UI (M25)

var _pause_token: int = 0 ## PauseLock token while open
var _mode_token: int = 0
var _snapshot: Image
var _panel: PanelContainer
var _title: Label
var _status: Label
var _rest: Button
var _evening: Button ## town only (M13): rest until evening
var _save: Button
var _town: Button
var _leave: Button
var _in_town: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_build()
	_panel.visible = false


func is_open() -> bool:
	return _panel.visible


## `title`: e.g. "Water jar". `town_exit`: true in the dungeon (short rests + way home),
## false in town (sleep = long rest).
func open(title: String = "Safe spot", town_exit: bool = true) -> void:
	if is_open():
		return
	_title.text = title
	_in_town = not town_exit
	_town.visible = town_exit
	_status.text = ""
	_refresh_rest()
	_snapshot = null if DisplayServer.get_name() == "headless" else get_viewport().get_texture().get_image()
	_panel.visible = true
	_pause_token = PauseLock.acquire(get_tree()) # shared with other modals (M06 review #3)
	_mode_token = InputMode.push(InputMode.MENU)
	_rest.grab_focus()


func close() -> void:
	_release_mode()
	_panel.visible = false


func rest_button() -> Button:
	return _rest


func save_button() -> Button:
	return _save


func town_button() -> Button:
	return _town


func leave_button() -> Button:
	return _leave


func status_text() -> String:
	return _status.text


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


func _refresh_rest() -> void:
	_evening.visible = _in_town and CalendarRules.slot_index(Calendar.slot()) < CalendarRules.slot_index(&"evening")
	if _in_town:
		_rest.text = "Sleep until tomorrow"
		_rest.disabled = false
	else:
		var left: int = PartyVitals.short_rests_left()
		_rest.text = "Short rest (%d left)" % left
		_rest.disabled = left <= 0


func _on_rest() -> void:
	if _in_town:
		PartyVitals.long_rest()
		Calendar.sleep()
		_status.text = "You sleep at home. Morning, %s. Everyone is fully rested." % CalendarRules.date_label(Calendar.day())
	elif PartyVitals.short_rest():
		_status.text = "You catch your breath. Half your HP and Grit come back."
	else:
		_status.text = "No short rests left on this trip. Go back to town to rest properly."
		return
	_refresh_rest()
	rested.emit()


## M13: the rest of the day passes at home; it's evening (the majlis gathers). Stand-in until M14.
func _on_evening() -> void:
	if Calendar.rest_until_evening():
		_status.text = "You rest at home until the evening. The lanterns are being lit."
	_refresh_rest()
	rested.emit()


func evening_button() -> Button:
	return _evening


func _on_save() -> void:
	var err: Error = SaveService.save(SLOT, _snapshot)
	_status.text = "Saved." if err == OK else SaveService.last_error()
	if err == OK:
		saved.emit()


## The way home is a long rest: a day passes. Control goes to the field scene/router BEFORE the
## menu closes and unpauses, so nothing can engage during the fade (M06 review #3).
func _on_town() -> void:
	PartyVitals.long_rest()
	Calendar.return_from_dungeon()
	town_requested.emit()
	close()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(380, 0)
	_panel.position = Vector2(-190, -170)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	box.add_child(_title)
	_rest = _button(box, "Rest", _on_rest)
	_evening = _button(box, "Rest until evening", _on_evening)
	_save = _button(box, "Save", _on_save)
	_town = _button(box, "Go back to town (ends the day's trip)", _on_town)
	_leave = _button(box, "Leave", close)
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
