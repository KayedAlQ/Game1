class_name SaveMigrations
extends RefCounted
## Recognises save formats and upgrades them step by step to CURRENT. Pure; never mutates input.
##
## Versions:
##   v0: M01-era BARE GameState dict (no envelope) recognised by its known shape: an inner
##       "schema_version" == 1 marker plus "calendar" and "flags" objects.
##   v1: envelope {schema_version, game_version, saved_at, state}; no inner version key;
##       state has "player".
##   v2 (M06): state has "world": {"defeated": {}}.
##   v3 (M06 playtest): state has "vitals": {} (Grit carried between battles).
##   v4 (M06 playtest): state has "progress": {"level": 1, "xp": 0}.
##   v5 (M06 playtest): state has "delve": {"short_rests_left": 3}; vitals may hold "hp".
##   v6 (M07): calendar has "chapter" (default "chapter_1").
##   v7 (M08): world has "built" (permanent dungeon structures).
##   v8 (M08 playtest 2): state has "storage" (the storeroom stash).
## Anything else is UNKNOWN (damaged or foreign) and is refused, never treated as legacy
## (M04 review #6: "{}" used to load as v0 and wipe progress).

const CURRENT: int = 8
const UNKNOWN: int = -1


## Version of `data`, or UNKNOWN. May exceed CURRENT (a save from a newer game).
static func detect_version(data: Variant) -> int:
	if typeof(data) != TYPE_DICTIONARY:
		return UNKNOWN
	var d: Dictionary = data
	if d.has("state"):
		if typeof(d["state"]) != TYPE_DICTIONARY:
			return UNKNOWN
		var v: Variant = d.get("schema_version")
		if typeof(v) == TYPE_INT and v >= 0:
			return v
		if typeof(v) == TYPE_FLOAT and is_finite(v) and v >= 0.0 and v == floorf(v):
			return int(v)
		return UNKNOWN
	var marker: Variant = d.get("schema_version")
	var is_v0_marker: bool = (typeof(marker) == TYPE_INT and marker == 1) or (typeof(marker) == TYPE_FLOAT and marker == 1.0)
	if is_v0_marker and typeof(d.get("calendar")) == TYPE_DICTIONARY and typeof(d.get("flags")) == TYPE_DICTIONARY:
		return 0
	return UNKNOWN


## An envelope at CURRENT, or {} if the format is unknown or newer than this game.
## Unknown payload fields are preserved.
static func migrate(data: Dictionary) -> Dictionary:
	var version: int = detect_version(data)
	if version == UNKNOWN or version > CURRENT:
		return {}
	var env: Dictionary = data.duplicate(true)
	if version == 0:
		env = {"schema_version": 0, "state": env}
	while version < CURRENT:
		match version:
			0:
				env = _v0_to_v1(env)
			1:
				env = _v1_to_v2(env)
			2:
				env = _v2_to_v3(env)
			3:
				env = _v3_to_v4(env)
			4:
				env = _v4_to_v5(env)
			5:
				env = _v5_to_v6(env)
			6:
				env = _v6_to_v7(env)
			7:
				env = _v7_to_v8(env)
			_:
				return {} # no path from this version
		version += 1
		env["schema_version"] = version
	return env


static func _v0_to_v1(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	state.erase("schema_version") # one version authority: the envelope
	for key: String in ["calendar", "flags", "party", "inventory", "town", "bonds", "player"]:
		if not state.has(key):
			state[key] = StateSchema.defaults()[key]
	env["state"] = state
	return env


static func _v1_to_v2(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if not state.has("world"):
		state["world"] = {"defeated": {}}
	env["state"] = state
	return env


static func _v2_to_v3(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if not state.has("vitals"):
		state["vitals"] = {}
	env["state"] = state
	return env


static func _v3_to_v4(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if not state.has("progress"):
		state["progress"] = {"level": 1, "xp": 0}
	env["state"] = state
	return env


static func _v4_to_v5(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if not state.has("delve"):
		state["delve"] = {"short_rests_left": 3}
	env["state"] = state
	return env


static func _v5_to_v6(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("calendar")) == TYPE_DICTIONARY and not (state["calendar"] as Dictionary).has("chapter"):
		state["calendar"]["chapter"] = "chapter_1"
	env["state"] = state
	return env


static func _v6_to_v7(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("world")) == TYPE_DICTIONARY and not (state["world"] as Dictionary).has("built"):
		state["world"]["built"] = {}
	env["state"] = state
	return env


static func _v7_to_v8(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if not state.has("storage"):
		state["storage"] = {}
	env["state"] = state
	return env
