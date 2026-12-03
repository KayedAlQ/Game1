extends GutTest
## M10 step 2: plots, plans, site crates, the word, helpers, removal and refunds
## (design/gdd/town-district.md R6–R11, F4–F5).

var st: Dictionary


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	st = GameState.data
	st["inventory"] = {}
	st["storage"] = {}


func after_each() -> void:
	GameState.reset()


func test_new_game_has_the_day_one_houses() -> void:
	var town: Dictionary = st["town"]
	assert_eq(town["plots"], {"fb_plot_1": "house_coral", "fb_plot_2": "house_barjeel", "fb_plot_8": "elder_house"})
	assert_eq(town["plans"], {})
	assert_eq(town["queue"], [])
	assert_eq(town["works"], {})
	assert_eq(town["clock"], {"day": 1, "slot": "morning"})


func test_fit_is_category_and_exact_size() -> void:
	assert_true(TownRules.fits("fb_plot_3", "house_coral"), "small home on a small home/garden plot")
	assert_true(TownRules.fits("fb_plot_3", "garden_small"))
	assert_false(TownRules.fits("fb_plot_3", "house_barjeel"), "medium on small: sizes must match")
	assert_false(TownRules.fits("fb_plot_3", "dukkan"), "shop not allowed there")
	assert_false(TownRules.fits("fb_plot_7", "garden_small"), "small garden on a large plot: no")
	assert_true(TownRules.fits("fb_plot_7", "garden_dates"))
	assert_false(TownRules.fits("fb_plot_3", "palace"))


func test_plan_is_free_and_places_an_empty_crate() -> void:
	st["inventory"] = {"coral_stone": 5}
	assert_eq(TownRules.plan(st, "fb_plot_3", "house_coral"), "")
	assert_eq(st["town"]["plans"]["fb_plot_3"], {"building": "house_coral", "crate": {}, "helpers": []})
	assert_eq(st["inventory"], {"coral_stone": 5}, "planning takes nothing")
	assert_eq(TownRules.plot_state(st, "fb_plot_3"), &"planned")
	assert_ne(TownRules.plan(st, "fb_plot_3", "garden_small"), "", "one plan per plot")
	assert_ne(TownRules.plan(st, "fb_plot_4", "house_coral"), "", "must fit")


func test_put_in_is_capped_at_need_and_bag() -> void:
	# F5 worked example, step 1: workshop on plot 4 (3 coral, 4 timber, 3 nails).
	st["inventory"] = {"coral_stone": 1, "old_timber": 4}
	st["storage"] = {"coral_stone": 5, "iron_nails": 2}
	TownRules.plan(st, "fb_plot_4", "workshop")
	var moved: Dictionary = TownRules.put_in(st, "fb_plot_4", {"coral_stone": 1, "old_timber": 6, "rope": 2})
	assert_eq(moved, {"coral_stone": 1, "old_timber": 4}, "capped at need; rope isn't in the cost")
	assert_eq(st["town"]["plans"]["fb_plot_4"]["crate"], {"coral_stone": 1, "old_timber": 4})
	assert_eq(st["inventory"], {}, "the bag gave what went in")
	assert_eq(TownRules.needed(st, "fb_plot_4"), {"coral_stone": 2, "iron_nails": 3})


func test_fill_from_storeroom_then_short_one_nail() -> void:
	# F5 steps 2–3.
	st["inventory"] = {"coral_stone": 1, "old_timber": 4}
	st["storage"] = {"coral_stone": 5, "iron_nails": 2}
	TownRules.plan(st, "fb_plot_4", "workshop")
	TownRules.put_in(st, "fb_plot_4", {"coral_stone": 1, "old_timber": 4})
	var moved: Dictionary = TownRules.fill_from_storeroom(st, "fb_plot_4")
	assert_eq(moved, {"coral_stone": 2, "iron_nails": 2})
	assert_eq(st["storage"], {"coral_stone": 3})
	assert_eq(TownRules.needed(st, "fb_plot_4"), {"iron_nails": 1})
	assert_false(TownRules.crate_full(st, "fb_plot_4"))
	assert_eq(TownRules.needed_text(st, "fb_plot_4"), "1 iron nails")
	st["storage"]["iron_nails"] = 1 # weekly salvage brings one more; nothing moves by itself
	assert_false(TownRules.crate_full(st, "fb_plot_4"))
	TownRules.fill_from_storeroom(st, "fb_plot_4")
	assert_true(TownRules.crate_full(st, "fb_plot_4"))
	assert_eq(TownRules.fill_from_storeroom(st, "fb_plot_4"), {}, "a full crate takes nothing")


