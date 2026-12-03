extends GutTest
## M13: bonds and the majlis (design/gdd/majlis-bonds.md R1–R6, F1–F4, Acceptance Criteria 1–18).

var st: Dictionary


func before_each() -> void:
	GameState.reset()
	st = GameState.data
	st["calendar"]["day"] = 3
	st["calendar"]["slot"] = "evening"
	st["town"]["clock"] = {"day": 3, "slot": "evening"}


func after_each() -> void:
	GameState.reset()


func _rebuild_majlis() -> void:
	st["town"]["plots"][MajlisRules.PLOT] = "majlis"


# --- bond points and tiers (AC1–AC4, AC15) -------------------------------------------------------------

func test_tier_from_points() -> void:
	var b: BondBalance = BondRules.balance()
	for pair: Array in [[0, 0], [9, 0], [10, 1], [24, 1], [25, 2], [44, 2], [45, 3], [70, 4], [99, 4], [100, 5]]:
		assert_eq(BondRules.tier_of(int(pair[0]), b), int(pair[1]), "%d points" % pair[0])


func test_thresholds_are_data() -> void:
	var b := BondBalance.new()
	var t: Array[int] = [3, 6]
	b.thresholds = t
	b.words = ["A", "B", "C"]
	assert_eq(BondRules.tier_of(5, b), 1)
	assert_eq(BondRules.tier_of(6, b), 2)


func test_bonds_only_go_up_and_stop_at_the_cap() -> void:
	assert_true(BondRules.add(st, "mahra", 5))
	assert_false(BondRules.add(st, "mahra", -1), "never down (Kayed)")
	assert_eq(BondRules.points(st, "mahra"), 5)
	assert_true(BondRules.add(st, "mahra", 500))
	assert_eq(BondRules.points(st, "mahra"), BondRules.balance().max_points)


func test_unknown_people_have_no_bond() -> void:
	assert_false(BondRules.add(st, "nobody", 5))
	assert_false(st["bonds"].has("nobody"))
	assert_true(BondRules.is_person("umm_saif"))
	assert_true(BondRules.is_person("salem"), "every resident has a bond (Kayed)")


func test_the_bond_view_reads_word_number_and_next() -> void:
	BondRules.add(st, "mahra", 11)
	var v: Dictionary = BondRules.view(st, "mahra")
	assert_eq(v["word"], "Known")
	assert_eq(v["points"], 11)
	assert_eq(v["to_next"], 14)
	assert_eq(v["next_word"], "Friendly")
	assert_eq(BondRules.view_text(st, "mahra"), "Known · 11 (14 to Friendly)")
	BondRules.add(st, "mahra", 200)
	assert_eq(BondRules.view_text(st, "mahra"), "Like family · 100")


func test_the_bond_view_lists_a_residents_wishes() -> void:
	var v: Dictionary = BondRules.view(st, "salem")
	assert_eq((v["wishes"] as Array).size(), 1)
	assert_eq(v["wishes"][0]["text"], "A workshop to mend nets in.")
	assert_false(v["wishes"][0]["done"])


func test_a_wish_gives_bond_points_through_the_cap() -> void:
	st["bonds"]["salem"] = 98
	st["town"]["plots"]["fb_plot_5"] = "workshop"
	ResidentRules.set_job(st, "salem", "fb_plot_5")
	ChecklistRules.update(st, "fereej_al_bir")
	assert_eq(BondRules.points(st, "salem"), 100, "capped (F2)")


# --- the majlis (AC5–AC10, AC13, AC17b) -----------------------------------------------------------------

func test_the_majlis_starts_in_ruins_on_its_fixed_plot() -> void:
	assert_eq(TownRules.built_on(st, MajlisRules.PLOT), "")
	assert_eq(MajlisRules.can_enter(st), "The majlis is still in ruins.")
	assert_true(ResidentData.item("story_majlis") != null, "Rebuild the majlis is a story goal")
	assert_eq(TownData.work_points(TownData.building("majlis")), 8, "house-sized (Kayed)")
	assert_eq(TownRules.plan(st, MajlisRules.PLOT, "majlis"), "", "it is rebuilt like any building")


func test_the_majlis_stays() -> void:
	_rebuild_majlis()
	assert_eq(TownRules.plan(st, MajlisRules.PLOT, "majlis"), "The majlis stays.")
	assert_eq(TownRules.remove(st, MajlisRules.PLOT)["reason"], "The majlis stays.")
	assert_eq(TownRules.built_on(st, MajlisRules.PLOT), "majlis")


func test_rebuilding_ticks_the_story_goal() -> void:
	_rebuild_majlis()
	ChecklistRules.update(st, "fereej_al_bir")
	assert_true(ChecklistRules.is_ticked(st, "story_majlis"))


func test_the_majlis_gathers_in_the_evening() -> void:
	_rebuild_majlis()
	assert_eq(MajlisRules.can_enter(st), "")
	st["calendar"]["slot"] = "morning"
	assert_eq(MajlisRules.can_enter(st), "The majlis gathers in the evening.")


