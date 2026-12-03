extends GutTest
## M10 step 2: work shifts, the builder's queue, progress and finishing
## (design/gdd/town-district.md R9–R10, F1–F4; Kayed's numbers 2026-12-03).

var st: Dictionary


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	st = GameState.data
	st["inventory"] = {}
	st["storage"] = {"coral_stone": 40, "old_timber": 40, "rope": 40, "iron_nails": 40}


func after_each() -> void:
	GameState.reset()


## Puts time at (day, slot) and moves the town clock there too.
func _at(day: int, slot: String) -> void:
	st["calendar"]["day"] = day
	st["calendar"]["slot"] = slot
	st["town"]["clock"] = {"day": day, "slot": slot}


func _ready_plan(plot: String, building: String, helpers: Array = []) -> void:
	assert_eq(TownRules.plan(st, plot, building), "")
	TownRules.fill_from_storeroom(st, plot)
	assert_eq(TownRules.give_word(st, plot, helpers), "")


func test_shifts_outside_summer_are_morning_and_afternoon() -> void:
	var s: Array = ConstructionRules.shifts_between(33, &"morning", 34, &"morning")
	assert_eq(s, [{"day": 33, "slot": "afternoon"}, {"day": 34, "slot": "morning"}], "a shift counts as it begins")


func test_summer_has_the_morning_shift_only() -> void:
	var s: Array = ConstructionRules.shifts_between(3, &"morning", 5, &"morning")
	assert_eq(s, [{"day": 4, "slot": "morning"}, {"day": 5, "slot": "morning"}])


func test_shift_counts_once_as_time_reaches_it() -> void:
	assert_eq(ConstructionRules.shifts_between(33, &"morning", 33, &"morning"), [])
	assert_eq(ConstructionRules.shifts_between(33, &"morning", 33, &"afternoon"), [{"day": 33, "slot": "afternoon"}])
	assert_eq(ConstructionRules.shifts_between(33, &"afternoon", 33, &"evening"), [], "no work in the evening or at night")
	assert_eq(ConstructionRules.shifts_between(33, &"evening", 34, &"morning"), [{"day": 34, "slot": "morning"}], "waking up = the morning's work")
	assert_eq(ConstructionRules.shifts_between(34, &"morning", 33, &"morning"), [], "never backwards")


func test_playtest_waking_up_the_building_has_grown() -> void:
	# Kayed (M10 playtest): "the building should grow more at the start of the day, in the morning".
	_at(33, "evening")
	_ready_plan("fb_plot_4", "house_barjeel")
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 34, &"morning") # sleep
	assert_eq(int(st["town"]["works"]["fb_plot_4"]["progress"]), 2, "the morning's work is there on waking")


func test_work_starts_when_word_crate_and_builder_line_up() -> void:
	_at(33, "morning")
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.give_word(st, "fb_plot_3", [])
	var ev: Array = ConstructionRules.try_start(st)
	assert_eq(ev, [], "crate not full: waits")
	assert_eq(TownRules.waiting_reason(st, "fb_plot_3"), "crate needs 4 coral stone, 2 old timber")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	ev = ConstructionRules.try_start(st)
	assert_eq(ev.size(), 1)
	assert_eq(ev[0]["kind"], "started")
	assert_eq(TownRules.plot_state(st, "fb_plot_3"), &"building")
	assert_false(st["town"]["plans"].has("fb_plot_3"), "the crate is used up")
	assert_eq(st["town"]["works"]["fb_plot_3"], {"building": "house_coral", "progress": 0, "builder": "juma", "helpers": []})
	assert_eq(int(st["storage"]["coral_stone"]), 36, "paid through the crate only")


func test_crate_full_but_no_word_does_not_start() -> void:
	_at(33, "morning")
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	assert_eq(ConstructionRules.try_start(st), [])
	assert_eq(TownRules.plot_state(st, "fb_plot_3"), &"planned")


func test_builder_alone_small_one_day_outside_summer() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_3", "house_coral")
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 33, &"evening")
	assert_false(st["town"]["plots"].has("fb_plot_3"), "afternoon: 2 of 4")
	var ev: Array = ConstructionRules.catch_up(st, 34, &"morning")
	assert_true(ev.any(func(e: Dictionary) -> bool: return e["kind"] == "finished"), "done when he wakes")
	assert_eq(st["town"]["plots"]["fb_plot_3"], "house_coral")
	assert_eq(st["town"]["works"], {})
	assert_eq(st["town"]["clock"], {"day": 34, "slot": "morning"})


