extends GutTest
## M10 step 2: save v11 — the town shape, migration and validation (town-district.md R12).


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func test_current_version_is_11() -> void:
	assert_eq(SaveMigrations.CURRENT, 11)


func test_v10_save_gets_the_day_one_town_at_its_own_time() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["town"] = {"note": "kept"}
	st["calendar"] = {"day": 12, "slot": "afternoon", "chapter": "chapter_1"}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 10, "state": st})
	assert_eq(out["schema_version"], 11)
	var town: Dictionary = out["state"]["town"]
	assert_eq(town["plots"], {"fb_plot_1": "house_coral", "fb_plot_2": "house_barjeel", "fb_plot_8": "elder_house"})
	assert_eq(town["clock"], {"day": 12, "slot": "afternoon"}, "no work is credited for time before M10")
	assert_eq(town["note"], "kept", "other town fields are kept")
	assert_eq(StateSchema.validate(out["state"]), "")


func test_defaults_validate() -> void:
	assert_eq(StateSchema.validate(StateSchema.defaults()), "")


func test_validate_refuses_a_bad_town() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["town"]["plots"]["fb_plot_3"] = "palace"
	assert_string_contains(StateSchema.validate(st), "town")


func test_town_with_a_plan_and_a_build_round_trips_through_validation() -> void:
	var st: Dictionary = GameState.data
	st["storage"] = {"coral_stone": 9, "old_timber": 9, "rope": 9}
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.give_word(st, "fb_plot_3", [])
	ConstructionRules.try_start(st)
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	TownRules.put_in(st, "fb_plot_4", {}) # empty crate is fine
	TownRules.give_word(st, "fb_plot_4", ["salem"])
	var clean: Dictionary = StateSchema.sanitize(JSON.parse_string(JSON.stringify(st)), true)
	assert_true(clean["ok"])
	assert_eq(StateSchema.validate(clean["value"]), "")
