extends GutTest


func before_each() -> void:
	GameState.reset()


func test_reset_has_defaults() -> void:
	assert_eq(GameState.data["schema_version"], 1)
	assert_eq(GameState.data["calendar"]["day"], 1)
	assert_eq(GameState.data["calendar"]["slot"], "morning")
	for key in ["flags", "party", "inventory", "town", "bonds"]:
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
