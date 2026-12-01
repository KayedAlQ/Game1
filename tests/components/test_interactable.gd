extends GutTest
## Interactable focus label + signal, and Humaid's interaction focus.

const INTERACTABLE: PackedScene = preload("res://scenes/components/interactable.tscn")
const HUMAID: PackedScene = preload("res://scenes/player/humaid.tscn")


func _make() -> Interactable:
	var it := INTERACTABLE.instantiate() as Interactable
	add_child_autofree(it)
	return it


func test_focus_toggles_label() -> void:
	var it := _make()
	var label: Label3D = it.get_node("Label3D")
	assert_false(label.visible, "hidden by default")
	it.set_focused(true)
	assert_true(label.visible)
	assert_true(it.is_focused())
	it.set_focused(false)
	assert_false(label.visible)


func test_label_text() -> void:
	var it := _make()
	it.prompt_text = "Open it"
	assert_eq((it.get_node("Label3D") as Label3D).text, "[Space] Open it")


func test_interact_emits_with_caller() -> void:
	var it := _make()
	watch_signals(it)
	var who := Node.new()
	add_child_autofree(who)
	it.interact(who)
	assert_signal_emitted_with_parameters(it, "interacted", [who])


func test_humaid_focuses_nearby_only() -> void:
	var it := _make()
	it.position = Vector3(0, 0.9, 1.0)
	var humaid := HUMAID.instantiate() as HumaidController
	add_child_autofree(humaid)
	await wait_physics_frames(4)
	assert_eq(humaid.focused_interactable(), it, "near → focused")
	assert_true(it.is_focused())
	it.position = Vector3(0, 0.9, 12.0)
	await wait_physics_frames(4)
	assert_null(humaid.focused_interactable(), "far → none")
	assert_false(it.is_focused())



# --- M03 Codex review regressions ---

func _wall(pos: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	wall.add_child(cs)
	wall.position = pos
	add_child_autofree(wall)


func _humaid_near(it: Interactable) -> HumaidController:
	it.position = Vector3(0, 0.9, -1.2)
	var humaid := HUMAID.instantiate() as HumaidController
	add_child_autofree(humaid)
	return humaid


func test_no_focus_through_a_wall() -> void:
	# Review #8.
	var it := _make()
	var humaid := _humaid_near(it)
	_wall(Vector3(0, 1.5, -0.6), Vector3(4, 3, 0.1))
	await wait_physics_frames(4)
	assert_null(humaid.focused_interactable(), "wall blocks the prompt")


func test_disabling_input_clears_focus() -> void:
	# Review #9.
	var it := _make()
	var humaid := _humaid_near(it)
	await wait_physics_frames(4)
	assert_eq(humaid.focused_interactable(), it)
	humaid.input_enabled = false
	await wait_physics_frames(2)
	assert_null(humaid.focused_interactable())
	assert_false(it.is_focused(), "prompt hidden while input is off")


func test_one_press_activates_exactly_once_and_is_consumed() -> void:
	# Review #9.
	var it := _make()
	var humaid := _humaid_near(it)
	await wait_physics_frames(4)
	watch_signals(it)
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(3)
	assert_signal_emit_count(it, "interacted", 1)
	humaid.input_enabled = false
	Input.parse_input_event(ev)
	await wait_process_frames(3)
	assert_signal_emit_count(it, "interacted", 1, "no activation while input is off")


func test_prompt_shows_active_device_binding() -> void:
	var it := _make()
	InputHints.set_device(InputHints.GAMEPAD)
	assert_string_starts_with(it.prompt_label().text, "(A)")
	InputHints.set_device(InputHints.KEYBOARD)
	assert_string_starts_with(it.prompt_label().text, "[Space]")
