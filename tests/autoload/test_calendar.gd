extends GutTest
## Calendar service: time moves through GameState, signals, weekly autosave, moon deadline, rewind.

const DIR := "user://test_saves_calendar"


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
	SceneRouter.simulate_fades = false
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
	assert_eq(Calendar.take_game_over_reason(), &"moon")
	assert_eq(Calendar.take_game_over_reason(), &"", "consumed once")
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
	assert_true(Calendar.has_rewind_point(), "crossed day 8")
	assert_eq(int(SaveService.peek(SaveService.AUTOSAVE_SLOT)["calendar"]["day"]), 8,
		"the checkpoint is the week boundary itself, not the last day of the skip")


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



# --- M07 review --------------------------------------------------------------------------

func test_one_signal_order_for_every_day_change() -> void:
	var order: Array[String] = []
	var on_day := func(d: int) -> void: order.append("day %d" % d)
	var on_slot := func(s: StringName) -> void: order.append("slot " + String(s))
	EventBus.day_advanced.connect(on_day)
	EventBus.slot_changed.connect(on_slot)
	Calendar.sleep()
	Calendar.skip_days(1)
	Calendar.advance_slot()
	EventBus.day_advanced.disconnect(on_day)
	EventBus.slot_changed.disconnect(on_slot)
	assert_eq(order, ["day 2", "slot morning", "day 3", "slot morning", "slot afternoon"],
		"day_advanced then slot_changed, the same for sleep and montage")


func test_deadline_is_decided_before_listeners_hear_the_new_day() -> void:
	GameState.data["calendar"]["day"] = 45
	var heard: Array[int] = []
	var on_day := func(d: int) -> void: heard.append(d)
	EventBus.day_advanced.connect(on_day)
	Calendar.sleep()
	EventBus.day_advanced.disconnect(on_day)
	assert_eq(heard, [], "no gameplay listener runs on the day the moon is missed")
	assert_true(Calendar.has_failed())


func test_missed_moon_is_latched_and_fires_once() -> void:
	GameState.data["calendar"]["day"] = 45
	watch_signals(Calendar)
	Calendar.sleep()
	assert_false(Calendar.sleep(), "time is frozen after the miss")
	assert_false(Calendar.advance_slot())
	assert_ne(Calendar.can_do(&"town_indoor"), "")
	assert_signal_emit_count(Calendar, "moon_missed", 1)


func test_overdue_state_is_never_checkpointed() -> void:
	GameState.data["calendar"]["day"] = 46 # overdue, task not done
	assert_eq(Calendar.autosave(), ERR_UNAVAILABLE)
	assert_false(Calendar.has_rewind_point())


func test_skip_that_misses_the_moon_keeps_the_last_week_boundary() -> void:
	GameState.data["calendar"]["day"] = 40
	Calendar.skip_days(10) # crosses day 43 (a week start), then misses the moon on 46
	assert_true(Calendar.has_failed())
	assert_eq(int(SaveService.peek(SaveService.AUTOSAVE_SLOT)["calendar"]["day"]), 43)


func test_wrong_chapter_or_overdue_checkpoint_is_not_offered() -> void:
	GameState.data["calendar"]["day"] = 43
	assert_eq(Calendar.autosave(), OK)
	assert_true(Calendar.has_rewind_point())
	# A slot-0 file from another chapter (simulated by editing its chapter id) is never offered.
	var path: String = SaveService.slot_path(SaveService.AUTOSAVE_SLOT)
	var env: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	env["state"]["calendar"]["chapter"] = "chapter_9"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	DirAccess.remove_absolute(path + ".bak")
	assert_false(Calendar.has_rewind_point(), "not this chapter's week")


func test_backup_only_checkpoint_is_used() -> void:
	GameState.data["calendar"]["day"] = 36
	assert_eq(Calendar.autosave(), OK)
	GameState.data["calendar"]["day"] = 43
	assert_eq(Calendar.autosave(), OK) # 36 → .bak, 43 → primary
	var f := FileAccess.open(SaveService.slot_path(SaveService.AUTOSAVE_SLOT), FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	assert_true(Calendar.has_rewind_point(), "the backup is still a valid week start")
	assert_eq(int(SaveService.peek(SaveService.AUTOSAVE_SLOT)["calendar"]["day"]), 36)


func test_rewind_refuses_while_the_router_is_busy_and_changes_nothing() -> void:
	GameState.data["calendar"]["day"] = 43
	GameState.data["player"] = {"scene": "res://scenes/main/courtyard_test.tscn", "position": [0, 0, 0], "yaw": 0.0}
	Calendar.autosave()
	GameState.data["calendar"]["day"] = 44
	SceneRouter.simulate_fades = true
	SceneRouter.fade_to("res://scenes/main/boot.tscn")
	assert_eq(Calendar.rewind(), ERR_BUSY)
	assert_eq(Calendar.day(), 44, "live state untouched")
	await wait_seconds(SceneRouter.FADE_TIME * 2.0 + 0.2)
	assert_eq(Calendar.rewind(), OK)
	assert_eq(Calendar.day(), 43)


func test_rewind_without_a_valid_checkpoint_changes_nothing() -> void:
	GameState.data["calendar"]["day"] = 44
	assert_eq(Calendar.rewind(), ERR_FILE_NOT_FOUND)
	assert_eq(Calendar.day(), 44)


func test_missed_moon_supersedes_a_pending_handoff_with_game_over() -> void:
	Calendar.route_game_over = true
	SceneRouter.simulate_fades = true
	SceneRouter.start_battle(load("res://data/encounters/crawlers_two.tres"), &"normal", &"x",
		"res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	GameState.data["calendar"]["day"] = 45
	Calendar.sleep()
	assert_false(SceneRouter.has_pending_battle(), "the battle hand-off was cancelled")
	await wait_seconds(SceneRouter.FADE_TIME * 2.0 + 0.2)
	assert_eq(SceneRouter.last_destination(), Calendar.GAME_OVER_SCENE)


func test_unknown_chapter_is_rejected_by_the_schema() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["calendar"]["chapter"] = "missing_chapter"
	assert_ne(StateSchema.validate(s), "")


func test_every_old_save_version_upgrades_to_v6() -> void:
	var v0 := {"schema_version": 1, "calendar": {"day": 4, "slot": "morning"}, "flags": {"f": 1}}
	var full: Dictionary = StateSchema.defaults()
	for v in [0, 1, 2, 3, 4, 5]:
		var env: Dictionary
		if v == 0:
			env = v0.duplicate(true)
		else:
			var st: Dictionary = full.duplicate(true)
			(st["calendar"] as Dictionary).erase("chapter")
			if v < 5: st.erase("delve")
			if v < 4: st.erase("progress")
			if v < 3: st.erase("vitals")
			if v < 2: st.erase("world")
			env = {"schema_version": v, "state": st}
		var out: Dictionary = SaveMigrations.migrate(env)
		assert_eq(out.get("schema_version"), SaveMigrations.CURRENT, "v%d" % v)
		var clean: Dictionary = StateSchema.sanitize(out["state"], true)
		assert_eq(StateSchema.validate(clean["value"]), "", "v%d upgrades to a valid state" % v)
		assert_eq(out["state"]["calendar"]["chapter"], "chapter_1", "v%d" % v)


func test_moon_waxes_then_wanes() -> void:
	assert_true(CalendarRules.moon_waxing(40, 45), "before full")
	assert_false(CalendarRules.moon_waxing(20, 45), "~25 days before: the previous moon is waning")
