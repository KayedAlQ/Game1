extends GutTest
## M12: residents, homes and jobs, the checklist, seal strength, alignment and save v13
## (design/gdd/residents-seal.md R2–R10, F1–F7).

const D := "fereej_al_bir"
var st: Dictionary


func before_each() -> void:
	GameState.reset()
	GameState.data["town"]["residents"]["juma"]["work"] = "builder" # M12 playtest: the leads are taken on first
	GameState.data["town"]["residents"]["hamdan"]["work"] = "falaj_keeper"
	st = GameState.data
	st["inventory"] = {}
	st["storage"] = {"coral_stone": 60, "old_timber": 60, "rope": 60, "iron_nails": 60}
	st["calendar"]["day"] = 33
	st["town"]["clock"] = {"day": 33, "slot": "morning"}


func after_each() -> void:
	GameState.reset()


## Builds `building` on `plot` at once (tests skip the digging).
func _build(plot: String, building: String) -> void:
	st["town"]["plots"][plot] = building


## Finished channel from the falaj head down the street (i = 7) with short branches to the lots:
## east to plot 8 (j 33), plot 7 (j 26), plot 5 (j 14); west to plot 2 (j 20), plot 1 (j 15).
## It stops one cell before the Well (no water to the Well).
func _water_everything() -> void:
	var pieces: Dictionary = FalajRules.pieces(st, D)
	var east: Array = [33, 26, 14]
	var west: Array = [20, 15]
	for j in range(36, 6, -1):
		var o: int = FalajGrid.N | FalajGrid.S
		if j == 7:
			o = FalajGrid.N
		if j in east:
			o |= FalajGrid.E
		if j in west:
			o |= FalajGrid.W
		pieces["7,%d" % j] = {"k": "s", "o": o}
	for j: int in east:
		pieces["8,%d" % j] = {"k": "s", "o": FalajGrid.E | FalajGrid.W}
		pieces["9,%d" % j] = {"k": "s", "o": FalajGrid.W}
	for j: int in west:
		pieces["6,%d" % j] = {"k": "s", "o": FalajGrid.E | FalajGrid.W}
		pieces["5,%d" % j] = {"k": "s", "o": FalajGrid.E}


func test_roster_ten_on_day_one_in_the_three_houses() -> void:
	var present: Array = st["town"]["residents"].keys()
	assert_eq(present.size(), 10)
	assert_eq(st["town"]["residents"]["salem"]["home"], "fb_plot_1")
	assert_eq(st["town"]["residents"]["juma"], {"home": "fb_plot_2", "work": "builder", "role": ""})
	assert_eq(st["town"]["residents"]["hamdan"]["work"], "falaj_keeper")
	assert_false(st["town"]["residents"].has("khalfan"), "Khalfan is still below the Well")
	for id: String in ResidentData.resident_ids():
		var r: ResidentDef = ResidentData.resident(id)
		assert_not_null(r, id)
		assert_ne(r.craft_line, "", id)


func test_khalfan_arrives_when_he_comes_home() -> void:
	st["flags"]["person_khalfan"] = "home"
	var arrived: Array = ResidentRules.sync_arrivals(st)
	assert_eq(arrived, ["khalfan"])
	assert_eq(st["town"]["residents"]["khalfan"], {"home": "", "work": "", "role": ""}, "unhoused and jobless at first")
	assert_eq(ResidentRules.sync_arrivals(st), [], "only once")


func test_homes_respect_slots_and_finished_buildings() -> void:
	st["flags"]["person_khalfan"] = "home"
	ResidentRules.sync_arrivals(st)
	assert_ne(ResidentRules.set_home(st, "khalfan", "fb_plot_1"), "", "plot 1 is full (3 of 3)")
	assert_ne(ResidentRules.set_home(st, "khalfan", "fb_plot_3"), "", "nothing built there")
	_build("fb_plot_3", "house_coral")
	assert_eq(ResidentRules.set_home(st, "khalfan", "fb_plot_3"), "")
	assert_ne(ResidentRules.set_home(st, "khalfan", "fb_plot_6"), "", "not a home")


func test_jobs_respect_slots_and_kinds() -> void:
	assert_ne(ResidentRules.set_job(st, "salem", "fb_plot_5"), "", "no workplace built")
	_build("fb_plot_5", "workshop") # 3 work slots
	for id: String in ["salem", "saeed", "rashid"]:
		assert_eq(ResidentRules.set_job(st, id, "fb_plot_5"), "", id)
	assert_ne(ResidentRules.set_job(st, "hilal", "fb_plot_5"), "", "full")
	assert_ne(ResidentRules.set_job(st, "mariam", "fb_plot_5"), "", "children don't take jobs")
	assert_ne(ResidentRules.set_job(st, "juma", "fb_plot_5"), "", "Ustad Juma's work is building")
	assert_ne(ResidentRules.set_job(st, "noura", "fb_plot_1"), "", "a house is not a workplace")


