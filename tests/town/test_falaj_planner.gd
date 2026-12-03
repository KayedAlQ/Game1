extends GutTest
## M11 step 3: Hamdan's planner in the town — drag a channel, piece list, undo, crates in the world,
## Hamdan digs, water shows on buildings (falaj-routing.md R4, R6, R7).

const TOWN := preload("res://scenes/town/al_nadra.tscn")

var town: Node
var planner: FalajPlanner


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	SceneRouter.navigate = false
	Calendar.route_game_over = false
	Calendar.clear_failure()
	GameState.data["calendar"]["day"] = 33
	GameState.data["town"]["clock"] = {"day": 33, "slot": "morning"}
	GameState.data["storage"] = {"coral_stone": 40, "old_timber": 40, "rope": 40, "iron_nails": 40}
	town = TOWN.instantiate()
	town.set(&"auto_route", false)
	add_child_autofree(town)
	planner = town.planner


func after_each() -> void:
	if planner and planner.is_open():
		planner.close()
	get_tree().paused = false
	SceneRouter.navigate = true
	Calendar.route_game_over = true
	Calendar.clear_failure()
	GameState.reset()


## Drags from `a` to `b` with the cursor (cell by cell, as the mouse or stick would).
func _drag(a: Vector2i, b: Vector2i) -> Dictionary:
	planner.set_cursor(a)
	planner.begin_drag()
	planner.set_cursor(b)
	return planner.end_drag()


func test_the_board_and_hamdan_are_by_the_falaj_head() -> void:
	assert_not_null(town.find_child("PlanningBoardPoint", true, false))
	assert_not_null(town.find_child("Hamdan", true, false))
	assert_not_null(town.find_child("FalajHead", true, false))


func test_opening_the_planner_pauses_and_owns_input() -> void:
	town.open_planner()
	assert_true(planner.is_open())
	assert_true(get_tree().paused)
	assert_string_contains(planner.info_text(), "Free ground", "the cursor starts on open ground by the head")
	planner.close()
	assert_false(get_tree().paused)


func test_dragging_plans_one_job_with_a_crate() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 32))
	assert_eq(r["reason"], "")
	assert_true(GameState.data["town"]["plans"].has(r["key"]))
	assert_string_contains(planner.status_text(), "Planned: channel (5 cells)")
	assert_not_null(town.falaj_view.crate_point(r["key"]), "a crate at the start of the channel")


func test_a_fast_mouse_still_lays_every_cell() -> void:
	town.open_planner()
	planner.set_cursor(Vector2i(7, 36))
	planner.begin_drag()
	planner.set_cursor(Vector2i(7, 31)) # one jump of five cells
	var r: Dictionary = planner.end_drag()
	assert_eq((GameState.data["town"]["plans"][r["key"]]["falaj"]["cells"] as Dictionary).size(), 6)


func test_stepping_back_shortens_the_stroke() -> void:
	town.open_planner()
	planner.set_cursor(Vector2i(7, 36))
	planner.begin_drag()
	planner.set_cursor(Vector2i(7, 33))
	planner.set_cursor(Vector2i(7, 34))
	var r: Dictionary = planner.end_drag()
	assert_eq((GameState.data["town"]["plans"][r["key"]]["falaj"]["cells"] as Dictionary).size(), 3)


func test_undo_removes_the_last_stroke() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 32))
	planner.undo()
	assert_false(GameState.data["town"]["plans"].has(r["key"]))


func test_piece_menu_makes_a_gate() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 32))
	planner.set_cursor(Vector2i(7, 34))
	planner.open_piece_menu()
	assert_true(town.menu.press("Sluice gate"))
	assert_eq(GameState.data["town"]["plans"][r["key"]]["falaj"]["cells"]["7,34"]["k"], "g")


