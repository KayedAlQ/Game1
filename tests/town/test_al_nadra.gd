extends GutTest
## M10 step 3: the Al-Nadra grey-box — plots drawn from state, the plot and crate menus, building
## over time as the calendar moves, the bag's "In site crates" line, routing.

const TOWN := preload("res://scenes/town/al_nadra.tscn")
const DIR := "user://test_saves_town"

var town: Node


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	SaveService.save_dir = DIR
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.route_game_over = false
	Calendar.clear_failure()
	GameState.data["calendar"]["day"] = 33 # 3 Oct: not summer
	GameState.data["town"]["clock"] = {"day": 33, "slot": "morning"}
	GameState.data["storage"] = {"coral_stone": 30, "old_timber": 30, "rope": 30, "iron_nails": 30}
	town = TOWN.instantiate()
	town.set(&"auto_route", false)
	add_child_autofree(town)


func after_each() -> void:
	get_tree().paused = false
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	Calendar.route_game_over = true
	Calendar.clear_failure()
	GameState.reset()


func test_the_town_is_the_router_destination() -> void:
	assert_eq(SceneRouter.TOWN_SCENE, "res://scenes/town/al_nadra.tscn")
	assert_true(SceneRouter.is_field_scene("res://scenes/town/al_nadra.tscn"))


func test_eight_plots_and_the_day_one_houses_stand() -> void:
	for id: String in TownData.plot_ids():
		assert_not_null(town.plot_view(id), id)
	assert_eq(town.plot_view("fb_plot_1").plot_prompt(), "Coral-stone house (3 live here)")
	assert_eq(town.plot_view("fb_plot_3").plot_prompt(), "Plan a building")
	assert_not_null(town.get_node("World/Plot_fb_plot_2/Content/Building/Barjeel"), "the wind tower")
	assert_not_null(town.find_child("HomeSpot", true, false), "Umm Saif's house is the safe spot")
	assert_not_null(town.find_child("UstadJuma", true, false))


func test_plan_through_the_menu_places_a_crate() -> void:
	town.open_plot("fb_plot_3")
	var menu: TownMenu = town.menu
	assert_true(menu.is_open())
	assert_true(get_tree().paused, "menus pause the town")
	assert_true(menu.press("Plan a building"))
	assert_true(menu.press("Kitchen garden"))
	assert_eq(GameState.data["town"]["plans"]["fb_plot_3"]["building"], "garden_small")
	assert_true(town.plot_view("fb_plot_3").has_crate())
	assert_eq(town.plot_view("fb_plot_3").crate_prompt(), "Site crate: Kitchen garden (0/4)")
	assert_eq(town.plot_view("fb_plot_3").plot_prompt(), "Plan: Kitchen garden")
	menu.close()
	assert_false(get_tree().paused)


func test_crate_menu_puts_in_from_the_bag_and_fills_from_the_storeroom() -> void:
	GameState.data["inventory"] = {"old_timber": 1}
	town.plan("fb_plot_3", "garden_small") # 2 timber, 2 rope
	town.open_crate("fb_plot_3")
	var menu: TownMenu = town.menu
	assert_true(menu.press("Put in 1 old timber"))
	assert_eq(GameState.data["town"]["plans"]["fb_plot_3"]["crate"], {"old_timber": 1})
	assert_false(GameState.data["inventory"].has("old_timber"))
	assert_true(menu.press("Fill from the storeroom"))
	assert_true(TownRules.crate_full(GameState.data, "fb_plot_3"))
	assert_eq(town.plot_view("fb_plot_3").crate_prompt(), "Site crate: Kitchen garden — full")
	menu.close()


func test_word_starts_work_and_time_builds_it() -> void:
	town.plan("fb_plot_3", "garden_small")
	town.fill_crate("fb_plot_3")
	assert_eq(town.give_word("fb_plot_3", []), "")
	assert_true(GameState.data["town"]["works"].has("fb_plot_3"), "crate full + Juma free: started")
	assert_string_contains(town.message_text(), "Ustad Juma has started the Kitchen garden")
	assert_not_null(town.get_node("World/Plot_fb_plot_3/Content/Scaffold"), "a site with scaffold")
	Calendar.advance_slot() # the afternoon shift shows as it begins: 2 of 4
	assert_eq(town.plot_view("fb_plot_3").plot_prompt(), "Building: Kitchen garden (50%)")
	Calendar.advance_slot() # evening: nobody works
	assert_eq(town.plot_view("fb_plot_3").plot_prompt(), "Building: Kitchen garden (50%)")
	Calendar.sleep() # morning: the morning's work is there on waking → done
	assert_eq(GameState.data["town"]["plots"].get("fb_plot_3"), "garden_small")
	assert_string_contains(town.message_text(), "The Kitchen garden is finished.")
	assert_eq(town.plot_view("fb_plot_3").plot_prompt(), "Kitchen garden")


func test_helper_page_shows_jobs_and_caps() -> void:
	town.plan("fb_plot_4", "house_barjeel")
	town.fill_crate("fb_plot_4")
	town.open_plot("fb_plot_4")
	var menu: TownMenu = town.menu
	assert_true(menu.press("Give Ustad Juma the word"))
	var texts: Array = menu.buttons().map(func(b: Button) -> String: return b.text)
	assert_true(texts.has("[  ] Salem — mends fishing nets"), "the list shows what each person is doing")
	assert_true(menu.press("[  ] Salem"))
	assert_true(menu.press("[  ] Rashid"))
	var hilal: Button = menu.buttons().filter(func(b: Button) -> bool: return b.text.contains("Hilal"))[0]
	assert_true(hilal.disabled, "cap 2 on a medium building")
	assert_true(menu.press("Give the word (2 helpers)"))
	assert_eq(GameState.data["town"]["works"]["fb_plot_4"]["helpers"], ["salem", "rashid"])
	menu.close()


