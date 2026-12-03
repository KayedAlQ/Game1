extends GutTest
## M11 step 2: dragged strokes become falaj jobs in the shared construction system; Hamdan digs them;
## water flows only once a job is finished (design/gdd/falaj-routing.md R6–R9, F5–F8).

const D := "fereej_al_bir"
var st: Dictionary


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	st = GameState.data
	st["inventory"] = {}
	st["storage"] = {"coral_stone": 50, "old_timber": 50, "rope": 50, "iron_nails": 50}
	st["calendar"]["day"] = 33
	st["town"]["clock"] = {"day": 33, "slot": "morning"}


func after_each() -> void:
	GameState.reset()


## Cells along the street (i = 7) from j0 down to j1 (j decreasing = toward the square).
func _street(j0: int, j1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var step: int = -1 if j1 < j0 else 1
	for j in range(j0, j1 + step, step):
		out.append(Vector2i(7, j))
	return out


func _pieces() -> Dictionary:
	return st["town"]["falaj"][D]["pieces"]


## Plans a stroke, fills its crate, gives the word; returns the job key.
func _ready_job(cells: Array[Vector2i], helpers: Array = []) -> String:
	var r: Dictionary = FalajRules.plan_stroke(st, D, cells)
	assert_eq(r["reason"], "")
	TownRules.fill_from_storeroom(st, r["key"])
	assert_eq(TownRules.give_word(st, r["key"], helpers), "")
	ConstructionRules.try_start(st) # the check point the scene runs after every action
	return r["key"]


func test_new_game_has_an_empty_falaj() -> void:
	assert_eq(st["town"]["falaj"], {D: {"pieces": {}, "closed": [], "next": 1}})


func test_a_stroke_from_the_head_becomes_one_job_with_its_cost() -> void:
	var r: Dictionary = FalajRules.plan_stroke(st, D, _street(37, 32)) # head + 5 new cells
	assert_eq(r["reason"], "")
	var key: String = r["key"]
	assert_eq(key, "falaj:%s:1" % D)
	var pl: Dictionary = st["town"]["plans"][key]
	assert_eq((pl["falaj"]["cells"] as Dictionary).size(), 5, "the head itself isn't a piece")
	assert_eq(pl["falaj"]["start"], "7,36", "the crate sits at the first new cell")
	assert_eq(pl["falaj"]["cells"]["7,36"], {"k": "s", "o": FalajGrid.N | FalajGrid.S}, "opens to the head")
	assert_eq(pl["falaj"]["cells"]["7,32"], {"k": "s", "o": FalajGrid.N}, "a dead end for now")
	assert_eq(TownRules.job_cost(pl), {"coral_stone": 3}, "1 coral per 2 cells, rounded up")
	assert_eq(TownRules.job_points(pl), 5)
	assert_eq(TownRules.job_name(pl), "channel (5 cells)")
	assert_eq(st["storage"]["coral_stone"], 50, "planning is free")


func test_strokes_are_refused_on_plots_crossings_and_bad_paths() -> void:
	assert_ne(FalajRules.plan_stroke(st, D, [Vector2i(2, 19), Vector2i(3, 19)])["reason"], "", "into a plot")
	assert_ne(FalajRules.plan_stroke(st, D, [Vector2i(7, 30), Vector2i(8, 31)])["reason"], "", "diagonal step")
	assert_ne(FalajRules.plan_stroke(st, D, [Vector2i(7, 30), Vector2i(7, 31), Vector2i(7, 30)])["reason"], "", "doubles back")
	var first: Dictionary = FalajRules.plan_stroke(st, D, _street(30, 26))
	assert_eq(first["reason"], "")
	var cross: Dictionary = FalajRules.plan_stroke(st, D, [Vector2i(6, 28), Vector2i(7, 28), Vector2i(8, 28)])
	assert_ne(cross["reason"], "", "can't cross another channel mid-stroke")


func test_a_branch_from_a_planned_channel_turns_it_into_a_split() -> void:
	var main: String = FalajRules.plan_stroke(st, D, _street(37, 30))["key"]
	var branch: Dictionary = FalajRules.plan_stroke(st, D, [Vector2i(7, 33), Vector2i(8, 33), Vector2i(9, 33)])
	assert_eq(branch["reason"], "")
	var cell: Dictionary = st["town"]["plans"][main]["falaj"]["cells"]["7,33"]
	assert_eq(FalajGrid.kind_of(cell), "split", "the main channel's cell gets the branch opening")
	assert_eq(TownRules.job_cost(st["town"]["plans"][main]), {"coral_stone": 4, "old_timber": 1}, "6 plain → 3, + a split")
	assert_false((st["town"]["plans"][branch["key"]]["falaj"]["cells"] as Dictionary).has("7,33"))


func test_no_four_way_from_a_drag() -> void:
	FalajRules.plan_stroke(st, D, _street(37, 30))
	FalajRules.plan_stroke(st, D, [Vector2i(7, 33), Vector2i(8, 33)])
	assert_ne(FalajRules.plan_stroke(st, D, [Vector2i(7, 33), Vector2i(6, 33)])["reason"], "", "4-way = a cistern")


func test_hamdan_digs_and_water_flows_only_when_finished() -> void:
	var key: String = _ready_job(_street(37, 34)) # 3 cells, 3 work points
	assert_true(st["town"]["works"].has(key), "the word + a full crate + Hamdan free: started")
	assert_eq(st["town"]["works"][key]["builder"], "hamdan")
	assert_eq(_pieces(), {}, "nothing flows while it's dug")
	ConstructionRules.catch_up(st, 33, &"afternoon")
	assert_eq(_pieces(), {}, "2 of 3: still no water")
	ConstructionRules.catch_up(st, 34, &"morning")
	assert_eq(_pieces().size(), 3, "finished: the pieces are real")
	var r: Dictionary = FalajRules.solve(st, D)
	assert_true(r["wet"].has("7,34"))


func test_juma_and_hamdan_work_side_by_side() -> void:
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.give_word(st, "fb_plot_3", [])
	var key: String = _ready_job(_street(37, 34)) # its try_start starts both
	assert_true(st["town"]["works"].has("fb_plot_3"))
	assert_true(st["town"]["works"].has(key), "each lead takes a job of his own kind")


func test_a_lead_can_help_the_other_as_one_helper() -> void:
	var key: String = _ready_job(_street(37, 30), ["juma"]) # 7 points
	assert_eq(st["town"]["works"][key]["helpers"], ["juma"])
	TownRules.plan(st, "fb_plot_3", "house_coral")
	TownRules.fill_from_storeroom(st, "fb_plot_3")
	TownRules.give_word(st, "fb_plot_3", [])
	ConstructionRules.try_start(st)
	assert_false(st["town"]["works"].has("fb_plot_3"), "Juma is busy helping Hamdan")
	assert_eq(TownRules.waiting_reason(st, "fb_plot_3"), "Ustad Juma is helping on the channel (7 cells)")
	ConstructionRules.catch_up(st, 33, &"afternoon")
	assert_eq(int(st["town"]["works"][key]["progress"]), 3, "Hamdan 2 + Juma as a helper 1")


func test_helper_caps_follow_the_job_size() -> void:
	var r: Dictionary = FalajRules.plan_stroke(st, D, _street(37, 34))
	TownRules.fill_from_storeroom(st, r["key"])
	assert_ne(TownRules.give_word(st, r["key"], ["salem", "rashid", "hilal"]), "", "≤ 8 points: at most 2")
	assert_eq(TownRules.give_word(st, r["key"], ["salem", "rashid"]), "")


func test_humaid_helps_only_on_jobs_over_four_points() -> void:
	var small: String = _ready_job(_street(37, 34))
	assert_ne(TownRules.can_help(st, small), "")
	ConstructionRules.catch_up(st, 35, &"morning")
	var big: String = _ready_job([Vector2i(7, 34), Vector2i(7, 33), Vector2i(7, 32), Vector2i(7, 31), Vector2i(7, 30), Vector2i(7, 29)])
	assert_eq(TownRules.can_help(st, big), "")


func test_gates_and_cisterns_on_a_planned_job() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 32))["key"]
	assert_eq(FalajRules.set_kind(st, key, "7,34", "g"), "")
	assert_eq(TownRules.job_cost(st["town"]["plans"][key]), {"coral_stone": 2, "old_timber": 1, "iron_nails": 1})
	assert_ne(FalajRules.set_kind(st, key, "7,32", "g"), "", "a gate needs a straight run")
	assert_eq(FalajRules.set_kind(st, key, "7,33", "c"), "")
	assert_eq(TownRules.job_points(st["town"]["plans"][key]), 1 + 4 + 2 + 1 + 1)


