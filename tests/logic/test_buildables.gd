extends GutTest
## M08: inventory, build costs, permanent built structures (save v7).

const DIR := "user://test_saves_build"


func before_each() -> void:
	GameState.reset()
	SaveService.save_dir = DIR


func after_each() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	GameState.reset()


func test_inventory_add_remove() -> void:
	Inventory.add("rope", 2)
	Inventory.add("rope", 0)
	assert_eq(Inventory.count("rope"), 2)
	assert_false(Inventory.remove("rope", 3), "not enough")
	assert_eq(Inventory.count("rope"), 2)
	assert_true(Inventory.remove("rope", 2))
	assert_false(GameState.data["inventory"].has("rope"), "zero counts are removed")


func test_pay_is_all_or_nothing() -> void:
	var cost := {"old_timber": 2, "rope": 1}
	Inventory.add("old_timber", 3)
	assert_eq(BuildRules.missing(cost), {"rope": 1})
	assert_false(BuildRules.pay(cost))
	assert_eq(Inventory.count("old_timber"), 3, "nothing taken")
	Inventory.add("rope", 1)
	assert_true(BuildRules.pay(cost))
	assert_eq(Inventory.count("old_timber"), 1)
	assert_eq(Inventory.count("rope"), 0)
	assert_eq(BuildRules.cost_text(cost), "2 old timber, 1 rope")


func test_built_is_permanent_and_survives_save_load_and_long_rest() -> void:
	WorldState.mark_built("res://a.tscn", &"ladder")
	WorldState.mark_built("res://a.tscn", &"ladder")
	assert_eq(GameState.data["world"]["built"]["res://a.tscn"], ["ladder"])
	PartyVitals.long_rest() # enemies respawn; structures stay
	assert_true(WorldState.is_built("res://a.tscn", &"ladder"))
	assert_eq(WorldState.built_in("res://a.tscn"), {&"ladder": true})
	assert_eq(SaveService.save(1), OK)
	GameState.reset()
	assert_false(WorldState.is_built("res://a.tscn", &"ladder"))
	assert_eq(SaveService.load(1), OK)
	assert_true(WorldState.is_built("res://a.tscn", &"ladder"))


func test_v6_save_migrates_to_v7() -> void:
	var st: Dictionary = StateSchema.defaults()
	(st["world"] as Dictionary).erase("built")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 6, "state": st})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["world"]["built"], {})


func test_bad_inventory_or_built_is_rejected() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["inventory"] = {"rope": 0}
	assert_ne(StateSchema.validate(s), "")
	s = StateSchema.defaults()
	s["world"]["built"] = {"res://a.tscn": [3]}
	assert_ne(StateSchema.validate(s), "")
