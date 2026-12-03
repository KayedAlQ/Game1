extends GutTest
## M10 step 2: save v11 — the town shape, migration and validation (town-district.md R12).


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"


func after_each() -> void:
	GameState.reset()


func test_town_arrived_in_v11() -> void:
	assert_gte(SaveMigrations.CURRENT, 11)


func test_v10_save_gets_the_day_one_town_at_its_own_time() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["town"] = {"note": "kept"}
	st["calendar"] = {"day": 12, "slot": "afternoon", "chapter": "chapter_1"}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 10, "state": st})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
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


func test_review3_a_town_clock_ahead_of_the_calendar_is_refused() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["town"]["clock"] = {"day": 99, "slot": "morning"}
	assert_string_contains(StateSchema.validate(st), "clock")
	st["town"]["clock"] = {"day": 1, "slot": "afternoon"}
	assert_ne(StateSchema.validate(st), "", "ahead by a slot is ahead too")
	st["calendar"]["day"] = 5
	st["town"]["clock"] = {"day": 2, "slot": "morning"}
	assert_eq(StateSchema.validate(st), "", "behind the calendar is fine (a delve)")


func test_review8_rewind_restores_work_and_materials_together() -> void:
	SaveService.save_dir = "user://test_saves_town_rewind"
	var st: Dictionary = GameState.data
	st["calendar"]["day"] = 33
	st["town"]["clock"] = {"day": 33, "slot": "morning"}
	st["storage"] = {"coral_stone": 10, "old_timber": 10}
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.give_word(st, "fb_plot_3", [])
	ConstructionRules.try_start(st)
	assert_eq(SaveService.save(SaveService.AUTOSAVE_SLOT), OK)
	var before: Dictionary = st["town"].duplicate(true)
	Calendar.advance_slot()
	ConstructionRules.catch_up(GameState.data, Calendar.day(), Calendar.slot())
	GameState.data["storage"]["coral_stone"] = 1
	assert_eq(Calendar.rewind(false), OK)
	assert_eq(GameState.data["town"], before, "progress back to the checkpoint")
	assert_eq(GameState.data["storage"], {"coral_stone": 6, "old_timber": 8}, "materials too")
	for f in DirAccess.get_files_at(SaveService.save_dir):
		DirAccess.remove_absolute(SaveService.save_dir + "/" + f)
	DirAccess.remove_absolute(SaveService.save_dir)
	SaveService.save_dir = SaveService.DEFAULT_DIR
