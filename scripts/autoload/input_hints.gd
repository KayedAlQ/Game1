extends Node
## Tracks the last-used input device and gives button hints for prompts ("[E]" vs "(A)").

signal device_changed(device: StringName)

const KEYBOARD: StringName = &"keyboard"
const GAMEPAD: StringName = &"gamepad"
const STICK_THRESHOLD: float = 0.4

## action → [keyboard hint, gamepad hint] (Xbox layout)
const HINTS: Dictionary = {
	&"interact": ["[Space]", "(A)"],
	&"strike": ["[Space/Click]", "(A)"], ## same button as interact when nothing is in focus
	&"run": ["[Shift]", "(RB)"],
	&"build": ["[B]", "(Y)"],
	&"inventory": ["[I]", "(Back)"],
	&"pause": ["[Esc]", "(Start)"],
	&"cam_recenter": ["[R]", "(R3)"],
}

var device: StringName = KEYBOARD


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		set_device(GAMEPAD)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > STICK_THRESHOLD:
		set_device(GAMEPAD)
	elif event is InputEventKey or event is InputEventMouseButton:
		set_device(KEYBOARD)


func set_device(d: StringName) -> void:
	if d == device:
		return
	device = d
	device_changed.emit(d)


## Hint for `action` on the current device, e.g. "[E]" or "(A)".
func hint(action: StringName) -> String:
	var pair: Array = HINTS.get(action, ["", ""])
	return pair[1] if device == GAMEPAD else pair[0]
