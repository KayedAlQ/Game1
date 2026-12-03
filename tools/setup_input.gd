extends SceneTree
## Writes the game's input map into project.godot (re-run after editing this list).
## Usage: godot --headless --path . -s tools/setup_input.gd
## Keyboard uses PHYSICAL keys (works on AZERTY etc.). Gamepad = Xbox layout.

func _initialize() -> void:
	var map: Dictionary = {
		"move_forward": [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)],
		"move_back": [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)],
		"move_left": [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)],
		"run": [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK), _button(JOY_BUTTON_RIGHT_SHOULDER)],
		# One action button (M06 playtest): uses what Humaid faces, otherwise swings the hammer.
		"interact": [_key(KEY_SPACE), _key(KEY_E), _mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_A)],
		"build": [_key(KEY_B), _button(JOY_BUTTON_Y)], # free building in the dungeon (M08 playtest)
		"inventory": [_key(KEY_I), _button(JOY_BUTTON_BACK)], # the bag (M09)
		"undo": [_key(KEY_Z), _key(KEY_BACKSPACE), _button(JOY_BUTTON_X)], # falaj planner: undo the last stroke (M11)
		"erase": [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_X), _button(JOY_BUTTON_LEFT_SHOULDER)], # falaj planner: rub out planned channel (M11 playtest)
		"cam_left": [_axis(JOY_AXIS_RIGHT_X, -1.0)],
		"cam_right": [_axis(JOY_AXIS_RIGHT_X, 1.0)],
		"cam_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		"cam_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		"cam_recenter": [_key(KEY_R), _button(JOY_BUTTON_RIGHT_STICK)],
		"cam_zoom_in": [_wheel(MOUSE_BUTTON_WHEEL_UP), _button(JOY_BUTTON_DPAD_UP)],
		"cam_zoom_out": [_wheel(MOUSE_BUTTON_WHEEL_DOWN), _button(JOY_BUTTON_DPAD_DOWN)],
		"pause": [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)],
	}
	for action: String in map:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.15, "events": map[action]})
	for retired: String in ["strike"]: # merged into "interact" (M06 playtest)
		if ProjectSettings.has_setting("input/" + retired):
			ProjectSettings.set_setting("input/" + retired, null)
	# Menus & battle use Godot's built-in ui_* actions. Keep their defaults (arrows, Enter/Space,
	# Esc, D-pad, stick) and ADD WASD so menus work from the movement keys (M05 playtest).
	var ui_extra: Dictionary = {
		"ui_up": [_key(KEY_W)], "ui_down": [_key(KEY_S)],
		"ui_left": [_key(KEY_A)], "ui_right": [_key(KEY_D)],
	}
	for action: String in ui_extra:
		var events: Array = InputMap.action_get_events(action).duplicate()
		for e: InputEvent in ui_extra[action]:
			var already: bool = false
			for have: InputEvent in events:
				if have is InputEventKey and (have as InputEventKey).physical_keycode == (e as InputEventKey).physical_keycode:
					already = true
			if not already:
				events.append(e)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.5, "events": events})
	var err: Error = ProjectSettings.save()
	print("INPUT MAP %s (%d actions + WASD on ui_*)" % [error_string(err), map.size()])
	quit(0 if err == OK else 1)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _button(b: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	return e


func _mouse(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e


func _wheel(b: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b
	return e
