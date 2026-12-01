class_name SaveMigrations
extends RefCounted
## Upgrades save envelopes step by step to CURRENT. Pure, no nodes; never mutates its input.
##
## Versions:
##   v0: M01-era, a BARE GameState dict (no envelope) with an inner "schema_version" key.
##       Detected by the absence of a "state" key, not by its number (M01's inner number was 1).
##   v1: envelope {schema_version, game_version, saved_at, state}; no inner version key;
##       state has "player".

const CURRENT: int = 1


## Returns an envelope at CURRENT, or {} if the save is from a newer game version.
static func migrate(data: Dictionary) -> Dictionary:
	var env: Dictionary = data.duplicate(true)
	if not env.has("state"):
		var bare: Dictionary = env
		env = {"schema_version": 0, "state": bare}
	var version: int = int(env.get("schema_version", 0))
	if version > CURRENT:
		return {}
	while version < CURRENT:
		match version:
			0:
				env = _v0_to_v1(env)
		version += 1
		env["schema_version"] = version
	return env


static func _v0_to_v1(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	state.erase("schema_version") # one version authority: the envelope
	var defs: Dictionary = StateSchema.defaults()
	for key: String in defs:
		if not state.has(key):
			state[key] = defs[key]
	env["state"] = state
	return env