func test_gates_toggle_for_free_and_steer_the_water() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 33))["key"]
	FalajRules.set_kind(st, key, "7,35", "g")
	TownRules.fill_from_storeroom(st, key)
	TownRules.give_word(st, key, [])
	ConstructionRules.catch_up(st, 36, &"morning")
	assert_eq(_pieces().size(), 4)
	var stock: Dictionary = st["storage"].duplicate()
	assert_eq(FalajRules.toggle_gate(st, D, "7,35"), "")
	assert_false(FalajRules.solve(st, D)["wet"].has("7,34"), "closed: dry beyond it")
	FalajRules.toggle_gate(st, D, "7,35")
	assert_true(FalajRules.solve(st, D)["wet"].has("7,34"))
	assert_eq(st["storage"], stock, "gates are free")
	assert_ne(FalajRules.toggle_gate(st, D, "7,36"), "", "not a gate")


func test_remove_a_stretch_half_back_to_the_storeroom() -> void:
	var key: String = _ready_job(_street(37, 30)) # 7 plain = 4 coral
	ConstructionRules.catch_up(st, 37, &"morning")
	assert_eq(_pieces().size(), 7)
	var before: int = int(st["storage"]["coral_stone"])
	var r: Dictionary = FalajRules.remove_stretch(st, D, "7,33")
	assert_eq(r["reason"], "")
	assert_eq(_pieces().size(), 0, "the whole run between junctions")
	assert_eq(int(st["storage"]["coral_stone"]) - before, 2, "half of 4 coral")
	assert_false(st["town"]["plans"].has(key))