func test_worked_example_house_with_two_helpers_and_humaid() -> void:
	# Medium (8), started day 33 morning with 2 helpers; Humaid helps that morning (+1 at once),
	# afternoon shift 2 + 2 = 4 → 5, next morning 4 → 9 ≥ 8: finished when day 34 begins.
	_at(33, "morning")
	_ready_plan("fb_plot_4", "house_barjeel", ["salem", "rashid"])
	ConstructionRules.try_start(st)
	assert_eq(TownRules.can_help(st, "fb_plot_4"), "")
	ConstructionRules.help_now(st, "fb_plot_4")
	assert_eq(int(st["town"]["works"]["fb_plot_4"]["progress"]), 1, "his part shows at once")
	ConstructionRules.catch_up(st, 33, &"afternoon")
	assert_eq(int(st["town"]["works"]["fb_plot_4"]["progress"]), 5)
	ConstructionRules.catch_up(st, 34, &"morning")
	assert_eq(st["town"]["plots"].get("fb_plot_4"), "house_barjeel")


func test_summer_house_alone_takes_four_days() -> void:
	_at(3, "morning")
	_ready_plan("fb_plot_4", "house_barjeel")
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 6, &"evening")
	assert_false(st["town"]["plots"].has("fb_plot_4"), "3 summer mornings = 6 of 8")
	ConstructionRules.catch_up(st, 7, &"morning")
	assert_eq(st["town"]["plots"].get("fb_plot_4"), "house_barjeel", "4 summer mornings")


func test_large_with_four_helpers_two_summer_days() -> void:
	_at(3, "morning")
	_ready_plan("fb_plot_7", "garden_dates", ["salem", "rashid", "hilal", "saeed"])
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 5, &"morning")
	assert_eq(st["town"]["plots"].get("fb_plot_7"), "garden_dates", "R = 6 → 2 shifts")
	assert_eq(TownRules.helper_status(st, "salem"), "mends fishing nets", "helpers go back to their jobs")


func test_one_builder_one_job_queue_in_order_skipping_unready() -> void:
	_at(33, "morning")
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.give_word(st, "fb_plot_3", []) # crate empty: skipped
	_ready_plan("fb_plot_6", "garden_small")
	_ready_plan("fb_plot_5", "workshop")
	var ev: Array = ConstructionRules.try_start(st)
	assert_eq(ev.size(), 1)
	assert_eq(ev[0]["plot"], "fb_plot_6", "the first ready plan in queue order")
	assert_eq(TownRules.waiting_reason(st, "fb_plot_5"), "Ustad Juma is building the Kitchen garden")
	ConstructionRules.catch_up(st, 34, &"morning") # garden (4) finishes at the end of day 33
	assert_true(st["town"]["works"].has("fb_plot_5"), "then he picks up the next ready job")
	assert_eq(st["town"]["queue"], ["fb_plot_3"])


func test_job_started_mid_catch_up_gets_the_following_shifts() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_6", "garden_small") # 4: done after day 33 (2 shifts)
	_ready_plan("fb_plot_3", "house_coral") # 4: day 34 (2 shifts)
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 35, &"morning")
	assert_eq(st["town"]["plots"].get("fb_plot_6"), "garden_small")
	assert_eq(st["town"]["plots"].get("fb_plot_3"), "house_coral")


func test_replacement_refund_comes_after_the_crate_is_used() -> void:
	_at(33, "morning")
	st["town"]["plots"]["fb_plot_4"] = "house_barjeel" # 6 coral, 3 timber, 2 rope
	st["storage"] = {"coral_stone": 3, "old_timber": 4, "iron_nails": 3}
	_ready_plan("fb_plot_4", "workshop") # crate: 3 coral, 4 timber, 3 nails
	var ev: Array = ConstructionRules.try_start(st)
	assert_eq(ev[0]["kind"], "started")
	assert_false(st["town"]["plots"].has("fb_plot_4"), "the old building comes down when work starts")
	assert_eq(ev[0]["refund"], {"coral_stone": 3, "old_timber": 1, "rope": 1})
	assert_eq(st["inventory"], {"coral_stone": 3, "old_timber": 1, "rope": 1}, "refund: bag first")


