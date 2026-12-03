extends GutTest
## M07 scenes: calendar HUD text, calendar test buttons, game-over rewind, the Well in town.

const CAL_TEST := preload("res://scenes/main/calendar_test.tscn")
const GAME_OVER := preload("res://scenes/main/game_over.tscn")
const COURTYARD := preload("res://scenes/main/courtyard_test.tscn")
const DIR := "user://test_saves_cal_scenes"


func before_each() -> void:
	GameState.reset()
	SaveService.save_dir = DIR
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.route_game_over = false
	Calendar.clear_failure()


func after_each() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	Calendar.route_game_over = true
	Calendar.clear_failure()
	get_tree().paused = false
	GameState.reset()


func _hud(n: Node) -> CalendarHud:
	for c in n.get_children():
		if c is CalendarHud:
			return c
	return null


func test_hud_reads_the_calendar_and_follows_time() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	var hud := _hud(s)
	assert_eq(hud.date_text(), "1 Sep · Morning")
	assert_eq(hud.moon_text(), "Full moon in 44 days")
	(s.call(&"button", "Next slot") as Button).pressed.emit()
	assert_eq(hud.date_text(), "1 Sep · Afternoon")
	(s.call(&"button", "Sleep until tomorrow") as Button).pressed.emit()
	assert_eq(hud.date_text(), "2 Sep · Morning")


func test_calendar_test_shows_the_summer_rule() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	(s.call(&"button", "Next slot") as Button).pressed.emit() # afternoon, September
	(s.call(&"button", "Work outdoors (1 slot)") as Button).pressed.emit()
	assert_string_contains(s.call(&"message"), "Too hot")
	assert_eq(Calendar.slot(), &"afternoon", "nothing spent")


func test_hud_counts_down_to_the_moon() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	(s.call(&"button", "Jump to 2 days before the moon") as Button).pressed.emit()
	assert_eq(_hud(s).moon_text(), "Full moon in 2 days")
	Calendar.sleep()
	assert_eq(_hud(s).moon_text(), "Full moon tomorrow")
	Calendar.sleep()
	assert_eq(_hud(s).moon_text(), "Full moon tonight!")


func test_game_over_for_the_moon_offers_rewind_to_the_week() -> void:
	GameState.data["calendar"]["day"] = 43
	Calendar.autosave()
	GameState.data["calendar"]["day"] = 46
	Calendar.set_game_over_reason(&"moon")
	var g: Control = GAME_OVER.instantiate()
	add_child_autofree(g)
	assert_eq((g.get_node("%Title") as Label).text, "The Well takes what it holds.")
	var rewind: Button = g.call(&"rewind_button")
	assert_true(rewind.visible)
	rewind.pressed.emit()
	assert_eq(Calendar.day(), 43, "woke at the start of the week")


func test_game_over_without_a_rewind_point_hides_the_button() -> void:
	var g: Control = GAME_OVER.instantiate()
	add_child_autofree(g)
	assert_false((g.call(&"rewind_button") as Button).visible)


func test_the_well_refuses_in_the_evening_and_opens_in_the_morning() -> void:
	var c: Node = COURTYARD.instantiate()
	c.set(&"auto_route", false)
	add_child_autofree(c)
	watch_signals(c)
	GameState.data["calendar"]["slot"] = "evening"
	c.call(&"go_down_the_well")
	assert_signal_not_emitted(c, "well_entered")
	GameState.data["calendar"]["slot"] = "morning"
	c.call(&"go_down_the_well")
	assert_signal_emitted(c, "well_entered")


func test_the_well_refuses_in_the_afternoon_with_a_readable_message() -> void:
	# Kayed 2026-12-03: delves start in the morning only.
	var c: Node = COURTYARD.instantiate()
	c.set(&"auto_route", false)
	add_child_autofree(c)
	watch_signals(c)
	GameState.data["calendar"]["slot"] = "afternoon"
	c.call(&"go_down_the_well")
	assert_signal_not_emitted(c, "well_entered")
	assert_eq((c.get_node("%MessageLabel") as Label).text, "The Well is entered in the morning.")


