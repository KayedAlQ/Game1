extends GutTest
## Grit carries between field battles (GameState "vitals", schema v3) and refills only at rest spots.

const F := preload("res://tests/logic/battle/battle_fixtures.gd")
const DIR := "user://test_saves_vitals"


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


func _humaid(max_grit: int = 12) -> CharacterDef:
	var c := F.character("humaid", 60, 12, 6, 9, [])
	c.max_grit = max_grit
	return c


func test_missing_entry_means_full() -> void:
	assert_eq(PartyVitals.grit(_humaid()), 12)


func test_set_is_clamped_and_read_back() -> void:
	var h := _humaid()
	PartyVitals.set_grit(h, 5)
	assert_eq(PartyVitals.grit(h), 5)
	PartyVitals.set_grit(h, 99)
	assert_eq(PartyVitals.grit(h), 12)
	PartyVitals.set_grit(h, -3)
	assert_eq(PartyVitals.grit(h), 0)


func test_long_rest_refills_resets_short_rests_and_passes_a_day() -> void:
	var h := _humaid()
	PartyVitals.set_grit(h, 2)
	PartyVitals.set_hp(h, 5)
	assert_true(PartyVitals.short_rest([h]))
	watch_signals(EventBus)
	PartyVitals.long_rest()
	assert_eq(PartyVitals.grit(h), 12)
	assert_eq(PartyVitals.hp(h), 60)
	assert_eq(PartyVitals.short_rests_left(), PartyVitals.SHORT_RESTS_PER_DELVE)
	assert_eq(GameState.data["calendar"]["day"], 2)
	assert_signal_emitted_with_parameters(EventBus, "day_advanced", [2])


func test_long_rest_brings_beaten_enemies_back() -> void:
	WorldState.mark_defeated("res://a.tscn", &"e1")
	PartyVitals.long_rest()
	assert_false(WorldState.is_defeated("res://a.tscn", &"e1"))


func test_short_rest_restores_half_and_is_limited() -> void:
	var h := _humaid(12) # 60 HP, 12 Grit
	PartyVitals.set_hp(h, 10)
	PartyVitals.set_grit(h, 1)
	assert_true(PartyVitals.short_rest([h]))
	assert_eq(PartyVitals.hp(h), 40, "+50% of 60")
	assert_eq(PartyVitals.grit(h), 7, "+50% of 12")
	assert_true(PartyVitals.short_rest([h]))
	assert_eq(PartyVitals.hp(h), 60, "capped at max")
	assert_eq(PartyVitals.grit(h), 12)
	assert_true(PartyVitals.short_rest([h]))
	assert_eq(PartyVitals.short_rests_left(), 0)
	PartyVitals.set_hp(h, 10)
	assert_false(PartyVitals.short_rest([h]), "none left this delve")
	assert_eq(PartyVitals.hp(h), 10, "nothing changed")


func test_knocked_out_member_gets_up_with_1_hp() -> void:
	var h := _humaid()
	var u := BattleUnit.new(h, &"party", 0)
	u.hp = 0
	u.grit = 3
	PartyVitals.store_after_battle([u])
	assert_eq(PartyVitals.hp(h), 1)
	assert_eq(PartyVitals.grit(h), 3)


func test_engine_starts_with_carried_grit() -> void:
	var hit := F.ability("hit", &"attack", 20)
	var h := _humaid()
	var m := F.character("mahra", 60, 12, 6, 7, [hit])
	m.max_grit = 10
	var party: Array[CharacterDef] = [h, m]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 30, 10, 6, 5, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {},
		{&"humaid": {"hp": 25, "grit": 4}})
	assert_eq(e.state.party()[0].grit, 4, "carried")
	assert_eq(e.state.party()[0].hp, 25, "HP carried too")
	assert_eq(e.state.party()[1].grit, 10, "no entry: full")
	assert_eq(e.state.party()[1].hp, 60)


