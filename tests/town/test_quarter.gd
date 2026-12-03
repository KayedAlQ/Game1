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


func test_the_board_shows_the_seal_people_and_checklist() -> void:
	assert_not_null(town.find_child("QuarterBoardPoint", true, false))
	town.open_quarter_board()
	var menu: TownMenu = town.menu
	assert_eq(menu.title_text(), "Fereej al-Bir — the Well quarter")
	assert_string_contains(menu.body_text(), "Seal: Crumbling — 0")
	assert_string_contains(menu.body_text(), "People: 10 living here")
	assert_string_contains(menu.body_text(), "Looking for work: Rashid, Noura, Saeed, Salem, Fatima, Hilal.")
	assert_true(menu.press("The checklist"))
	assert_string_contains(menu.body_text(), "[x] No one waiting for a home.")
	assert_string_contains(menu.body_text(), "[  ] Ustad Juma: A workshop on the street")
	assert_string_contains(menu.body_text(), "[  ] ?????", "the hidden goal before the drawing")
	menu.close()


func test_people_page_and_giving_work() -> void:
	GameState.data["town"]["plots"]["fb_plot_5"] = "workshop"
	town.open_quarter_board()
	var menu: TownMenu = town.menu
	assert_true(menu.press("People"))
	assert_true(menu.press("Salem — Coral-stone house · mends fishing nets"))
	assert_true(menu.press("Choose work"))
	assert_true(menu.press("Workshop — 0 of 3 · their trade"))
	assert_eq(ResidentRules.job_of(GameState.data, "salem"), "fb_plot_5")
	assert_string_contains(menu.status_text(), "Salem starts work.")
	menu.close()
	assert_string_contains(town.message_text(), "Checklist ✓ A workshop to mend nets in. (bond with Salem +4)")


func test_residents_stand_by_their_homes_and_can_be_talked_to() -> void:
	var salem: Node = town.find_child("Resident_salem", true, false)
	assert_not_null(salem)
	assert_eq((salem.get_node("Talk") as Interactable).prompt_text, "Talk to Salem")
	(salem.get_node("Talk") as Interactable).interact(null)
	assert_true(town.menu.is_open())
	assert_string_contains(town.menu.title_text(), "Salem — mends fishing nets")
	assert_string_contains(town.menu.body_text(), "Wishes for: A workshop to mend nets in.")
	town.menu.close()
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