func test_calendar_test_well_button_refuses_in_the_afternoon() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	(s.call(&"button", "Next slot") as Button).pressed.emit() # afternoon
	(s.call(&"button", "Go down the Well?") as Button).pressed.emit()
	assert_eq(s.call(&"message"), "The Well is entered in the morning.")


func test_courtyard_places_humaid_from_a_load_made_elsewhere() -> void:
	GameState.data["player"] = {"scene": "res://scenes/main/courtyard_test.tscn", "position": [3, 0.05, -2], "yaw": 1.0}
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	var c: Node = COURTYARD.instantiate()
	c.set(&"auto_route", false)
	add_child_autofree(c)
	await wait_physics_frames(2)
	var h := c.get_node("%Humaid") as Node3D
	assert_lt(h.global_position.distance_to(Vector3(3, 0.05, -2)), 0.2)
	assert_true(SceneRouter.pending_return().is_empty(), "consumed")


func test_humaid_can_focus_the_well_and_go_down() -> void:
	# M07 playtest: the Well's focus point sat on the rim, so the line-of-sight ray always hit the
	# well itself and it could never be used.
	var c: Node = COURTYARD.instantiate()
	c.set(&"auto_route", false)
	add_child_autofree(c)
	var h := c.get_node("%Humaid") as HumaidController
	h.global_position = Vector3(0, 0.05, 1.8)
	await wait_physics_frames(6)
	var it: Interactable = h.focused_interactable()
	assert_not_null(it, "the Well is in focus next to it")
	assert_eq(it.prompt_text if it else "", "Go down the Well")
	watch_signals(c)
	h.do_action()
	assert_signal_emitted(c, "well_entered")



# --- M07 review --------------------------------------------------------------------------

func test_calendar_test_is_a_sandbox() -> void:
	GameState.data["calendar"]["day"] = 20
	GameState.set_flag(&"real_progress", true)
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child(s)
	assert_eq(Calendar.day(), 1, "starts fresh")
	assert_ne(SaveService.save_dir, DIR, "saves go to the sandbox")
	(s.call(&"button", "Skip 7 days (montage)") as Button).pressed.emit()
	(s.call(&"button", "Mark the moon's task done") as Button).pressed.emit()
	s.free()
	assert_eq(Calendar.day(), 20, "real day back")
	assert_true(GameState.get_flag(&"real_progress", false), "real flags back")
	assert_false(Calendar.is_moon_done(), "the sandbox's 'done' didn't leak")
	assert_eq(SaveService.save_dir, DIR, "real save folder back")
	assert_false(FileAccess.file_exists(SaveService.slot_path(SaveService.AUTOSAVE_SLOT)), "real rewind slot untouched")


func test_calendar_test_missed_moon_shows_panel_and_rewinds_in_sandbox() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	(s.call(&"button", "Jump to 2 days before the moon") as Button).pressed.emit()
	for i in 3:
		(s.call(&"button", "Sleep until tomorrow") as Button).pressed.emit()
	assert_true(s.call(&"game_over_shown"))
	(s.call(&"rewind_button") as Button).pressed.emit()
	assert_false(s.call(&"game_over_shown"))
	assert_false(Calendar.has_failed())
	assert_eq(Calendar.day(), 43, "woke at that week's start")


func test_hud_refreshes_when_the_moon_task_is_done() -> void:
	var s: Node = CAL_TEST.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	Calendar.mark_moon_done() # no time change at all
	assert_eq(_hud(s).moon_text(), "The moon's task is done")


func test_game_over_reason_is_consumed_on_arrival() -> void:
	Calendar.set_game_over_reason(&"moon")
	var g: Control = GAME_OVER.instantiate()
	add_child_autofree(g)
	assert_eq(Calendar.take_game_over_reason(), &"", "consumed by the game-over scene")
