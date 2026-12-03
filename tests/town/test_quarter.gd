extends GutTest
## M12 in town: the quarter board (district view, checklist, people), talking to residents, the
## blueprint overlay, arrivals and checklist messages; the old drawing in Layer 1.

const TOWN := preload("res://scenes/town/al_nadra.tscn")

var town: Node


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	Calendar.route_game_over = false
	Calendar.clear_failure()
	GameState.data["calendar"]["day"] = 33
	GameState.data["town"]["clock"] = {"day": 33, "slot": "morning"}
	town = TOWN.instantiate()
	town.set(&"auto_route", false)
	add_child_autofree(town)


func after_each() -> void:
	get_tree().paused = false
	SceneRouter.navigate = true
	Calendar.route_game_over = true
	Calendar.clear_failure()
	GameState.reset()


func _has(texts: PackedStringArray, part: String) -> bool:
	for t: String in texts:
		if t.contains(part):
			return true
	return false


func test_the_board_is_cards_seal_water_people() -> void:
	assert_not_null(town.find_child("QuarterBoardPoint", true, false))
	town.open_quarter_board()
	var board: QuarterBoard = town.quarter
	assert_true(board.is_open())
	assert_true(get_tree().paused)
	var t: PackedStringArray = board.texts()
	assert_true(_has(t, "SEAL") and _has(t, "Crumbling"))
	assert_true(_has(t, "WATER") and _has(t, "0 / 3"))
	assert_true(_has(t, "LOOKING FOR WORK"))
	assert_true(_has(t, "Salem"), "a round badge with the name")
	board.close()
	assert_false(get_tree().paused)


func test_checklist_notes() -> void:
	town.open_quarter_board()
	var board: QuarterBoard = town.quarter
	assert_true(board.press("tab:checklist"))
	var t: PackedStringArray = board.texts()
	assert_true(_has(t, "No one waiting for a home.") and _has(t, "✓ done"))
	assert_true(_has(t, "A workshop on the street"))
	assert_true(_has(t, "?????"), "the hidden goal before the drawing")
	board.close()


func test_everyone_starts_without_work_and_their_profile_says_what_suits_them() -> void:
	assert_eq(ResidentRules.jobless(GameState.data).size(), 8, "everyone, the mason and the falaj keeper too (Kayed)")
	town.talk_to("salem")
	var board: QuarterBoard = town.quarter
	var t: PackedStringArray = board.texts()
	assert_true(_has(t, "Suits work: a workshop"))
	assert_true(_has(t, "Home: a family house"))
	assert_true(_has(t, "Likes living near: workshop"))
	board.close()


func test_nothing_is_built_until_ustad_juma_is_taken_on() -> void:
	var st: Dictionary = GameState.data
	st["storage"] = {"coral_stone": 9, "old_timber": 9}
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.give_word(st, "fb_plot_3", [])
	ConstructionRules.try_start(st)
	assert_false(st["town"]["works"].has("fb_plot_3"))
	assert_string_contains(TownRules.waiting_reason(st, "fb_plot_3"), "Ustad Juma isn't working as the quarter's builder yet")
	town.talk_to("juma")
	assert_true(town.quarter.press("Ask him to be the quarter's builder"))
	town.quarter.close()
	town.open_quarter_board()
	assert_true(town.quarter.press("tab:people"))
	assert_true(town.quarter.press("Hamdan"))
	assert_false(town.quarter.press("Ask him"), "a trade is asked for in person, not from the board")
	assert_eq(ResidentRules.job_of(st, "juma"), "builder")
	assert_true(st["town"]["works"].has("fb_plot_3"), "taken on: he starts the waiting house")
	town.quarter.close()


func test_people_cards_and_giving_work() -> void:
	GameState.data["town"]["plots"]["fb_plot_5"] = "workshop"
	town.open_quarter_board()
	var board: QuarterBoard = town.quarter
	assert_true(board.press("tab:people"))
	assert_true(_has(board.texts(), "needs work · suits a workshop"))
	assert_true(board.press("Salem"))
	# M12 playtest 3 (Kayed): "we shouldn't be able to give jobs at the board — you have to find and
	# talk to them." The board only reads; it says where to find them.
	assert_false(board.press("Choose work"), "no work from the board")
	assert_false(board.press("Choose a home"), "no home from the board")
	assert_true(_has(board.texts(), "To give Salem a home or work, find them and talk to them: by the door of the"))
	board.close()
	town.talk_to("salem")
	assert_true(board.press("Choose work"))
	assert_true(board.press("Workshop  0/3  · their trade"))
	assert_eq(ResidentRules.job_of(GameState.data, "salem"), "fb_plot_5")
	assert_eq(board.status_text(), "Salem starts work.")
	board.close()
	assert_string_contains(town.message_text(), "Checklist ✓ A workshop to mend nets in. (bond with Salem +4)")


func test_residents_stand_by_their_homes_and_can_be_talked_to() -> void:
	var salem: Node = town.find_child("Resident_salem", true, false)
	assert_not_null(salem)
	assert_eq((salem.get_node("Talk") as Interactable).prompt_text, "Talk to Salem")
	(salem.get_node("Talk") as Interactable).interact(null)
	assert_true(town.quarter.is_open())
	assert_true(_has(town.quarter.texts(), "Wishes for: A workshop to mend nets in."))
	town.quarter.close()
	assert_not_null(town.find_child("UstadJuma", true, false).get_node("Talk"), "the leads can be talked to too")


func test_khalfan_comes_home_and_waits_in_the_square() -> void:
	GameState.data["flags"]["person_khalfan"] = "home"
	town.sync()
	assert_true(GameState.data["town"]["residents"].has("khalfan"))
	assert_not_null(town.find_child("Resident_khalfan", true, false))


func test_blueprints_toggle() -> void:
	assert_false(town.overlay.visible)
	assert_true(town.toggle_blueprints())
	assert_not_null(town.overlay.find_child("GhostLabel_fb_plot_5", true, false))
	assert_false(town.toggle_blueprints())


func test_old_drawing_reveals_the_hidden_goal() -> void:
	var l1: Node = load("res://scenes/dungeon/layer_1/section_a.tscn").instantiate()
	l1.set(&"auto_route", false)
	add_child_autofree(l1)
	await wait_frames(2)
	assert_not_null(l1.find_child("OldDrawingLook", true, false))
	l1.call(&"look_at_old_drawing")
	assert_true(GameState.get_flag(&"found_old_drawing_palms", false))
	var it: ChecklistItemDef = ResidentData.item("hidden_palms")
	assert_eq(ChecklistRules.display_text(GameState.data, it), it.text)
