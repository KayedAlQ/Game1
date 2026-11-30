extends GutTest


func test_has_core_signals() -> void:
	for sig in ["day_advanced", "slot_changed", "battle_finished", "surge_hit", "flag_set"]:
		assert_true(EventBus.has_signal(sig), "missing signal %s" % sig)


func test_autoload_order() -> void:
	# EventBus must load before services that connect to it.
	var names: Array[String] = []
	for child in get_tree().root.get_children():
		names.append(child.name)
	assert_lt(names.find("EventBus"), names.find("GameState"))
	assert_lt(names.find("GameState"), names.find("SaveService"))


func test_stub_services_ready() -> void:
	assert_true(SaveService.is_ready())
	assert_true(SceneRouter.is_ready())
