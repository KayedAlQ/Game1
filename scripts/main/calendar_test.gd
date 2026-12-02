extends Control
## Calendar test (M07): the HUD plus debug buttons to spend slots, sleep, skip days, try the
## slot rules and jump near the full moon.
##
## SANDBOXED (M07 review #8): on entry it sets aside the real game state and points saves at a
## throwaway folder; on exit it puts both back. A missed moon here shows an in-scene game-over
## panel whose rewind loads the sandbox's own weekly checkpoint. Nothing here can touch real
## progress or the real rewind slot.

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const SANDBOX_DIR: String = "user://sandbox_calendar_test"

## Tests turn routing off (no scene changes).
var auto_route: bool = true
var _message: Label
var _buttons: Dictionary = {} ## label → Button
var _over: PanelContainer
var _over_title: Label
var _over_body: Label
var _real_state: Dictionary
var _real_dir: String
var _real_route: bool


func _ready() -> void:
	_enter_sandbox()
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
	title.text = "Calendar test (sandbox: nothing here is saved to your game)"
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	_add(box, "Next slot", func() -> void: _time(Calendar.advance_slot(), "Time passes."))
	_add(box, "Sleep until tomorrow", func() -> void: _time(Calendar.sleep(), "A new day."))
	_add(box, "Skip 7 days (montage)", func() -> void:
		Calendar.skip_days(7, "a week of building passes"); _say("A week of building passes..."))
	_add(box, "Work outdoors (1 slot)", func() -> void: _do(&"town_outdoor", "You work in the sun."))
	_add(box, "Work indoors (1 slot)", func() -> void: _do(&"town_indoor", "You work in the shade of the workshop."))
	_add(box, "Majlis (evening)", func() -> void: _do(&"social", "An evening in the majlis."))
	_add(box, "Go down the Well?", func() -> void:
		var why: String = Calendar.can_do(&"dungeon")
		_say(why if why != "" else "You could go down now (the trip ends the day's work)."))
	_add(box, "Jump to 2 days before the moon", func() -> void:
		Calendar.debug_jump_to(Calendar.chapter().moon_day - 2); _say("Two days left."))
	_add(box, "Mark the moon's task done", func() -> void: Calendar.mark_moon_done(); _say("Barghash's step is broken."))
	_add(box, "Back to menu", func() -> void: if auto_route: SceneRouter.go_to(BOOT_SCENE))
	_message = Label.new()
	_message.add_theme_font_size_override("font_size", 22)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(620, 0)
	box.add_child(_message)
	_build_game_over()
	Calendar.moon_missed.connect(_on_moon_missed)
	(_buttons["Next slot"] as Button).grab_focus()
	Calendar.autosave() # the sandbox's first week checkpoint (day 1)


func _exit_tree() -> void:
	_leave_sandbox()


func button(label: String) -> Button:
	return _buttons.get(label)


func message() -> String:
	return _message.text


func game_over_shown() -> bool:
	return _over.visible


func rewind_button() -> Button:
	return _over.get_node("Box/Rewind") as Button


func _enter_sandbox() -> void:
	_real_state = GameState.data.duplicate(true)
	_real_dir = SaveService.save_dir
	_real_route = Calendar.route_game_over
	SaveService.save_dir = SANDBOX_DIR
	_clear_dir(SANDBOX_DIR)
	Calendar.route_game_over = false
	Calendar.clear_failure()
	GameState.reset()


func _leave_sandbox() -> void:
	if _real_dir == "":
		return
	_clear_dir(SANDBOX_DIR)
	SaveService.save_dir = _real_dir
	Calendar.route_game_over = _real_route
	Calendar.clear_failure()
	GameState.data = _real_state
	_real_dir = ""


func _clear_dir(dir: String) -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)


func _time(ok: bool, text: String) -> void:
	if ok:
		_say(text)


func _do(activity: StringName, ok_text: String) -> void:
	var why: String = Calendar.spend(activity)
	_say(why if why != "" else ok_text)


func _say(text: String) -> void:
	if not Calendar.has_failed():
		_message.text = text


func _on_moon_missed(_chapter: StringName) -> void:
	var text: Array = preload("res://scripts/main/game_over.gd").TEXT[Calendar.take_game_over_reason()]
	_over_title.text = text[0]
	_over_body.text = text[1]
	_over.visible = true
	rewind_button().grab_focus()


func _on_rewind() -> void:
	if Calendar.rewind(false) == OK:
		_over.visible = false
		_message.text = "You wake at the start of the week."
		(_buttons["Next slot"] as Button).grab_focus()
	else:
		_over_body.text = "There is no start of the week to wake at."


func _build_game_over() -> void:
	_over = PanelContainer.new()
	_over.set_anchors_preset(Control.PRESET_CENTER)
	_over.position = Vector2(-360, -140)
	_over.custom_minimum_size = Vector2(720, 280)
	_over.visible = false
	add_child(_over)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 18)
	_over.add_child(box)
	_over_title = Label.new()
	_over_title.add_theme_font_size_override("font_size", 34)
	_over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_title)
	_over_body = Label.new()
	_over_body.add_theme_font_size_override("font_size", 20)
	_over_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_over_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_over_body)
	var rewind := Button.new()
	rewind.name = "Rewind"
	rewind.text = "Wake at the start of the week"
	rewind.custom_minimum_size = Vector2(380, 52)
	rewind.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rewind.add_theme_font_size_override("font_size", 22)
	rewind.pressed.connect(_on_rewind)
	box.add_child(rewind)


func _add(parent: Control, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(380, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(cb)
	parent.add_child(b)
	_buttons[label] = b