func test_hamdan_digs_and_houses_beside_it_turn_wet() -> void:
	town.open_planner()
	# Down the street from the head to beside the east house on plot 8 (cells 10–12 × 32–34).
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 33))
	var r2: Dictionary = _drag(Vector2i(7, 33), Vector2i(9, 33))
	planner.close()
	for key: String in [r["key"], r2["key"]]:
		town.fill_crate(key)
		assert_eq(town.give_word(key, []), "")
	assert_eq(town.plot_view("fb_plot_8").water_state(), "dry", "no water yet")
	Calendar.sleep()
	Calendar.sleep()
	Calendar.sleep()
	assert_true(GameState.data["town"]["works"].is_empty(), "both channels dug")
	assert_eq(town.plot_view("fb_plot_8").water_state(), "wet", "the elder's house beside it is watered")
	assert_eq(town.plot_view("fb_plot_1").water_state(), "dry", "far away: still dry")


func test_the_crate_in_the_world_opens_the_crate_menu() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 34))
	planner.close()
	town.falaj_view.crate_point(r["key"]).interact(null)
	assert_true(town.menu.is_open())
	assert_string_contains(town.menu.title_text(), "Site crate: channel (3 cells)")
	assert_true(town.menu.press("Fill from the storeroom"))
	assert_true(town.menu.press("Give Hamdan the word"))
	assert_true(town.menu.press("Give the word"))
	assert_true(GameState.data["town"]["works"].has(r["key"]))
	town.menu.close()


# --- self-playtest fixes (M11) ---------------------------------------------------------------------

func _motion_to(cell: Vector2i) -> Vector2:
	var cam: Camera3D = planner.get_node("PlannerCamera")
	return cam.unproject_position(FalajGrid.cell_center(planner.district, cell))


func _move_mouse(screen: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = screen
	planner._unhandled_input(e)


func test_with_the_mouse_the_ground_never_slides_under_a_still_pointer() -> void:
	town.open_planner()
	await wait_frames(5)
	var at: Vector2 = _motion_to(Vector2i(7, 30))
	_move_mouse(at)
	assert_eq(planner.cursor, Vector2i(7, 30))
	await wait_frames(30) # the old camera chased the cursor here
	_move_mouse(at) # the same pointer position
	assert_eq(planner.cursor, Vector2i(7, 30), "still the same cell: the camera held still")


func test_humaid_stands_still_and_his_prompts_hide_in_the_planner() -> void:
	var h: HumaidController = town.get_node("%Humaid")
	town.open_planner()
	assert_false(h.input_enabled)
	assert_null(h.focused_interactable())
	planner.close()
	assert_true(h.input_enabled)


func test_the_gate_choice_is_greyed_out_where_a_gate_cant_go() -> void:
	town.open_planner()
	_drag(Vector2i(7, 37), Vector2i(7, 32))
	planner.set_cursor(Vector2i(7, 32)) # the dead end
	planner.open_piece_menu()
	var gate: Button = town.menu.buttons().filter(func(b: Button) -> bool: return b.text.begins_with("Sluice gate"))[0]
	assert_true(gate.disabled)
	assert_string_contains(gate.text, "only on a straight run")
	town.menu.close()


func test_erase_drag_rubs_out_planned_cells() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 31)) # 36..31
	planner.set_cursor(Vector2i(7, 31))
	planner.begin_erase()
	planner.set_cursor(Vector2i(7, 33))
	planner.end_erase()
	assert_eq((GameState.data["town"]["plans"][r["key"]]["falaj"]["cells"] as Dictionary).size(), 3)
	assert_string_contains(planner.status_text(), "Erased")


func test_piece_menu_removes_one_planned_piece() -> void:
	town.open_planner()
	var r: Dictionary = _drag(Vector2i(7, 37), Vector2i(7, 32))
	planner.set_cursor(Vector2i(7, 32))
	planner.open_piece_menu()
	assert_true(town.menu.press("Remove this piece"))
	assert_eq((GameState.data["town"]["plans"][r["key"]]["falaj"]["cells"] as Dictionary).size(), 4)
