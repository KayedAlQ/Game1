extends GutTest
## M09: items registry, inventory stacks and checks, save v10.


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func test_items_registry() -> void:
	assert_true(Items.exists("old_timber"))
	assert_false(Items.exists("unobtainium"))
	assert_false(Items.exists("../etc"), "ids are plain identifiers")
	assert_eq(Items.display_name("iron_nails"), "iron nails")
	assert_eq(Items.def("date_cake").category, &"consumable")


func test_new_game_starts_with_date_cakes() -> void:
	assert_eq(Inventory.count("date_cake"), 3)


func test_add_caps_at_the_stack() -> void:
	assert_eq(Inventory.add("rope", 5), 5)
	assert_eq(Inventory.add("rope", 200), 94, "99 is a full stack")
	assert_eq(Inventory.count("rope"), 99)
	assert_eq(Inventory.add("rope", 1), 0)
	assert_eq(Inventory.add("date_cake", 10), 6, "date cakes stack to 9")
	assert_eq(Inventory.add("unobtainium", 3), 0, "only real items")


func test_remove_and_insufficient() -> void:
	Inventory.add("old_timber", 3)
	assert_false(Inventory.remove("old_timber", 4))
	assert_eq(Inventory.count("old_timber"), 3)
	assert_true(Inventory.remove("old_timber", 3))
	assert_false(GameState.data["inventory"].has("old_timber"))


func test_has_all() -> void:
	Inventory.add("old_timber", 2)
	Inventory.add("rope", 1)
	assert_true(Inventory.has_all({"old_timber": 2, "rope": 1}))
	assert_false(Inventory.has_all({"old_timber": 3}))


func test_entries_are_in_display_order() -> void:
	Inventory.add("coral_stone", 1)
	Inventory.add("old_timber", 1)
	var ids: Array = Inventory.entries().map(func(e: Dictionary) -> String: return e["id"])
	assert_eq(ids, ["old_timber", "coral_stone", "date_cake"])


func test_storage_take_respects_stacks() -> void:
	GameState.data["storage"] = {"date_cake": 9}
	assert_eq(Storage.take_all(), 6, "3 already held, the stack is 9")
	assert_eq(Storage.count("date_cake"), 3, "the rest stays stored")


func test_v9_save_migrates_to_v10() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["world"].erase("salvage")
	st["inventory"] = {"rope": 150, "mystery": 2}
	st["storage"] = {"rope": 5}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 9, "state": st})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["world"]["salvage"], {})
	assert_eq(out["state"]["inventory"], {"rope": 99}, "a full stack, unknown dropped")
	assert_eq(out["state"]["storage"], {"rope": 56}, "the 51 extra rope is kept in the storeroom")
	assert_eq(StateSchema.validate(out["state"]), "")


func test_schema_rejects_bad_inventories() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["inventory"] = {"mystery": 1}
	assert_ne(StateSchema.validate(s), "")
	s["inventory"] = {"date_cake": 50}
	assert_ne(StateSchema.validate(s), "", "over a stack")
	s = StateSchema.defaults()
	s["world"]["salvage"] = {"res://x.tscn": {"pile": 0}}
	assert_ne(StateSchema.validate(s), "")


func test_give_sends_what_doesnt_fit_to_the_storeroom() -> void:
	GameState.reset()
	Inventory.add("rope", Items.stack_max("rope") - 1)
	GameState.data["storage"] = {"rope": 4}
	var given: Dictionary = Inventory.give({"rope": 3, "coral_stone": 2, "mystery": 1})
	assert_eq(given["bag"], {"rope": 1, "coral_stone": 2}, "only what was actually received")
	assert_eq(given["stored"], {"rope": 2})
	assert_eq(Storage.count("rope"), 6, "added on top of what's stored")
	assert_string_contains(Inventory.given_text(given), "sent to the storeroom")
	GameState.reset()


func test_schema_rejects_a_salvage_week_in_the_future() -> void:
	var s: Dictionary = StateSchema.defaults() # day 1 = week 1
	s["world"]["salvage"] = {"res://x.tscn": {"pile": 1}}
	assert_eq(StateSchema.validate(s), "")
	s["world"]["salvage"]["res://x.tscn"]["pile"] = 2
	assert_ne(StateSchema.validate(s), "", "taken in a week that hasn't happened")