func test_humaid_helps_for_a_slot() -> void:
	town.plan("fb_plot_4", "house_barjeel")
	town.fill_crate("fb_plot_4")
	town.give_word("fb_plot_4", ["salem", "rashid"])
	assert_eq(town.help_reason("fb_plot_4"), "")
	var said: String = town.help("fb_plot_4")
	assert_string_contains(said, "You work beside Ustad Juma")
	assert_eq(Calendar.slot(), &"afternoon", "helping costs one slot")
	assert_eq(int(GameState.data["town"]["works"]["fb_plot_4"]["progress"]), 5, "Humaid 1 at once, then the afternoon 2 + 2")


func test_no_help_in_the_evening() -> void:
	town.plan("fb_plot_4", "house_barjeel")
	town.fill_crate("fb_plot_4")
	town.give_word("fb_plot_4", [])
	GameState.data["calendar"]["slot"] = "evening"
	assert_eq(town.help_reason("fb_plot_4"), "The workers have stopped for the day.")


func test_well_is_mornings_only() -> void:
	watch_signals(town)
	GameState.data["calendar"]["slot"] = "afternoon"
	town.go_down_the_well()
	assert_signal_not_emitted(town, "well_entered")
	assert_eq(town.message_text(), "The Well is entered in the morning.")
	GameState.data["calendar"]["slot"] = "morning"
	town.go_down_the_well()
	assert_signal_emitted(town, "well_entered")


func test_arrival_reports_what_finished_while_away() -> void:
	GameState.data["town"]["plans"]["fb_plot_6"] = {"building": "garden_small", "crate": {"old_timber": 2, "rope": 2}, "helpers": []}
	GameState.data["town"]["queue"] = ["fb_plot_6"]
	GameState.data["calendar"]["day"] = 34
	GameState.data["calendar"]["slot"] = "evening" # day 33 afternoon + day 34 morning and afternoon passed
	var t2: Node = TOWN.instantiate()
	t2.set(&"auto_route", false)
	add_child_autofree(t2)
	assert_eq(GameState.data["town"]["plots"].get("fb_plot_6"), "garden_small")
	assert_string_contains(t2.message_text(), "While you were away")


func test_bag_shows_what_sits_in_site_crates() -> void:
	town.plan("fb_plot_3", "garden_small")
	town.fill_crate("fb_plot_3")
	var bag: InventoryScreen = town.find_children("*", "InventoryScreen", true, false)[0]
	bag.open()
	assert_string_contains(bag.footer_text(), "In site crates: 2 old timber, 2 rope")
	bag.close()


func test_town_survives_save_and_load() -> void:
	town.plan("fb_plot_3", "garden_small")
	town.fill_crate("fb_plot_3")
	town.plan("fb_plot_4", "workshop")
	town.put_in("fb_plot_4", {})
	assert_eq(SaveService.save(1), OK)
	GameState.reset()
	assert_eq(SaveService.load(1), OK)
	assert_eq(GameState.data["town"]["plans"]["fb_plot_3"]["crate"], {"old_timber": 2, "rope": 2})
	assert_true(GameState.data["town"]["plans"].has("fb_plot_4"))
	assert_true(town.plot_view("fb_plot_3").has_crate(), "redrawn on load")


# --- M10 Codex review ------------------------------------------------------------------------------

func test_review5_an_empty_plot_has_no_crate_to_focus() -> void:
	var v: PlotView = town.plot_view("fb_plot_3")
	var crate: Interactable = v.get_node("CratePoint")
	var h: HumaidController = town.get_node("%Humaid")
	h.global_position = crate.global_position - Vector3(0, 0.85, 0)
	await wait_physics_frames(6)
	assert_ne(h.focused_interactable(), crate, "a hidden crate never takes focus")
	town.plan("fb_plot_3", "garden_small")
	await wait_physics_frames(6)
	assert_eq(h.focused_interactable(), crate, "a plan brings it back")


func test_review7_town_changed_names_every_plot_that_changed() -> void:
	town.plan("fb_plot_3", "garden_small")
	town.fill_crate("fb_plot_3")
	town.give_word("fb_plot_3", []) # running
	town.plan("fb_plot_6", "garden_small")
	town.fill_crate("fb_plot_6")
	town.give_word("fb_plot_6", []) # queued behind it
	var seen: Array = []
	var cb := func(p: StringName) -> void: seen.append(String(p))
	EventBus.town_changed.connect(cb)
	TownRules.cancel_build(GameState.data, "fb_plot_3")
	town.call(&"_after_action", "fb_plot_3")
	assert_true(seen.has("fb_plot_3") and seen.has("fb_plot_6"), "the queued job that started is named too")
	seen.clear()
	Calendar.advance_slot() # partial progress on plot 6
	EventBus.town_changed.disconnect(cb)
	assert_true(seen.has("fb_plot_6"), "progress counts as a change")


func test_review6_a_new_run_never_rewinds_into_an_older_runs_checkpoint() -> void:
	GameState.set_flag(&"run_id", "old")
	assert_eq(SaveService.save(SaveService.AUTOSAVE_SLOT), OK)
	assert_true(Calendar.has_rewind_point())
	Calendar.start_new_run()
	assert_false(Calendar.has_rewind_point(), "the old run's week is not this run's")