func test_vitals_survive_save_and_load() -> void:
	var h := _humaid()
	PartyVitals.set_grit(h, 3)
	assert_eq(SaveService.save(1), OK)
	GameState.reset()
	assert_eq(PartyVitals.grit(h), 12)
	assert_eq(SaveService.load(1), OK)
	assert_eq(PartyVitals.grit(h), 3)


func test_v2_save_migrates_with_empty_vitals() -> void:
	var v2_state := {"calendar": {"day": 2, "slot": "morning"}, "flags": {}, "party": [], "inventory": {},
		"town": {}, "bonds": {}, "player": {}, "world": {"defeated": {"res://a.tscn": ["e1"]}}}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 2, "state": v2_state})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["vitals"], {})
	assert_eq(out["state"]["progress"], {"level": 1, "xp": 0}, "v4 progress added")
	assert_eq(out["state"]["delve"], {"short_rests_left": 3}, "v5 delve added")
	assert_eq(out["state"]["world"]["defeated"]["res://a.tscn"], ["e1"], "kept")


func test_bad_vitals_are_rejected() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["vitals"] = {"humaid": {"grit": -1}}
	assert_ne(StateSchema.validate(s), "")
	s["vitals"] = {"humaid": 5}
	assert_ne(StateSchema.validate(s), "")
	s["vitals"] = {"humaid": {"grit": 5, "hp": -2}}
	assert_ne(StateSchema.validate(s), "")
	s["vitals"] = {"humaid": {"grit": 5, "hp": 30}}
	assert_eq(StateSchema.validate(s), "")
	s["delve"] = {"short_rests_left": -1}
	assert_ne(StateSchema.validate(s), "")


func test_progress_level_and_xp() -> void:
	assert_eq(Progress.level(), 1)
	Progress.set_level(0)
	assert_eq(Progress.level(), 1, "never below 1")
	Progress.set_level(8)
	Progress.add_xp(12)
	Progress.add_xp(-5)
	assert_eq(Progress.level(), 8)
	assert_eq(Progress.xp(), 12, "negative XP ignored")
	var s: Dictionary = StateSchema.defaults()
	s["progress"] = {"level": 0, "xp": 0}
	assert_ne(StateSchema.validate(s), "")


func test_v4_save_with_carried_grit_loads_into_v5_and_the_next_battle() -> void:
	# M06 review #10: a real v4 file through SaveService → v5 migration → carried Grit in battle.
	var state: Dictionary = StateSchema.defaults()
	state.erase("delve")
	state["vitals"] = {"humaid": {"grit": 3}}
	var env := {"schema_version": 4, "game_version": "0.0.0", "saved_at": "", "state": state}
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(SaveService.slot_path(1), FileAccess.WRITE)
	f.store_string(JSON.stringify(env))
	f.close()
	assert_eq(SaveService.load(1), OK)
	assert_eq(PartyVitals.short_rests_left(), PartyVitals.SHORT_RESTS_PER_DELVE, "delve added")
	var h := _humaid()
	assert_eq(PartyVitals.grit(h), 3)
	assert_eq(PartyVitals.hp(h), 60, "no HP stored (v3/v4) = full")
	var hit := F.ability("hit", &"attack", 20)
	var party: Array[CharacterDef] = [h]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 30, 10, 6, 5, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {},
		PartyVitals.start_vitals(party))
	assert_eq(e.state.party()[0].grit, 3)


func test_out_of_range_values_are_rejected_not_silently_clamped() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["delve"] = {"short_rests_left": 99}
	assert_ne(StateSchema.validate(s), "", "more short rests than a delve allows")
	s = StateSchema.defaults()
	s["progress"] = {"level": Progress.MAX_LEVEL + 1, "xp": 0}
	assert_ne(StateSchema.validate(s), "", "level above the cap")


func test_pause_lock_needs_every_owner_to_release() -> void:
	var tree := get_tree()
	var a: int = PauseLock.acquire(tree)
	var b: int = PauseLock.acquire(tree)
	PauseLock.release(tree, a)
	assert_true(tree.paused, "still held by the other menu")
	PauseLock.release(tree, a) # double release is harmless
	assert_true(tree.paused)
	PauseLock.release(tree, b)
	assert_false(tree.paused)