func test_light_roles() -> void:
	assert_eq(ResidentRules.set_role(st, "shamsa", "storyteller"), "")
	assert_ne(ResidentRules.set_role(st, "shamsa", "apprentice"), "", "apprentice is for children")
	assert_eq(ResidentRules.set_role(st, "mariam", "apprentice"), "")
	assert_ne(ResidentRules.set_role(st, "salem", "storyteller"), "", "adults take jobs, not light roles")


func test_unhoused_and_jobless() -> void:
	assert_eq(ResidentRules.unhoused(st), [])
	assert_eq(ResidentRules.jobless(st), ["rashid", "noura", "saeed", "salem", "fatima", "hilal"], "elders and children never count")


func test_lived_in_is_now_about_people() -> void:
	assert_true(TownRules.is_lived_in(st, "fb_plot_1"))
	_build("fb_plot_3", "house_coral")
	_build("fb_plot_4", "house_barjeel")
	for id: String in ["salem", "fatima", "hilal"]:
		ResidentRules.set_home(st, id, "fb_plot_4")
	assert_false(TownRules.is_lived_in(st, "fb_plot_1"), "everyone moved out")
	assert_eq(TownRules.plan(st, "fb_plot_1", "dukkan"), "", "so it can be replaced now")


func test_removing_a_workplace_ends_its_jobs() -> void:
	_build("fb_plot_5", "workshop")
	ResidentRules.set_job(st, "salem", "fb_plot_5")
	TownRules.remove(st, "fb_plot_5")
	assert_eq(st["town"]["residents"]["salem"]["work"], "")


func test_helpers_are_real_residents_now() -> void:
	var job: Dictionary = {"building": "house_barjeel"}
	var c: Array[String] = TownRules.helper_candidates(st["town"], job)
	assert_true(c.has("salem") and c.has("hamdan"), "neighbours and the other trade's lead")
	assert_false(c.has("juma"), "the lead of this trade leads it")
	assert_false(c.has("mariam") or c.has("shamsa"), "no children or elders on a building site")


# --- checklist -----------------------------------------------------------------------------------

func test_needs_tick_and_can_be_lost() -> void:
	var ev: Array = ChecklistRules.update(st)
	assert_true(ChecklistRules.is_ticked(st, "need_nobody_waiting"), "everyone housed on day 1")
	assert_true(ev.any(func(e: Dictionary) -> bool: return e["item"] == "need_nobody_waiting"))
	st["flags"]["person_khalfan"] = "home"
	ResidentRules.sync_arrivals(st)
	assert_false(ChecklistRules.is_ticked(st, "need_nobody_waiting"), "Khalfan is waiting: the tick is lost")
	assert_true(st["town"]["checklist_done"].has("need_nobody_waiting"), "the record of the first tick stays")


func test_wish_chain_one_at_a_time_with_bond_points_once() -> void:
	assert_eq(ChecklistRules.active_wish(st, "juma"), "wish_juma_0")
	_build("fb_plot_5", "workshop")
	ChecklistRules.update(st)
	assert_eq(int(st["bonds"].get("juma", 0)), 4, "a wish gives bond points with its resident")
	assert_eq(ChecklistRules.active_wish(st, "juma"), "wish_juma_1", "the next wish appears")
	TownRules.remove(st, "fb_plot_5")
	ChecklistRules.update(st)
	assert_false(ChecklistRules.is_ticked(st, "wish_juma_0"), "lost")
	_build("fb_plot_5", "workshop")
	ChecklistRules.update(st)
	assert_eq(int(st["bonds"]["juma"]), 4, "re-ticking gives nothing again")


func test_hidden_goal_shows_as_question_marks_until_the_drawing_is_found() -> void:
	_build("fb_plot_3", "garden_small")
	_build("fb_plot_6", "garden_small")
	ChecklistRules.update(st)
	assert_false(ChecklistRules.is_ticked(st, "hidden_palms"), "not before it is revealed")
	assert_eq(ChecklistRules.display_text(st, ResidentData.item("hidden_palms")), "?????")
	assert_false(TownRules.is_unlocked(st, "arish_seat"))
	st["flags"]["found_old_drawing_palms"] = true
	ChecklistRules.update(st)
	assert_true(ChecklistRules.is_ticked(st, "hidden_palms"))
	assert_true(TownRules.is_unlocked(st, "arish_seat"), "the reward building is unlocked")
	assert_eq(TownRules.plan(st, "fb_plot_3", "arish_seat"), "", "and can be planned")


func test_locked_buildings_are_not_offered_until_unlocked() -> void:
	assert_false(TownRules.fitting_buildings_for(st, "fb_plot_3").has("arish_seat"))
	assert_ne(TownRules.plan(st, "fb_plot_3", "arish_seat"), "")
	st["town"]["checklist_done"]["hidden_palms"] = 1
	assert_true(TownRules.fitting_buildings_for(st, "fb_plot_3").has("arish_seat"))


