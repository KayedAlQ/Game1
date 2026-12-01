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


func test_restore_all_refills() -> void:
	var h := _humaid()
	PartyVitals.set_grit(h, 2)
	PartyVitals.restore_all()
	assert_eq(PartyVitals.grit(h), 12)


func test_engine_starts_with_carried_grit() -> void:
	var hit := F.ability("hit", &"attack", 20)
	var h := _humaid()
	var m := F.character("mahra", 60, 12, 6, 7, [hit])
	m.max_grit = 10
	var party: Array[CharacterDef] = [h, m]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 30, 10, 6, 5, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {}, {&"humaid": 4})
	assert_eq(e.state.party()[0].grit, 4, "carried")
	assert_eq(e.state.party()[1].grit, 10, "no entry: full")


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
	assert_eq(out["state"]["world"]["defeated"]["res://a.tscn"], ["e1"], "kept")


func test_bad_vitals_are_rejected() -> void:
	var s: Dictionary = StateSchema.defaults()
	s["vitals"] = {"humaid": {"grit": -1}}
	assert_ne(StateSchema.validate(s), "")
	s["vitals"] = {"humaid": 5}
	assert_ne(StateSchema.validate(s), "")
	s["vitals"] = {"humaid": {"grit": 5}}
	assert_eq(StateSchema.validate(s), "")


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
