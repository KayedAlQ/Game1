extends SceneTree
## Flow smoke test: boots the CONFIGURED main scene (run/main_scene), presses the
## Perf button, checks the perf scene loaded, sends ui_cancel, checks we're back.
## Prints "FLOW OK" and exits 0, or exits 1 with "FLOW FAIL: …".

var _step: int = 0
var _wait: int = 0


func _initialize() -> void:
	var main: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if main.is_empty() or change_scene_to_file(main) != OK:
		_fail("cannot open main scene '%s'" % main)


func _process(_delta: float) -> bool:
	_wait += 1
	if _wait < 10:
		return false
	_wait = 0
	match _step:
		0:
			_expect("Boot")
			var button: Button = current_scene.get_node_or_null("%PerfButton")
			if button == null:
				_fail("PerfButton missing")
				return false
			button.pressed.emit()
		1:
			_expect("PerfBaseline")
			var ev := InputEventAction.new()
			ev.action = &"ui_cancel"
			ev.pressed = true
			Input.parse_input_event(ev)
		2:
			_expect("Boot")
			print("FLOW OK")
			quit(0)
	_step += 1
	return false


func _expect(scene_name: String) -> void:
	if current_scene == null or current_scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, current_scene.name if current_scene else "null"])


func _fail(msg: String) -> void:
	push_error("FLOW FAIL: " + msg)
	print("FLOW FAIL: " + msg)
	quit(1)
