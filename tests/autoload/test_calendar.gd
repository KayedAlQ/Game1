extends GutTest
## Calendar service: time moves through GameState, signals, weekly autosave, moon deadline, rewind.

const DIR := "user://test_saves_calendar"


func before_each() -> void:
	GameState.reset()
	SaveService.save_dir = DIR
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.route_game_over = false


func after_each() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	Calendar.route_game_over = true
	GameState.reset()


func test_starts_day_one_morning_chapter_one() -> void:
	var c: Dictionary = Calendar.current()
	assert_eq(c["day"], 1)
	assert_eq(c["slot"], &"morning")
	assert_eq(c["date"], "1 Sep")
	assert_eq(c["chapter"], &"chapter_1")
	assert_eq(c["days_until_moon"], 44)
	assert_true(c["summer"])


func test_slots_and_days_emit_signals() -> void:
	watch_signals(EventBus)
	Calendar.advance_slot()
	assert_signal_emitted_with_parameters(EventBus, "slot_changed", [&"afternoon"])
	Calendar.advance_slot()
	Calendar.advance_slot()
	Calendar.advance_slot() # night → morning of day 2
	assert_eq(Calendar.day(), 2)
	assert_eq(Calendar.slot(), &"morning")
	assert_signal_emitted_with_parameters(EventBus, "day_advanced", [2])


func test_spend_uses_a_slot_and_respects_rules() -> void:
	assert_eq(Calendar.spend(&"town_indoor"), "")
	assert_eq(Calendar.slot(), &"afternoon")
	assert_ne(Calendar.spend(&"town_outdoor"), "", "summer afternoon outdoors is refused")
	assert_eq(Calendar.slot(), &"afternoon", "a refused action costs nothing")
	assert_eq(Calendar.spend(&"town_indoor"), "")
	assert_eq(Calendar.slot(), &"evening")
	assert_eq(Calendar.spend(&"social"), "")
	assert_eq(Calendar.slot(), &"night")


func test_return_from_dungeon_ends_the_trip_at_evening() -> void:
	Calendar.return_from_dungeon()
	assert_eq(Calendar.day(), 1)
	assert_eq(Calendar.slot(), &"evening")
	Calendar.advance_slot() # night
	Calendar.return_from_dungeon()
	assert_eq(Calendar.slot(), &"night", "never moves time backwards")


func test_sleep_goes_to_next_morning() -> void:
	Calendar.advance_slot()
	Calendar.sleep()
	assert_eq(Calendar.day(), 2)
	assert_eq(Calendar.slot(), &"morning")


func test_weekly_autosave_on_week_start() -> void:
	GameState.data["calendar"]["day"] = 7
	assert_false(Calendar.has_rewind_point())
	Calendar.sleep() # → day 8, a new week
	assert_true(Calendar.has_rewind_point(), "autosaved")
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveService.slot_path(SaveService.AUTOSAVE_SLOT)))
	assert_eq(int(env["state"]["calendar"]["day"]), 8)


func test_no_autosave_mid_week() -> void:
	GameState.data["calendar"]["day"] = 3
	Calendar.sleep()
	assert_false(Calendar.has_rewind_point())


func test_missing_the_moon_triggers_game_over_and_rewind_restores_the_week() -> void:
	GameState.data["calendar"]["day"] = 43
	GameState.data["player"] = {"scene": "res://scenes/main/courtyard_test.tscn", "position": [1, 0, 2], "yaw": 0.0}
	GameState.set_flag(&"progress_marker", "week start")
	assert_eq(Calendar.autosave(), OK) # the week's rewind point
	GameState.set_flag(&"progress_marker", "later")
	watch_signals(Calendar)
	Calendar.sleep() # 44
	Calendar.sleep() # 45: the moon night, still in time
	assert_signal_not_emitted(Calendar, "moon_missed")
	Calendar.sleep() # 46: missed
	assert_signal_emitted_with_parameters(Calendar, "moon_missed", [&"chapter_1"])
	assert_eq(Calendar.game_over_reason, &"moon")
	assert_eq(Calendar.rewind(), OK)
	assert_eq(Calendar.day(), 43, "back to the start of the week")
	assert_eq(GameState.get_flag(&"progress_marker"), "week start", "state restored")
	assert_eq(SceneRouter.last_destination(), "res://scenes/main/courtyard_test.tscn", "and to where it was made")


func test_moon_done_in_time_is_safe() -> void:
	GameState.data["calendar"]["day"] = 45
	Calendar.mark_moon_done()
	watch_signals(Calendar)
	Calendar.sleep()
	assert_signal_not_emitted(Calendar, "moon_missed")


func test_skip_days_montage() -> void:
	GameState.data["calendar"]["day"] = 5
	watch_signals(EventBus)
	Calendar.skip_days(4, "a few quiet days of building")
	assert_eq(Calendar.day(), 9)
	assert_eq(Calendar.slot(), &"morning")
	assert_signal_emit_count(EventBus, "day_advanced", 4)
	assert_true(Calendar.has_rewind_point(), "crossed day 8: one autosave")


func test_skip_days_past_the_moon_stops_at_game_over() -> void:
	GameState.data["calendar"]["day"] = 40
	watch_signals(Calendar)
	Calendar.skip_days(10)
	assert_signal_emit_count(Calendar, "moon_missed", 1)
	assert_eq(Calendar.day(), 46, "stops on the first day past the moon")


func test_v5_save_migrates_to_chapter_one() -> void:
	var st: Dictionary = StateSchema.defaults()
	(st["calendar"] as Dictionary).erase("chapter")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 5, "state": st})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["calendar"]["chapter"], "chapter_1")


func test_bad_calendar_values_are_rejected() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["calendar"]["slot"] = "teatime"
	assert_ne(StateSchema.validate(s), "")
	s = StateSchema.defaults()
	s["calendar"]["chapter"] = "../../etc"
	assert_ne(StateSchema.validate(s), "", "chapter must be a plain id (it becomes a file name)")
