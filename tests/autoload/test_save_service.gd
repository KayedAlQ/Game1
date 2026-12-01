extends GutTest
## SaveService: envelope, round trip, atomic write, .bak, errors, slots. Uses a test save dir.

const DIR := "user://test_saves"


func before_each() -> void:
	_wipe()
	SaveService.save_dir = DIR
	GameState.reset()


func after_each() -> void:
	_wipe()
	SaveService.save_dir = SaveService.DEFAULT_DIR
	GameState.reset()


func _wipe() -> void:
	var d := DirAccess.open("user://")
	if d and d.dir_exists("test_saves"):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)


func _read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_round_trip_restores_exact_state_including_ints() -> void:
	GameState.data["calendar"]["day"] = 5
	GameState.set_flag(&"met_mahra", true)
	GameState.set_flag(&"coins", 42)
	GameState.set_flag(&"ratio", 0.75)
	GameState.set_flag(&"nested", {"a": [1, 2, {"b": "c"}], "n": null})
	var before: Dictionary = GameState.data.duplicate(true)
	assert_eq(SaveService.save(1), OK)
	GameState.reset()
	assert_eq(SaveService.load(1), OK)
	assert_eq(GameState.data, before, "deep-equal after load")
	assert_eq(typeof(GameState.data["calendar"]["day"]), TYPE_INT, "ints stay ints")
	assert_eq(typeof(GameState.get_flag(&"coins")), TYPE_INT)
	assert_eq(typeof(GameState.get_flag(&"ratio")), TYPE_FLOAT)


func test_envelope_shape_on_disk() -> void:
	assert_eq(SaveService.save(2), OK)
	var env: Dictionary = _read_json(SaveService.slot_path(2))
	for k in ["schema_version", "game_version", "saved_at", "state"]:
		assert_true(env.has(k), "envelope has %s" % k)
	assert_eq(int(env["schema_version"]), SaveMigrations.CURRENT)
	assert_false((env["state"] as Dictionary).has("schema_version"))


func test_overwrite_keeps_bak_and_leaves_no_tmp() -> void:
	GameState.data["calendar"]["day"] = 1
	SaveService.save(1)
	GameState.data["calendar"]["day"] = 9
	SaveService.save(1)
	var bak: Dictionary = _read_json(SaveService.slot_path(1) + ".bak")
	assert_eq(int(bak["state"]["calendar"]["day"]), 1, ".bak holds the previous save")
	assert_false(FileAccess.file_exists(SaveService.slot_path(1) + ".tmp"), "no temp file left")


func test_missing_slot_is_not_found_and_state_unchanged() -> void:
	GameState.set_flag(&"keep", true)
	assert_eq(SaveService.load(7), ERR_FILE_NOT_FOUND)
	assert_true(GameState.get_flag(&"keep"), "state untouched")


func test_corrupt_file_is_refused_and_state_unchanged() -> void:
	GameState.set_flag(&"keep", true)
	_write(SaveService.slot_path(3), "{ this is not json")
	assert_eq(SaveService.load(3), ERR_FILE_CORRUPT)
	assert_true(GameState.get_flag(&"keep"))
	assert_ne(SaveService.last_error(), "", "a readable message for the UI")


func test_invalid_state_is_refused_without_half_loading() -> void:
	GameState.set_flag(&"keep", true)
	_write(SaveService.slot_path(4), JSON.stringify({"schema_version": SaveMigrations.CURRENT,
		"game_version": "x", "saved_at": "x", "state": {"calendar": "not a dict", "flags": {"evil": 1}}}))
	assert_eq(SaveService.load(4), ERR_INVALID_DATA)
	assert_true(GameState.get_flag(&"keep"), "nothing from the bad file leaked in")
	assert_null(GameState.get_flag(&"evil"))


func test_newer_save_is_refused() -> void:
	_write(SaveService.slot_path(5), JSON.stringify({"schema_version": SaveMigrations.CURRENT + 1, "state": {}}))
	assert_eq(SaveService.load(5), ERR_FILE_UNRECOGNIZED)