func test_cancel_before_work_returns_the_whole_crate_to_the_storeroom() -> void:
	st["inventory"] = {"coral_stone": 1, "old_timber": 4}
	st["storage"] = {"coral_stone": 5, "iron_nails": 2}
	TownRules.plan(st, "fb_plot_4", "workshop")
	TownRules.put_in(st, "fb_plot_4", {"coral_stone": 1, "old_timber": 4})
	TownRules.fill_from_storeroom(st, "fb_plot_4")
	assert_eq(TownRules.cancel_plan(st, "fb_plot_4"), "")
	assert_eq(st["storage"], {"coral_stone": 6, "old_timber": 4, "iron_nails": 2}, "all back, in full, to the storeroom")
	assert_eq(st["inventory"], {})
	assert_false(st["town"]["plans"].has("fb_plot_4"))
	assert_eq(TownRules.plot_state(st, "fb_plot_4"), &"empty")


func test_change_plan_keeps_matching_crate_items() -> void:
	st["storage"] = {"coral_stone": 9, "old_timber": 9}
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	TownRules.fill_from_storeroom(st, "fb_plot_4") # coral 6, timber 3 (no rope in storage)
	TownRules.give_word(st, "fb_plot_4", [])
	assert_eq(TownRules.change_plan(st, "fb_plot_4", "workshop"), "")
	assert_eq(st["town"]["plans"]["fb_plot_4"]["crate"], {"coral_stone": 3, "old_timber": 3}, "kept up to the new cost")
	assert_eq(st["storage"], {"coral_stone": 6, "old_timber": 6}, "the rest back to the storeroom")
	assert_false("fb_plot_4" in st["town"]["queue"], "the word must be given again")


func test_crate_contents_are_reserved_and_totalled() -> void:
	st["storage"] = {"coral_stone": 9, "old_timber": 9}
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.plan(st, "fb_plot_6", "garden_small")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.fill_from_storeroom(st, "fb_plot_6")
	assert_eq(TownRules.crate_totals(st), {"coral_stone": 4, "old_timber": 4})
	assert_eq(TownRules.crate_totals_text(st), "4 coral stone, 4 old timber")
	assert_eq(Storage.count("coral_stone"), 5, "crate contents no longer count as stored")


func test_give_word_and_helper_rules() -> void:
	TownRules.plan(st, "fb_plot_3", "house_coral")
	assert_ne(TownRules.give_word(st, "fb_plot_3", ["salem"]), "", "small buildings take the builder only")
	assert_eq(TownRules.give_word(st, "fb_plot_3", []), "", "the word can be given before the crate is full")
	assert_eq(st["town"]["queue"], ["fb_plot_3"])
	assert_eq(TownRules.plot_state(st, "fb_plot_3"), &"waiting")
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	assert_ne(TownRules.give_word(st, "fb_plot_4", ["salem", "rashid", "hilal"]), "", "cap 2 on medium")
	assert_ne(TownRules.give_word(st, "fb_plot_4", ["nobody"]), "", "unknown helper")
	assert_ne(TownRules.give_word(st, "fb_plot_4", ["juma"]), "", "the builder isn't a helper")
	assert_eq(TownRules.give_word(st, "fb_plot_4", ["salem", "rashid"]), "")
	assert_eq(TownRules.helper_status(st, "salem"), "helping on the Wind-tower house")
	assert_eq(TownRules.helper_status(st, "hilal"), "carries water from the Well", "free: shows their job")
	assert_false(TownRules.helper_free(st, "salem"))
	TownRules.plan(st, "fb_plot_7", "garden_dates")
	assert_ne(TownRules.give_word(st, "fb_plot_7", ["salem"]), "", "already helping elsewhere")
	assert_eq(TownRules.give_word(st, "fb_plot_7", ["hilal", "saeed"]), "")