func test_cancel_before_digging_returns_the_crate_in_full() -> void:
	var r: Dictionary = FalajRules.plan_stroke(st, D, _street(37, 32))
	TownRules.fill_from_storeroom(st, r["key"])
	assert_eq(int(st["storage"]["coral_stone"]), 47)
	TownRules.cancel_plan(st, r["key"])
	assert_eq(int(st["storage"]["coral_stone"]), 50)


func test_the_bag_line_counts_falaj_crates() -> void:
	var r: Dictionary = FalajRules.plan_stroke(st, D, _street(37, 32))
	TownRules.fill_from_storeroom(st, r["key"])
	assert_eq(TownRules.crate_totals(st), {"coral_stone": 3})


func test_save_v12_and_validation() -> void:
	assert_gte(SaveMigrations.CURRENT, 12)
	var old: Dictionary = StateSchema.defaults()
	old["town"].erase("falaj")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 11, "state": old})
	assert_eq(out["state"]["town"]["falaj"], {D: {"pieces": {}, "closed": [], "next": 1}})
	var key: String = _ready_job(_street(37, 30))
	FalajRules.plan_stroke(st, D, [Vector2i(6, 20), Vector2i(5, 20)])
	assert_eq(StateSchema.validate(st), "")
	var bad: Dictionary = st.duplicate(true)
	bad["town"]["falaj"][D]["pieces"]["2,19"] = {"k": "s", "o": 10}
	assert_ne(StateSchema.validate(bad), "", "a piece on a plot")
	bad = st.duplicate(true)
	bad["town"]["falaj"][D]["closed"] = ["7,20"]
	assert_ne(StateSchema.validate(bad), "", "a closed gate that isn't a gate")
	bad = st.duplicate(true)
	bad["town"]["works"][key]["builder"] = "juma"
	assert_ne(StateSchema.validate(bad), "", "a falaj job led by the mason")
	bad = st.duplicate(true)
	bad["town"]["falaj"][D]["pieces"]["7,34"] = {"k": "s", "o": 5}
	assert_ne(StateSchema.validate(bad), "", "a finished piece where a job is being dug")


