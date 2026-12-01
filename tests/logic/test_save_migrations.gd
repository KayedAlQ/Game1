extends GutTest
## SaveMigrations: envelope versioning and step-by-step upgrades.


func test_current_envelope_passes_through() -> void:
	var env := {"schema_version": SaveMigrations.CURRENT, "state": {"calendar": {"day": 3}}}
	var out: Dictionary = SaveMigrations.migrate(env)
	assert_eq(out["schema_version"], SaveMigrations.CURRENT)
	assert_eq(out["state"]["calendar"]["day"], 3)


func test_v0_m01_shape_is_upgraded() -> void:
	# v0 = M01-era: a bare GameState dict with an INNER schema_version and no envelope.
	var v0 := {"schema_version": 1, "calendar": {"day": 2, "slot": "evening"}, "flags": {"x": true},
		"party": [], "inventory": {}, "town": {}, "bonds": {}}
	var out: Dictionary = SaveMigrations.migrate(v0)
	assert_eq(out["schema_version"], SaveMigrations.CURRENT, "wrapped in a current envelope")
	assert_false(out["state"].has("schema_version"), "inner key removed")
	assert_eq(out["state"]["calendar"]["day"], 2)
	assert_eq(out["state"]["flags"], {"x": true})
	assert_true(out["state"].has("player"), "fields added in later versions get defaults")


func test_newer_version_is_refused() -> void:
	var out: Dictionary = SaveMigrations.migrate({"schema_version": SaveMigrations.CURRENT + 1, "state": {}})
	assert_true(out.is_empty(), "can't load a save from a newer game")


func test_migrate_does_not_mutate_input() -> void:
	var v0 := {"schema_version": 1, "calendar": {"day": 2}, "flags": {}}
	var copy: Dictionary = v0.duplicate(true)
	SaveMigrations.migrate(v0)
	assert_eq(v0, copy)



func test_unknown_shapes_are_refused() -> void:
	assert_true(SaveMigrations.migrate({}).is_empty(), "empty object isn't a legacy save")
	assert_true(SaveMigrations.migrate({"calendar": {"day": 1}}).is_empty(), "no v0 marker")
	assert_true(SaveMigrations.migrate({"schema_version": 1, "state": "nope"}).is_empty(), "state must be an object")
	assert_true(SaveMigrations.migrate({"schema_version": -1, "state": {}}).is_empty())
	assert_true(SaveMigrations.migrate({"schema_version": 0.5, "state": {}}).is_empty())


func test_unknown_payload_fields_are_preserved() -> void:
	var v0 := {"schema_version": 1, "calendar": {"day": 2, "slot": "morning"}, "flags": {}, "extra": {"k": 1}}
	assert_eq(SaveMigrations.migrate(v0)["state"]["extra"], {"k": 1})