func test_who_is_gathered() -> void:
	var g: Array[String] = MajlisRules.guests(st)
	assert_eq(g.slice(0, 2), ["mahra", "umm_saif"])
	assert_true("salem" in g, "residents who live in the quarter (Kayed: quiet evenings)")
	assert_false("khalfan" in g, "not home yet")
	assert_eq(g.size(), 2 + ResidentRules.present(st).size())


func test_mahras_talks_play_in_order_once_each_then_quiet_evenings() -> void:
	_rebuild_majlis()
	for n in 3:
		var talk: Dictionary = MajlisRules.next_talk(st, "mahra")
		assert_eq(talk["id"], "mahra_0%d" % (n + 1))
		var before: int = BondRules.points(st, "mahra")
		var effect: int = int(talk["choices"][0]["effect"])
		var r: Dictionary = MajlisRules.finish_talk(st, "mahra", String(talk["id"]), 0)
		assert_eq(r["reason"], "")
		assert_eq(BondRules.points(st, "mahra") - before, BondRules.balance().sit_gain + effect, "G_sit + d (F1)")
	assert_true(MajlisRules.next_talk(st, "mahra").is_empty(), "talks used up")
	var lines_a: Array = MajlisRules.quiet_lines(st, "mahra")
	var before_q: int = BondRules.points(st, "mahra")
	assert_eq(MajlisRules.finish_quiet(st, "mahra"), BondRules.balance().quiet_gain)
	assert_eq(BondRules.points(st, "mahra") - before_q, 1)
	assert_ne(MajlisRules.quiet_lines(st, "mahra"), lines_a, "the next quiet evening has other lines")


func test_a_talk_counts_once() -> void:
	var talk: Dictionary = MajlisRules.next_talk(st, "umm_saif")
	MajlisRules.finish_talk(st, "umm_saif", String(talk["id"]), 1)
	var p: int = BondRules.points(st, "umm_saif")
	assert_ne(MajlisRules.finish_talk(st, "umm_saif", String(talk["id"]), 1)["reason"], "")
	assert_ne(MajlisRules.finish_talk(st, "umm_saif", "mahra_02", 0)["reason"], "", "someone else's talk")
	assert_ne(MajlisRules.finish_talk(st, "umm_saif", "umm_saif_02", 9)["reason"], "", "no such choice")
	assert_eq(BondRules.points(st, "umm_saif"), p)


func test_a_resident_without_talks_has_a_quiet_evening_with_their_name() -> void:
	assert_true(MajlisRules.next_talk(st, "salem").is_empty())
	var text: String = str(MajlisRules.quiet_lines(st, "salem"))
	assert_string_contains(text, "Salem")
	assert_false(text.contains("{name}"))


# --- content (AC11) ------------------------------------------------------------------------------------

func test_every_conversation_is_well_formed_and_never_lowers_a_bond() -> void:
	var ids: Dictionary = {}
	for person: String in ["mahra", "umm_saif"]:
		var talks: Array = ConversationData.talks(person)
		assert_eq(talks.size(), 3, person)
		for t: Dictionary in talks:
			assert_eq(ConversationData.problem(t), "", String(t.get("id", "?")))
			assert_false(ids.has(t["id"]), "unique id")
			ids[t["id"]] = true
			for c: Dictionary in t["choices"]:
				assert_between(int(c["effect"]), 0, BondRules.balance().max_effect, "never negative (Kayed)")
		assert_gt(ConversationData.quiet_pool(person).size(), 0, "quiet evening lines for " + person)
	assert_gt(ConversationData.quiet_pool("_resident").size(), 0)
	assert_eq(ConversationData.problem({"id": "x", "person": "mahra", "lines": [], "choices": [{"text": "a", "effect": -1, "reply": []}, {"text": "b", "effect": 1, "reply": []}]}) != "", true, "a negative effect is refused")


# --- save (AC16) ---------------------------------------------------------------------------------------

func test_save_v14_adds_talks() -> void:
	assert_eq(SaveMigrations.CURRENT, 14)
	var old: Dictionary = StateSchema.defaults()
	old.erase("talks")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 13, "state": old})
	assert_eq(out["state"]["talks"], {})
	assert_eq(StateSchema.validate(out["state"]), "")


func test_validation_accepts_bond_people_and_refuses_bad_talks() -> void:
	BondRules.add(st, "mahra", 4)
	MajlisRules.finish_talk(st, "mahra", "mahra_01", 0)
	assert_eq(StateSchema.validate(st), "")
	var bad: Dictionary = st.duplicate(true)
	bad["talks"]["mahra"]["seen"].append("nope_01")
	assert_ne(StateSchema.validate(bad), "", "an unknown talk")
	bad = st.duplicate(true)
	bad["talks"]["nobody"] = {"seen": [], "quiet": 0}
	assert_ne(StateSchema.validate(bad), "", "an unknown person")
	bad = st.duplicate(true)
	bad["talks"]["mahra"]["quiet"] = -1
	assert_ne(StateSchema.validate(bad), "")
	bad = st.duplicate(true)
	bad["bonds"]["umm_saif"] = 999
	assert_ne(StateSchema.validate(bad), "", "over the cap")