func test_v0_file_loads_through_migration() -> void:
	_write(SaveService.slot_path(6), JSON.stringify({"schema_version": 1, "calendar": {"day": 4, "slot": "morning"},
		"flags": {"old": true}, "party": [], "inventory": {}, "town": {}, "bonds": {}}))
	assert_eq(SaveService.load(6), OK)
	assert_eq(GameState.data["calendar"]["day"], 4)
	assert_true(GameState.get_flag(&"old"))


func test_list_and_delete_slots() -> void:
	GameState.data["calendar"]["day"] = 3
	SaveService.save(2)
	SaveService.save(1)
	var slots: Array[Dictionary] = SaveService.list_slots()
	assert_eq(slots.size(), 2)
	assert_eq(slots[0]["slot"], 1, "sorted by slot")
	assert_eq(slots[0]["day"], 3)
	assert_true(slots[0].has("saved_at"))
	assert_eq(slots[0]["status"], "ok")
	assert_eq(SaveService.delete(2), OK)
	assert_eq(SaveService.list_slots().size(), 1)
	assert_false(FileAccess.file_exists(SaveService.slot_path(2)))


func test_signals_around_save_and_load() -> void:
	watch_signals(EventBus)
	SaveService.save(1)
	assert_signal_emitted(EventBus, "before_save")
	SaveService.load(1)
	assert_signal_emitted(EventBus, "state_loaded")


# --- M04 Codex review regressions ---

func _state_from(path: String) -> Dictionary:
	return (_read_json(path) as Dictionary)["state"]


func _valid_env(day: int) -> String:
	var st: Dictionary = StateSchema.defaults()
	st["calendar"]["day"] = day
	return JSON.stringify({"schema_version": SaveMigrations.CURRENT, "game_version": "t", "saved_at": "t", "state": st})


func test_empty_object_is_refused_not_loaded_as_legacy() -> void:
	# Review #6 (confirmed): {} used to load as v0 and wipe progress.
	GameState.set_flag(&"keep", true)
	watch_signals(EventBus)
	_write(SaveService.slot_path(1), "{}")
	assert_ne(SaveService.load(1), OK)
	assert_true(GameState.get_flag(&"keep"))
	assert_signal_not_emitted(EventBus, "state_loaded")


func test_malformed_player_is_refused_before_swap() -> void:
	# Review #2 (confirmed): position [{}, 0, 0] loaded "OK" then crashed the courtyard.
	GameState.set_flag(&"keep", true)
	watch_signals(EventBus)
	var st: Dictionary = StateSchema.defaults()
	st["player"] = {"scene": "res://x.tscn", "position": [{}, 0, 0], "yaw": 0}
	_write(SaveService.slot_path(1), JSON.stringify({"schema_version": SaveMigrations.CURRENT, "state": st}))
	assert_eq(SaveService.load(1), ERR_INVALID_DATA)
	assert_true(GameState.get_flag(&"keep"))
	assert_signal_not_emitted(EventBus, "state_loaded")


func test_large_integers_are_refused_not_silently_rounded() -> void:
	# Review #4 (confirmed): 9007199254740993 came back as ...992.
	assert_false(GameState.set_flag(&"big", 9007199254740993))
	assert_true(GameState.set_flag(&"max_ok", 9007199254740991))
	GameState.data["flags"]["sneaky"] = 9007199254740993 # bypassing set_flag
	assert_eq(SaveService.save(1), ERR_INVALID_DATA, "save refuses unrepresentable ints")


func test_fractional_doubles_round_trip_at_full_precision() -> void:
	GameState.set_flag(&"pi", PI)
	SaveService.save(1)
	GameState.reset()
	SaveService.load(1)
	assert_eq(GameState.get_flag(&"pi"), PI, "no precision lost")


func test_non_finite_recursive_and_bad_keys_are_rejected_without_crashing() -> void:
	assert_false(GameState.set_flag(&"nan", NAN))
	assert_false(GameState.set_flag(&"inf", INF))
	var loop: Array = []
	loop.append(loop)
	assert_false(GameState.set_flag(&"loop", loop), "self-referential array rejected")
	assert_false(GameState.set_flag(&"numkey", {1: "x"}), "non-text keys rejected")
	GameState.data["flags"]["raw_numkey"] = {2: "y"} # bypassing set_flag
	assert_eq(SaveService.save(1), ERR_INVALID_DATA)


