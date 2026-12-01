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
	assert_eq(SaveService.delete(2), OK)
	assert_eq(SaveService.list_slots().size(), 1)
	assert_false(FileAccess.file_exists(SaveService.slot_path(2)))


func test_signals_around_save_and_load() -> void:
	watch_signals(EventBus)
	SaveService.save(1)
	assert_signal_emitted(EventBus, "before_save")
	SaveService.load(1)
	assert_signal_emitted(EventBus, "state_loaded")
