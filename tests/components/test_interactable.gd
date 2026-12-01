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
	assert_eq((it.get_node("Label3D") as Label3D).text, "[E] Open it")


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
