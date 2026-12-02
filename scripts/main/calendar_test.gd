extends Control
## Calendar test (M07): the HUD plus debug buttons to spend slots, sleep, skip days, try the
## slot rules and jump near the full moon. Missing the moon here really goes to game over;
## "Wake at the start of the week" rewinds to the last weekly autosave (made on entry if none).

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"

## Tests turn routing off (no autosave files, no scene changes).
var auto_route: bool = true
var _message: Label
var _buttons: Dictionary = {} ## label → Button


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.09, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	add_child(CalendarHud.new())
	var box := VBoxContainer.new()
	box.position = Vector2(48, 48)
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := Label.new()
	title.text = "Calendar test"
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)
	_add(box, "Next slot", func() -> void: Calendar.advance_slot(); _say("Time passes."))
	_add(box, "Sleep until tomorrow", func() -> void: Calendar.sleep(); _say("A new day."))
	_add(box, "Skip 7 days (montage)", func() -> void:
		Calendar.skip_days(7, "a week of building passes"); _say("A week of building passes..."))
	_add(box, "Work outdoors (1 slot)", func() -> void: _do(&"town_outdoor", "You work in the sun."))
	_add(box, "Work indoors (1 slot)", func() -> void: _do(&"town_indoor", "You work in the shade of the workshop."))
	_add(box, "Majlis (evening)", func() -> void: _do(&"social", "An evening in the majlis."))
	_add(box, "Go down the Well?", func() -> void:
		var why: String = Calendar.can_do(&"dungeon")
		_say(why if why != "" else "You could go down now (the trip ends the day's work)."))
	_add(box, "Jump to 2 days before the moon", func() -> void:
		GameState.data["calendar"]["day"] = Calendar.chapter().moon_day - 2
		GameState.data["calendar"]["slot"] = "morning"
		EventBus.day_advanced.emit(Calendar.day()); _say("Two days left."))
	_add(box, "Mark the moon's task done", func() -> void: Calendar.mark_moon_done(); _say("Barghash's step is broken."))
	_add(box, "Back to menu", func() -> void: if auto_route: SceneRouter.go_to(BOOT_SCENE))
	_message = Label.new()
	_message.add_theme_font_size_override("font_size", 22)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(620, 0)
	box.add_child(_message)
	(_buttons["Next slot"] as Button).grab_focus()
	if auto_route:
		Calendar.ensure_rewind_point()


func button(label: String) -> Button:
	return _buttons.get(label)


func message() -> String:
	return _message.text


func _do(activity: StringName, ok_text: String) -> void:
	var why: String = Calendar.spend(activity)
	_say(why if why != "" else ok_text)


func _say(text: String) -> void:
	_message.text = text
	EventBus.slot_changed.emit(Calendar.slot()) # keep the HUD in step after debug jumps


func _add(parent: Control, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(380, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	parent.add_child(b)
	_buttons[label] = b