func test_cancel_mid_build_half_to_the_storeroom() -> void:
	_at(33, "morning")
	st["storage"] = {}
	st["inventory"] = {"coral_stone": 6, "old_timber": 3, "rope": 2}
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	TownRules.put_in(st, "fb_plot_4", {"coral_stone": 6, "old_timber": 3, "rope": 2})
	TownRules.give_word(st, "fb_plot_4", ["salem"])
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 33, &"afternoon")
	var r: Dictionary = TownRules.cancel_build(st, "fb_plot_4")
	assert_eq(r["reason"], "")
	assert_eq(st["storage"], {"coral_stone": 3, "old_timber": 1, "rope": 1})
	assert_eq(TownRules.plot_state(st, "fb_plot_4"), &"empty")
	assert_true(TownRules.helper_free(st, "salem"))


func test_humaid_helps_only_on_medium_and_large_under_construction() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_3", "house_coral")
	ConstructionRules.try_start(st)
	assert_ne(TownRules.can_help(st, "fb_plot_3"), "", "small: builder only")
	assert_ne(TownRules.can_help(st, "fb_plot_5"), "", "nothing being built there")


func test_humaid_counts_on_top_of_the_helper_cap() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_4", "house_barjeel", ["salem", "rashid"])
	ConstructionRules.try_start(st)
	assert_eq(TownRules.can_help(st, "fb_plot_4"), "", "a full crew can still take him")


func test_catch_up_is_idempotent_and_never_moves_time() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_4", "house_barjeel")
	ConstructionRules.try_start(st)
	ConstructionRules.catch_up(st, 33, &"afternoon")
	ConstructionRules.catch_up(st, 33, &"afternoon")
	assert_eq(int(st["town"]["works"]["fb_plot_4"]["progress"]), 2, "the same shift never counts twice")
	assert_eq(st["calendar"]["day"], 33)
	assert_eq(st["calendar"]["slot"], "morning", "construction reads time, never moves it")


func test_review1_queued_plan_never_demolishes_a_lived_in_house() -> void:
	_at(33, "morning")
	st["town"]["plans"]["fb_plot_1"] = {"building": "dukkan", "crate": {"coral_stone": 2, "old_timber": 3, "rope": 1}, "helpers": []}
	st["town"]["queue"] = ["fb_plot_1"]
	assert_eq(ConstructionRules.try_start(st), [], "every start condition is rechecked")
	assert_eq(st["town"]["plots"]["fb_plot_1"], "house_coral", "the home still stands")
	assert_ne(TownRules.validate(st["town"]), "", "and such a save is refused")


func test_review2_a_builder_who_arrives_mid_interval_works_from_that_day() -> void:
	var real: WorkerDef = TownData.worker("juma")
	var late: WorkerDef = real.duplicate()
	late.present_from_day = 34
	TownData._workers["juma"] = late
	_at(33, "morning")
	_ready_plan("fb_plot_3", "house_coral")
	ConstructionRules.catch_up(st, 35, &"morning")
	TownData._workers["juma"] = real
	assert_eq(st["town"]["plots"].get("fb_plot_3"), "house_coral", "day 34's two shifts were his")


func test_review4_humaid_never_helps_on_a_small_build() -> void:
	_at(33, "morning")
	_ready_plan("fb_plot_6", "garden_small")
	ConstructionRules.try_start(st)
	assert_eq(ConstructionRules.help_now(st, "fb_plot_6"), [])
	assert_eq(int(st["town"]["works"]["fb_plot_6"]["progress"]), 0)


func test_saved_help_records_are_refused() -> void:
	# Since the M10 playtest Humaid's help is added at once; nothing pending may sit in a save.
	_at(33, "morning")
	_ready_plan("fb_plot_4", "house_barjeel")
	ConstructionRules.try_start(st)
	st["town"]["help"] = {"plot": "fb_plot_4", "day": 33, "slot": "morning"}
	assert_ne(TownRules.validate(st["town"]), "")


func test_review4_unqueued_plans_reserve_no_helpers() -> void:
	TownRules.plan(st, "fb_plot_4", "house_barjeel")
	st["town"]["plans"]["fb_plot_4"]["helpers"] = ["salem"]
	assert_ne(TownRules.validate(st["town"]), "")


func test_review3_catch_up_over_an_absurd_interval_is_bounded() -> void:
	_at(1, "morning")
	assert_lte(ConstructionRules.shifts_between(1, &"morning", 100000, &"morning").size(), 2 * ConstructionRules.MAX_CATCH_UP_DAYS)
