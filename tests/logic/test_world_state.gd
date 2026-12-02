extends GutTest
## Defeated enemies persist in GameState.data["world"] and through save/load; v1 saves migrate.

const DIR := "user://test_saves_world"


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


func test_mark_and_query() -> void:
	assert_false(WorldState.is_defeated("res://a.tscn", &"e1"))
	WorldState.mark_defeated("res://a.tscn", &"e1")
	WorldState.mark_defeated("res://a.tscn", &"e1") # idempotent
	assert_true(WorldState.is_defeated("res://a.tscn", &"e1"))
	assert_false(WorldState.is_defeated("res://b.tscn", &"e1"), "per scene")
	assert_eq(GameState.data["world"]["defeated"]["res://a.tscn"], ["e1"])


func test_defeated_survives_save_and_load() -> void:
	WorldState.mark_defeated("res://a.tscn", &"e1")
	assert_eq(SaveService.save(1), OK)
	GameState.reset()
	assert_false(WorldState.is_defeated("res://a.tscn", &"e1"))
	assert_eq(SaveService.load(1), OK)
	assert_true(WorldState.is_defeated("res://a.tscn", &"e1"))


func test_v1_envelope_migrates_to_current_with_world() -> void:
	var v1_state := {"calendar": {"day": 2, "slot": "morning"}, "flags": {"x": true}, "party": [], "inventory": {},
		"town": {}, "bonds": {}, "player": {}}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 1, "state": v1_state})
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["world"], {"defeated": {}, "built": {}, "salvage": {}}, "world added with defaults")
	assert_eq(out["state"]["flags"], {"x": true}, "everything else kept")
