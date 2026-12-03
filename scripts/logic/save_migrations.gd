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
##   v9 (M08 review #8): the first M08 build's fixed build sites become free-building placements
##       (l1a_bridge → a bridge over the junction chasm, l1a_ladder → the canal ladder); the old
##       rest spot (now a built safe room, whose wall can't be guessed) is refunded.
##   v10 (M09): world has "salvage" (weekly salvage nodes); inventory/storage keep only known
##       items, and the inventory is capped at each item's stack.
##   v11 (M10): town = {plots, plans, queue, works, clock, help}; the day-1 houses are written and
##       the construction clock starts at the save's own time (no work credited for earlier days).
##   v13 (M12): town.residents (day-1 residents in their houses, the two leads with their trades),
##       town.checklist_done, town.wish_step; bonds hold resident bond points.
##   v12 (M11): town.falaj = {district → {pieces, closed, next}} (finished channel; falaj jobs share
##       the town's plans / queue / works under "falaj:<district>:<n>").
##   v14 (M13): state has "talks" (majlis talks seen, quiet-evening index); bonds may name Mahra and
##       Umm Saif.
## Anything else is UNKNOWN (damaged or foreign) and is refused, never treated as legacy
## (M04 review #6: "{}" used to load as v0 and wipe progress).

const CURRENT: int = 14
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
			8:
				env = _v8_to_v9(env)
			9:
				env = _v9_to_v10(env)
			10:
				env = _v10_to_v11(env)
			11:
				env = _v11_to_v12(env)
			12:
				env = _v12_to_v13(env)
			13:
				env = _v13_to_v14(env)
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


const L1A_PATH: String = "res://scenes/dungeon/layer_1/section_a.tscn"
const L1A_LEGACY: Dictionary = {"l1a_bridge": "bridge@0,-7>0,-3", "l1a_ladder": "ladder@5,-3>4,-3"}
const L1A_REST_REFUND: Dictionary = {"coral_stone": 2, "old_timber": 1}


static func _v8_to_v9(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	var world: Variant = state.get("world")
	if typeof(world) != TYPE_DICTIONARY or typeof((world as Dictionary).get("built")) != TYPE_DICTIONARY:
		return env
	var ids: Variant = world["built"].get(L1A_PATH)
	if typeof(ids) != TYPE_ARRAY:
		return env
	var out: Array = []
	for id: Variant in ids:
		var text: String = String(id) if typeof(id) == TYPE_STRING else ""
		if L1A_LEGACY.has(text):
			if not out.has(L1A_LEGACY[text]):
				out.append(L1A_LEGACY[text])
		elif text == "l1a_rest":
			if typeof(state.get("inventory")) != TYPE_DICTIONARY:
				state["inventory"] = {}
			for item: String in L1A_REST_REFUND:
				state["inventory"][item] = int(state["inventory"].get(item, 0)) + int(L1A_REST_REFUND[item])
		else:
			out.append(id)
	world["built"][L1A_PATH] = out
	env["state"] = state
	return env


static func _v9_to_v10(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("world")) == TYPE_DICTIONARY and not (state["world"] as Dictionary).has("salvage"):
		state["world"]["salvage"] = {}
	var overflow: Dictionary = {}
	for key: String in ["inventory", "storage"]:
		if typeof(state.get(key)) != TYPE_DICTIONARY:
			continue
		var kept: Dictionary = {}
		for item: Variant in state[key]:
			var id: String = String(item)
			if not Items.exists(id):
				continue # nothing in M08 made unknown items, but a hand-edited save might
			var n: int = int(state[key][item]) if typeof(state[key][item]) in [TYPE_INT, TYPE_FLOAT] else 0
			if key == "inventory" and n > Items.stack_max(id):
				# M09 review: before stacks, a bag could legally hold more. Nothing is lost: the
				# excess goes to the storeroom (handled after the loop, on top of what's stored).
				overflow[id] = int(overflow.get(id, 0)) + n - Items.stack_max(id)
				n = Items.stack_max(id)
			if n >= 1:
				kept[id] = n
		state[key] = kept
	if not overflow.is_empty():
		if typeof(state.get("storage")) != TYPE_DICTIONARY:
			state["storage"] = {}
		for id: String in overflow:
			state["storage"][id] = int(state["storage"].get(id, 0)) + int(overflow[id])
	env["state"] = state
	return env


static func _v10_to_v11(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	var town: Dictionary = state["town"] if typeof(state.get("town")) == TYPE_DICTIONARY else {}
	if not town.has("plots"):
		var cal: Variant = state.get("calendar")
		var day: int = 1
		var slot: String = "morning"
		if typeof(cal) == TYPE_DICTIONARY:
			if typeof(cal.get("day")) in [TYPE_INT, TYPE_FLOAT]:
				day = maxi(int(cal["day"]), 1)
			if typeof(cal.get("slot")) == TYPE_STRING:
				slot = String(cal["slot"])
		var fresh: Dictionary = TownRules.new_town(day, StringName(slot))
		for key: String in fresh:
			town[key] = fresh[key] # other town fields are kept
	state["town"] = town
	env["state"] = state
	return env


static func _v11_to_v12(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("town")) == TYPE_DICTIONARY and not (state["town"] as Dictionary).has("falaj"):
		state["town"]["falaj"] = FalajRules.new_state()
	env["state"] = state
	return env


static func _v12_to_v13(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("town")) == TYPE_DICTIONARY:
		var town: Dictionary = state["town"]
		if not town.has("residents"):
			town["residents"] = ResidentRules.new_residents(true) # old saves: the leads were already working
		if not town.has("checklist_done"):
			town["checklist_done"] = {}
		if not town.has("wish_step"):
			town["wish_step"] = {}
	if typeof(state.get("bonds")) != TYPE_DICTIONARY:
		state["bonds"] = {}
	env["state"] = state
	return env


static func _v13_to_v14(env: Dictionary) -> Dictionary:
	var state: Dictionary = env["state"]
	if typeof(state.get("talks")) != TYPE_DICTIONARY:
		state["talks"] = {}
	env["state"] = state
	return env