# --- M11 playtest: removing planned pieces (Kayed: "I can't remove a planned piece if I change my mind")

func test_erasing_the_end_of_a_plan_trims_it() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 32))["key"] # 36..32
	assert_eq(FalajRules.erase_planned(st, D, ["7,32"]), "")
	var cells: Dictionary = st["town"]["plans"][key]["falaj"]["cells"]
	assert_eq(cells.size(), 4)
	assert_eq(cells["7,33"]["o"], FalajGrid.N, "the new end is a dead end")


func test_erasing_the_middle_splits_the_plan_in_two() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 30)) ["key"] # 36..30
	assert_eq(FalajRules.erase_planned(st, D, ["7,33"]), "")
	var falaj_plans: Array = st["town"]["plans"].keys().filter(func(k: String) -> bool: return FalajRules.is_key(k))
	assert_eq(falaj_plans.size(), 2, "two shorter plans")
	assert_eq((st["town"]["plans"][key]["falaj"]["cells"] as Dictionary).keys().size(), 3, "the part with the crate keeps its job")
	var other: String = falaj_plans.filter(func(k: String) -> bool: return k != key)[0]
	assert_eq((st["town"]["plans"][other]["falaj"]["cells"] as Dictionary).size(), 3)
	assert_eq(st["town"]["plans"][other]["crate"], {}, "the new part starts with an empty crate")


func test_erasing_returns_what_the_crate_no_longer_needs() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 32))["key"] # 5 plain = 3 coral
	TownRules.fill_from_storeroom(st, key)
	assert_eq(int(st["storage"]["coral_stone"]), 47)
	FalajRules.erase_planned(st, D, ["7,32", "7,33", "7,34"]) # 2 cells left = 1 coral
	assert_eq(st["town"]["plans"][key]["crate"], {"coral_stone": 1})
	assert_eq(int(st["storage"]["coral_stone"]), 49, "the extra 2 back to the storeroom")


func test_erasing_every_piece_cancels_the_plan_crate_back() -> void:
	var key: String = FalajRules.plan_stroke(st, D, _street(37, 35))["key"]
	TownRules.fill_from_storeroom(st, key)
	FalajRules.erase_planned(st, D, ["7,36", "7,35"])
	assert_false(st["town"]["plans"].has(key))
	assert_eq(int(st["storage"]["coral_stone"]), 50)


func test_erasing_a_branch_unjoins_the_main_channel() -> void:
	var main: String = FalajRules.plan_stroke(st, D, _street(37, 30))["key"]
	var branch: String = FalajRules.plan_stroke(st, D, [Vector2i(7, 33), Vector2i(8, 33), Vector2i(9, 33)])["key"]
	FalajRules.erase_planned(st, D, ["8,33", "9,33"])
	assert_false(st["town"]["plans"].has(branch))
	assert_eq(FalajGrid.kind_of(st["town"]["plans"][main]["falaj"]["cells"]["7,33"]), "straight", "no dangling split")
	assert_eq(TownRules.job_cost(st["town"]["plans"][main]), {"coral_stone": 4})


func test_erasing_never_touches_dug_or_finished_channel() -> void:
	var key: String = _ready_job(_street(37, 34))
	assert_ne(FalajRules.erase_planned(st, D, ["7,35"]), "", "being dug")
	ConstructionRules.catch_up(st, 35, &"morning")
	assert_ne(FalajRules.erase_planned(st, D, ["7,35"]), "", "finished: use Remove (half back)")
	assert_eq(FalajRules.pieces(st, D).size(), 3)
	assert_false(st["town"]["plans"].has(key))


func test_erasing_the_branch_cell_of_a_finished_channel_drops_the_change() -> void:
	_ready_job(_street(37, 32))
	ConstructionRules.catch_up(st, 36, &"morning")
	var b: String = FalajRules.plan_stroke(st, D, [Vector2i(7, 34), Vector2i(8, 34)])["key"]
	FalajRules.erase_planned(st, D, ["8,34"])
	assert_false(st["town"]["plans"].has(b), "only the change to finished channel was left: nothing to dig")
