extends GutTest


func before_each() -> void:
	GameState.reset()


func test_reset_has_defaults() -> void:
	assert_false(GameState.data.has("schema_version"), "version lives on the save envelope only")
	assert_eq(GameState.data["calendar"]["day"], 1)
	assert_eq(GameState.data["calendar"]["slot"], "morning")
	for key in ["flags", "party", "inventory", "town", "bonds", "player"]:
		assert_true(GameState.data.has(key), "missing key %s" % key)


func test_set_flag_emits() -> void:
	watch_signals(EventBus)
	GameState.set_flag(&"met_mahra", true)
	assert_signal_emitted_with_parameters(EventBus, "flag_set", [&"met_mahra", true])
	assert_eq(GameState.get_flag(&"met_mahra"), true)


func test_get_flag_default() -> void:
	assert_eq(GameState.get_flag(&"nope", 7), 7)


func test_reset_clears_flags() -> void:
	GameState.set_flag(&"x", 1)
	GameState.reset()
	assert_null(GameState.get_flag(&"x"))



func test_set_flag_rejects_non_json_values() -> void:
	assert_false(GameState.set_flag(&"bad_object", Node.new()), "objects rejected")
	assert_false(GameState.set_flag(&"bad_vec", Vector3.ONE), "engine types rejected")
	assert_false(GameState.set_flag(&"bad_nested", {"a": [Callable()]}), "nested bad values rejected")
	assert_null(GameState.get_flag(&"bad_object"))
	assert_true(GameState.set_flag(&"ok", {"a": [1, 2.5, "x", true, null]}))


func test_set_flag_deep_copies() -> void:
	var arr: Array = [1, 2]
	GameState.set_flag(&"list", arr)
	arr.append(3)
	assert_eq(GameState.get_flag(&"list"), [1, 2], "stored value isn't aliased to the caller's array")
