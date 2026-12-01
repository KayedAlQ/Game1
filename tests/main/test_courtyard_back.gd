extends GutTest
## Esc and Start (pause) both open the pause menu (releasing a captured mouse); the menu's
## Back button requests going back; pausing again resumes. Routing is off in tests.

const COURTYARD := preload("res://scenes/main/courtyard_test.tscn")


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)


func after_each() -> void:
	get_tree().paused = false


func test_start_and_esc_open_the_pause_menu_and_back_works() -> void:
	for action: StringName in [&"pause", &"ui_cancel"]:
		var scene: Node = COURTYARD.instantiate()
		scene.set(&"auto_route", false)
		add_child_autofree(scene)
		var menu: PauseMenu = scene.get(&"pause_menu")
		watch_signals(scene)
		_press(action)
		await wait_process_frames(3)
		assert_true(menu.is_open(), "%s opens the pause menu" % action)
		assert_true(get_tree().paused, "game paused")
		menu.back_button().pressed.emit()
		await wait_process_frames(2)
		assert_signal_emit_count(scene, "back_requested", 1, "Back → back_requested")
		get_tree().paused = false


func test_pause_again_resumes() -> void:
	var scene: Node = COURTYARD.instantiate()
	scene.set(&"auto_route", false)
	add_child_autofree(scene)
	var menu: PauseMenu = scene.get(&"pause_menu")
	_press(&"pause")
	await wait_process_frames(3)
	_press(&"pause")
	await wait_process_frames(3)
	assert_false(menu.is_open())
	assert_false(get_tree().paused)


func test_freeing_the_scene_while_paused_unpauses() -> void:
	# Review #8: pause ownership ends with the menu.
	var scene: Node = COURTYARD.instantiate()
	scene.set(&"auto_route", false)
	add_child(scene)
	(scene.get(&"pause_menu") as PauseMenu).open()
	assert_true(get_tree().paused)
	scene.free()
	assert_false(get_tree().paused, "next scene won't start frozen")


func _buttons(n: Node, out: Array[String]) -> void:
	if n is Button:
		out.append((n as Button).text)
	for c in n.get_children():
		_buttons(c, out)


func test_pause_menu_cannot_save_but_home_safe_spot_can() -> void:
	var scene: Node = COURTYARD.instantiate()
	scene.set(&"auto_route", false)
	add_child_autofree(scene)
	var labels: Array[String] = []
	_buttons(scene.get(&"pause_menu"), labels)
	assert_false(labels.any(func(t: String) -> bool: return t.begins_with("Save")), "saving only at safe spots")
	assert_true(labels.any(func(t: String) -> bool: return t.begins_with("Load")))
	var home := scene.get_node("SafeSpot") as SafeSpot
	assert_not_null(home, "town has a safe spot (Humaid's home stand-in)")
	assert_false(home.town_exit, "already in town")


func test_sleeping_at_home_is_a_long_rest() -> void:
	GameState.reset()
	var scene: Node = COURTYARD.instantiate()
	scene.set(&"auto_route", false)
	add_child_autofree(scene)
	var humaid: CharacterDef = load("res://data/characters/humaid.tres")
	PartyVitals.set_hp(humaid, 5)
	var home := scene.get_node("SafeSpot") as SafeSpot
	home.menu.open(home.title, home.town_exit)
	assert_eq(home.menu.rest_button().text, "Sleep until tomorrow")
	assert_false(home.menu.town_button().visible)
	home.menu.rest_button().pressed.emit()
	assert_eq(PartyVitals.hp(humaid), humaid.max_hp)
	assert_eq(GameState.data["calendar"]["day"], 2)
	home.menu.close()
	GameState.reset()
