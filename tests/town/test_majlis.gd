extends GutTest
## M13 in town: the ruined majlis, rebuilding it, going in in the evening, sitting with someone, quiet
## evenings, the guest list, resting until evening at home (design/gdd/majlis-bonds.md AC5–AC10, AC19).

const TOWN := preload("res://scenes/town/al_nadra.tscn")

var town: Node


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	Calendar.route_game_over = false
	Calendar.clear_failure()
	GameState.data["calendar"]["day"] = 3
	GameState.data["town"]["clock"] = {"day": 3, "slot": "morning"}
	town = TOWN.instantiate()
	town.set(&"auto_route", false)
	add_child_autofree(town)


func after_each() -> void:
	get_tree().paused = false
	SceneRouter.navigate = true
	Calendar.route_game_over = true
	Calendar.clear_failure()
	GameState.reset()


func _rebuilt_in_the_evening() -> void:
	GameState.data["town"]["plots"][MajlisRules.PLOT] = MajlisRules.BUILDING
	GameState.data["calendar"]["slot"] = "evening"
	GameState.data["town"]["clock"] = {"day": 3, "slot": "evening"}
	town.sync()


func _talk() -> MajlisTalk:
	return town.majlis_talk


func test_the_majlis_lies_in_ruins_on_the_square() -> void:
	var v: PlotView = town.plot_view(MajlisRules.PLOT)
	assert_eq(v.plot_prompt(), "The ruined majlis (plan its rebuilding)")
	assert_not_null(v.find_child("RuinWallBack", true, false), "broken walls, not an empty lot")
	town.open_plot(MajlisRules.PLOT)
	assert_true(town.menu.is_open(), "planned like any building")
	town.menu.close()


func test_no_sitting_before_it_is_rebuilt_or_outside_the_evening() -> void:
	assert_eq(town.enter_majlis(), "The majlis is still in ruins.")
	GameState.data["town"]["plots"][MajlisRules.PLOT] = MajlisRules.BUILDING
	town.sync()
	assert_eq(town.enter_majlis(), "The majlis gathers in the evening.")
	assert_false(town.in_majlis)


func test_sit_with_mahra_in_the_evening() -> void:
	_rebuilt_in_the_evening()
	town.open_plot(MajlisRules.PLOT) # the majlis door
	assert_true(town.in_majlis)
	assert_string_contains(_talk().guest_list_text(), "Mahra — Stranger · 0 (10 to Known)  ✦")
	assert_not_null(town.majlis_room.guest_node("umm_saif"))
	assert_not_null(town.majlis_room.guest_node("salem"), "residents gather too (Kayed)")
	assert_eq(town.sit_with("mahra"), "")
	assert_true(_talk().is_open())
	assert_eq(_talk().talk["id"], "mahra_01")
	while _talk().phase() == &"lines":
		assert_true(_talk().press("Continue"))
	assert_true(_talk().press("Could I help in the groves sometime?"))
	while _talk().phase() == &"reply":
		assert_true(_talk().press("Continue"))
	assert_eq(_talk().phase(), &"result")
	assert_eq(BondRules.points(GameState.data, "mahra"), 5, "G_sit 2 + 3")
	assert_eq(Calendar.slot(), &"night", "the evening is spent when the sitting ends")
	assert_true(_has(_talk().texts(), "Stranger · 5 (5 to Known)  (+5)"))
	_talk().close()
	assert_eq(town.sit_with("umm_saif"), "The majlis gathers in the evening.", "one sitting a day")
	assert_true(_has(PackedStringArray([_talk().guest_list_text()]), "the gathering is over"))


func test_backing_out_costs_nothing() -> void:
	_rebuilt_in_the_evening()
	town.enter_majlis()
	town.sit_with("umm_saif")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	_talk()._unhandled_input(esc)
	assert_false(_talk().is_open())
	assert_eq(Calendar.slot(), &"evening")
	assert_eq(BondRules.points(GameState.data, "umm_saif"), 0)
	assert_eq(MajlisRules.next_talk(GameState.data, "umm_saif")["id"], "umm_saif_01", "still unseen")


func test_a_quiet_evening_with_a_resident() -> void:
	_rebuilt_in_the_evening()
	town.enter_majlis()
	town.sit_with("salem")
	assert_true(_has(_talk().texts(), "Salem"))
	while _talk().phase() != &"result":
		assert_true(_talk().press("Continue"))
	assert_eq(BondRules.points(GameState.data, "salem"), 1, "a small gain")
	assert_eq(Calendar.slot(), &"night")


func test_leaving_is_free_and_puts_humaid_outside_the_door() -> void:
	_rebuilt_in_the_evening()
	town.enter_majlis()
	town.leave_majlis()
	assert_false(town.in_majlis)
	assert_eq(Calendar.slot(), &"evening")
	assert_almost_eq((town.get_node("%Humaid") as Node3D).global_position.x, 14.6, 0.5, "on the square by the door")


func test_rest_until_evening_at_home() -> void:
	assert_true(Calendar.rest_until_evening())
	assert_eq(Calendar.slot(), &"evening")
	assert_false(Calendar.rest_until_evening(), "already evening")


func _has(texts: PackedStringArray, part: String) -> bool:
	for t: String in texts:
		if t.contains(part):
			return true
	return false