func test_move_to_front() -> void:
	for p: String in ["fb_plot_3", "fb_plot_6"]:
		TownRules.plan(st, p, "garden_small")
		TownRules.give_word(st, p, [])
	assert_eq(TownRules.move_to_front(st, "fb_plot_6"), "")
	assert_eq(st["town"]["queue"], ["fb_plot_6", "fb_plot_3"])
	assert_ne(TownRules.move_to_front(st, "fb_plot_4"), "", "not in the queue")


func test_lived_in_houses_cannot_be_replaced_or_removed() -> void:
	assert_true(TownRules.is_lived_in(st, "fb_plot_1"))
	assert_eq(TownRules.plan(st, "fb_plot_1", "dukkan"), "Someone lives here.")
	assert_eq(TownRules.remove(st, "fb_plot_1")["reason"], "Someone lives here.")


func test_remove_is_instant_half_to_the_storeroom() -> void:
	st["town"]["plots"]["fb_plot_4"] = "house_barjeel" # 6 coral, 3 timber, 2 rope; nobody lives there
	var r: Dictionary = TownRules.remove(st, "fb_plot_4")
	assert_eq(r["reason"], "")
	assert_eq(r["refund"], {"coral_stone": 3, "old_timber": 1, "rope": 1}, "F4: floor of half")
	assert_eq(st["storage"], {"coral_stone": 3, "old_timber": 1, "rope": 1})
	assert_eq(TownRules.plot_state(st, "fb_plot_4"), &"empty")


func test_replacing_with_the_same_building_is_refused() -> void:
	st["town"]["plots"]["fb_plot_4"] = "workshop"
	assert_eq(TownRules.plan(st, "fb_plot_4", "workshop"), "already built here")
	assert_eq(TownRules.plan(st, "fb_plot_4", "house_barjeel"), "")
	assert_eq(TownRules.plot_state(st, "fb_plot_4"), &"planned", "a built plot can carry a plan")


func test_remove_keeps_a_waiting_replacement_plan() -> void:
	st["town"]["plots"]["fb_plot_4"] = "workshop"
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	TownRules.remove(st, "fb_plot_4")
	assert_true(st["town"]["plans"].has("fb_plot_4"))
	assert_false(st["town"]["plots"].has("fb_plot_4"))


func test_half_refund_rounds_down_per_item() -> void:
	assert_eq(TownRules.half(({"coral_stone": 6, "old_timber": 3, "rope": 1}) as Dictionary), {"coral_stone": 3, "old_timber": 1})


func test_validate_accepts_defaults_and_rejects_bad_towns() -> void:
	assert_eq(TownRules.validate(TownRules.new_town()), "")
	var bad: Dictionary = TownRules.new_town()
	bad["plots"]["fb_plot_3"] = "house_barjeel"
	assert_ne(TownRules.validate(bad), "", "misfit")
	bad = TownRules.new_town()
	bad["plots"]["nowhere"] = "house_coral"
	assert_ne(TownRules.validate(bad), "", "unknown plot")
	bad = TownRules.new_town()
	bad["plans"]["fb_plot_3"] = {"building": "house_coral", "crate": {"rope": 1}, "helpers": []}
	assert_ne(TownRules.validate(bad), "", "crate item not in the cost")
	bad = TownRules.new_town()
	bad["plans"]["fb_plot_3"] = {"building": "house_coral", "crate": {"coral_stone": 5}, "helpers": []}
	assert_ne(TownRules.validate(bad), "", "crate holds more than the cost")
	bad = TownRules.new_town()
	bad["works"]["fb_plot_3"] = {"building": "house_coral", "progress": 4, "builder": "juma", "helpers": []}
	assert_ne(TownRules.validate(bad), "", "progress must be below the work points")
	bad = TownRules.new_town()
	bad["works"]["fb_plot_4"] = {"building": "house_barjeel", "progress": 0, "builder": "juma", "helpers": ["salem", "rashid", "hilal"]}
	assert_ne(TownRules.validate(bad), "", "over the helper cap")
	bad = TownRules.new_town()
	bad["works"]["fb_plot_3"] = {"building": "house_coral", "progress": 0, "builder": "juma", "helpers": []}
	bad["works"]["fb_plot_6"] = {"building": "garden_small", "progress": 0, "builder": "juma", "helpers": []}
	assert_ne(TownRules.validate(bad), "", "one builder on two jobs")
	bad = TownRules.new_town()
	bad["queue"] = ["fb_plot_3"]
	assert_ne(TownRules.validate(bad), "", "a queued plot needs a plan")