func test_stringname_keys_and_unicode_round_trip() -> void:
	assert_true(GameState.set_flag(&"town", {&"name": "النضرة", "emoji": "🌴"}))
	SaveService.save(1)
	GameState.reset()
	SaveService.load(1)
	assert_eq(GameState.get_flag(&"town"), {"name": "النضرة", "emoji": "🌴"})


func test_corrupt_primary_with_healthy_backup_recovers() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_write(SaveService.slot_path(1) + ".bak", _valid_env(6))
	_write(SaveService.slot_path(1), "{ broken")
	assert_eq(SaveService.load(1), OK, "recovered from the backup")
	assert_eq(GameState.data["calendar"]["day"], 6)
	assert_string_contains(SaveService.last_warning(), "backup")


func test_saving_over_a_corrupt_primary_keeps_the_good_backup() -> void:
	_write(SaveService.slot_path(1) + ".bak", _valid_env(6))
	_write(SaveService.slot_path(1), "{ broken")
	GameState.data["calendar"]["day"] = 8
	assert_eq(SaveService.save(1), OK)
	assert_eq(int(_state_from(SaveService.slot_path(1) + ".bak")["calendar"]["day"]), 6, "valid backup preserved")
	assert_eq(int(_state_from(SaveService.slot_path(1))["calendar"]["day"]), 8)


func test_failed_write_changes_nothing() -> void:
	GameState.data["calendar"]["day"] = 2
	SaveService.save(1)
	GameState.data["calendar"]["day"] = 3
	SaveService.fault = &"fail_write"
	assert_ne(SaveService.save(1), OK)
	SaveService.fault = &""
	assert_eq(int(_state_from(SaveService.slot_path(1))["calendar"]["day"]), 2, "primary untouched")
	assert_eq(DirAccess.get_files_at(DIR).size(), 1, "no stray staging/backup files")


func test_interrupted_after_rotation_recovers_the_new_save() -> void:
	GameState.data["calendar"]["day"] = 2
	SaveService.save(1)
	GameState.data["calendar"]["day"] = 3
	SaveService.fault = &"crash_after_rotate" # primary → .bak done, staged file never promoted
	SaveService.save(1)
	SaveService.fault = &""
	assert_false(FileAccess.file_exists(SaveService.slot_path(1)), "simulated crash: no primary")
	GameState.reset()
	assert_eq(SaveService.load(1), OK)
	assert_eq(GameState.data["calendar"]["day"], 3, "the verified newer save wins over the backup")


func test_interrupted_before_rotation_keeps_old_save() -> void:
	GameState.data["calendar"]["day"] = 2
	SaveService.save(1)
	GameState.data["calendar"]["day"] = 3
	SaveService.fault = &"crash_before_rotate"
	SaveService.save(1)
	SaveService.fault = &""
	GameState.reset()
	assert_eq(SaveService.load(1), OK)
	assert_true(GameState.data["calendar"]["day"] in [2, 3], "either generation, never nothing")


func test_delete_cleans_leftovers_even_without_primary() -> void:
	_write(SaveService.slot_path(1) + ".bak", _valid_env(1))
	assert_eq(SaveService.delete(1), OK)
	assert_eq(DirAccess.get_files_at(DIR).size(), 0)


func test_list_slots_agrees_with_load() -> void:
	_write(SaveService.slot_path(1), "{}")
	_write(SaveService.slot_path(2), _valid_env(5))
	_write(SaveService.slot_path(3), JSON.stringify({"schema_version": SaveMigrations.CURRENT + 1, "state": {}}))
	_write(SaveService.slot_path(4), JSON.stringify({"schema_version": 1, "calendar": {"day": 4, "slot": "morning"},
		"flags": {}, "party": [], "inventory": {}, "town": {}, "bonds": {}})) # genuine v0
	var by_slot: Dictionary = {}
	for info: Dictionary in SaveService.list_slots():
		by_slot[info["slot"]] = info
	assert_eq(by_slot[1]["status"], "damaged")
	assert_eq(by_slot[2]["status"], "ok")
	assert_eq(by_slot[2]["day"], 5)
	assert_eq(by_slot[3]["status"], "newer")
	assert_eq(by_slot[4]["status"], "ok", "genuine legacy save is usable")
	assert_eq(by_slot[4]["day"], 4)
