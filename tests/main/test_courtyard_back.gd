extends GutTest
## Review #7: Start (pause) and Esc (ui_cancel) both work: release a captured mouse first,
## otherwise go back. Routing is turned off in the test; we watch the signal.

const COURTYARD := preload("res://scenes/main/courtyard_test.tscn")


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)


func test_start_and_esc_both_request_back() -> void:
	for action: StringName in [&"pause", &"ui_cancel"]:
		var scene: Node = COURTYARD.instantiate()
		scene.set(&"auto_route", false)
		add_child_autofree(scene)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		watch_signals(scene)
		_press(action)
		await wait_process_frames(3)
		assert_signal_emit_count(scene, "back_requested", 1, "%s → back" % action)