# --- seal --------------------------------------------------------------------------------------------

func test_a_dry_quarter_is_crumbling() -> void:
	var s: Dictionary = SealRules.compute(st, D)
	assert_eq(s["coverage"], 0.0)
	assert_eq(s["gate"], 0.0)
	assert_eq(s["number"], 0)
	assert_eq(s["word"], "Crumbling")


func test_water_and_work_raise_the_seal() -> void:
	_water_everything()
	var dry_jobs: Dictionary = SealRules.compute(st, D)
	assert_eq(dry_jobs["coverage"], 1.0, "all three houses watered")
	_build("fb_plot_5", "workshop")
	_build("fb_plot_6", "dukkan")
	_build("fb_plot_7", "garden_dates")
	for pair: Array in [["salem", "fb_plot_5"], ["saeed", "fb_plot_5"], ["noura", "fb_plot_6"], ["fatima", "fb_plot_6"],
			["rashid", "fb_plot_7"], ["hilal", "fb_plot_7"]]:
		assert_eq(ResidentRules.set_job(st, pair[0], pair[1]), "", pair[0])
	ChecklistRules.update(st)
	var s: Dictionary = SealRules.compute(st, D)
	assert_gt(s["strength"], dry_jobs["strength"])
	assert_eq(s["penalty"], 0.0, "nobody jobless")
	assert_gt(s["number"], 50)


func test_ramp_gate() -> void:
	var b: SealBalance = ResidentData.balance()
	assert_eq(SealRules.gate(0.25, b), 0.0)
	assert_eq(SealRules.gate(0.9, b), 1.0)
	assert_almost_eq(SealRules.gate(0.575, b), 0.5, 0.001)


func test_penalty_is_small_and_capped() -> void:
	var b: SealBalance = ResidentData.balance()
	assert_almost_eq(SealRules.penalty(2, 1, b), 0.05, 0.0001)
	assert_almost_eq(SealRules.penalty(20, 20, b), 0.10, 0.0001)


func test_fit_light_role_example() -> void:
	# GDD F3 example shape: an elder in the right home, watered, 1 of 2 likes, no job term → 0.893; +0.05 as storyteller.
	var b: SealBalance = ResidentData.balance()
	assert_almost_eq(SealRules.fit_from(1.0, -1.0, 1.0, 0.5, false, b), 0.893, 0.001)
	assert_almost_eq(SealRules.fit_from(1.0, -1.0, 1.0, 0.5, true, b), 0.943, 0.001)


func test_words() -> void:
	assert_eq(SealRules.word(24), "Crumbling")
	assert_eq(SealRules.word(25), "Fragile")
	assert_eq(SealRules.word(50), "Holding")
	assert_eq(SealRules.word(75), "Strong")


func test_no_blueprint_bonus() -> void:
	_water_everything()
	var mine: float = SealRules.compute(st, D)["strength"]
	# Follow the blueprint for his chosen household: move them into a wind-tower house on plot 4.
	_build("fb_plot_4", "house_barjeel")
	var a0: float = BlueprintAlignment.compute(st, D)
	for id: String in ["salem", "fatima", "hilal"]:
		ResidentRules.set_home(st, id, "fb_plot_4")
	assert_gt(BlueprintAlignment.compute(st, D), a0, "alignment follows where his household lives")
	assert_eq(BlueprintAlignment.compute(st, D), 0.5, "half: no water to the Well")
	assert_true(SealRules.compute(st, D)["strength"] <= mine + 0.2, "strength comes from fit and water only")


# --- save --------------------------------------------------------------------------------------------

func test_save_v13() -> void:
	assert_gte(SaveMigrations.CURRENT, 13)
	var old: Dictionary = StateSchema.defaults()
	old["town"].erase("residents")
	old["town"].erase("checklist_done")
	old["town"].erase("wish_step")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 12, "state": old})
	assert_eq((out["state"]["town"]["residents"] as Dictionary).size(), 10)
	assert_eq(StateSchema.validate(out["state"]), "")


func test_validation_refuses_bad_people() -> void:
	var bad: Dictionary = st.duplicate(true)
	bad["town"]["residents"]["nobody"] = {"home": "", "work": "", "role": ""}
	assert_ne(StateSchema.validate(bad), "")
	bad = st.duplicate(true)
	bad["town"]["residents"]["khalfan"] = {"home": "", "work": "", "role": ""}
	assert_ne(StateSchema.validate(bad), "", "a resident who isn't home yet")
	bad = st.duplicate(true)
	bad["town"]["residents"]["salem"]["home"] = "fb_plot_5"
	assert_ne(StateSchema.validate(bad), "", "not a home")
	bad = st.duplicate(true)
	bad["town"]["residents"]["mariam"]["home"] = "fb_plot_1"
	assert_ne(StateSchema.validate(bad), "", "over the house's slots")
	bad = st.duplicate(true)
	bad["bonds"] = {"salem": -1}
	assert_ne(StateSchema.validate(bad), "")
