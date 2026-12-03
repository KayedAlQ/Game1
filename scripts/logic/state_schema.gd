class_name StateSchema
extends RefCounted
## The shape of GameState.data and the rules for what may be persisted. Pure, no nodes.
##
## Persisted values must be JSON shapes: null, bool, int, float, String, Array, Dictionary
## with text keys. Rules (M04 review #4–#5):
## - ints must fit exactly in a JSON double: |i| <= 2^53 − 1 (bigger ones would silently round);
## - floats must be finite; StringName keys/values become Strings;
## - one bounded traversal validates AND copies (depth limit rejects cycles/absurd nesting).
## JSON turns ints into floats, so after parsing, integral floats become ints again
## (consequence: a float flag like 2.0 comes back as int 2).

const MAX_SAFE_INT: int = 9007199254740991 # 2^53 - 1
const MAX_DEPTH: int = 32


static func defaults() -> Dictionary:
	return {
		"calendar": {"day": 1, "slot": "morning", "chapter": "chapter_1"}, ## chapter: v6 (M07)
		"flags": {},
		"party": [],
		"inventory": {"date_cake": 3}, ## M09: a new game starts with a few date cakes
		"town": TownRules.new_town(), ## v11 (M10): plots, plans + site crates, queue, works, clock, help
		"bonds": {}, ## v13 (M12) person id → bond points (M13: BondRules; Mahra and Umm Saif too)
		"talks": {}, ## v14 (M13) person id → {"seen": [talk ids], "quiet": next quiet-evening index}
		"player": {},
		## v2 (M06) defeated: scene → [enemy ids]; v7 (M08) built: scene → [build ids];
		## v10 (M09) salvage: scene → {salvage node id → the week it was taken}
		"world": {"defeated": {}, "built": {}, "salvage": {}},
		"vitals": {}, ## v3 (M06 playtest): character id → {"grit": n}; missing = full
		"progress": {"level": 1, "xp": 0}, ## v4 (M06 playtest): party level + XP (curve in M18)
		"delve": {"short_rests_left": 3}, ## v5 (M06 playtest): short rests left this trip down
		"storage": {}, ## v8 (M08 playtest 2): the storeroom stash, item id → count
	}


## Validates and deep-copies `v` in one bounded pass.
## Returns {"ok": true, "value": copy} or {"ok": false, "reason": text}.
## `from_json`: integral floats become ints (use on parsed JSON only).
static func sanitize(v: Variant, from_json: bool = false) -> Dictionary:
	var reason: Array[String] = [""]
	var out: Variant = _walk(v, 0, from_json, reason)
	if reason[0] != "":
		return {"ok": false, "reason": reason[0]}
	return {"ok": true, "value": out}


static func is_json_value(v: Variant) -> bool:
	return sanitize(v)["ok"]


## "" if `state` is a valid GameState payload, else a human-readable reason.
## Expects an already-sanitised copy.
static func validate(state: Variant) -> String:
	if typeof(state) != TYPE_DICTIONARY:
		return "state is not an object"
	var defs: Dictionary = defaults()
	for key: String in defs:
		if not state.has(key):
			return "missing '%s'" % key
		if typeof(state[key]) != typeof(defs[key]):
			return "'%s' has the wrong type" % key
	var cal: Dictionary = state["calendar"]
	if typeof(cal.get("day")) != TYPE_INT or int(cal["day"]) < 1:
		return "calendar.day must be a whole number ≥ 1"
	if typeof(cal.get("slot")) != TYPE_STRING or not (StringName(cal["slot"]) in CalendarRules.SLOTS):
		return "calendar.slot must be morning, afternoon, evening or night"
	if typeof(cal.get("chapter")) != TYPE_STRING or not Chapters.exists(String(cal["chapter"])):
		return "calendar.chapter must be a known chapter"
	var party_problem: String = Party.problem(state["party"])
	if party_problem != "":
		return "party: " + party_problem
	var player_problem: String = _validate_player(state["player"])
	if player_problem != "":
		return player_problem
	for key: String in ["defeated", "built"]:
		var table: Variant = (state["world"] as Dictionary).get(key)
		if typeof(table) != TYPE_DICTIONARY:
			return "world.%s must be an object" % key
		for scene: Variant in table:
			if typeof(table[scene]) != TYPE_ARRAY:
				return "world.%s entries must be lists" % key
			for id: Variant in table[scene]:
				if typeof(id) != TYPE_STRING:
					return "world.%s ids must be text" % key
	for key: String in ["inventory", "storage"]:
		for item: Variant in state[key]:
			if not Items.exists(String(item)):
				return "%s holds an unknown item" % key
			if typeof(state[key][item]) != TYPE_INT or int(state[key][item]) < 1:
				return "%s counts must be whole numbers ≥ 1" % key
			if key == "inventory" and int(state[key][item]) > Items.stack_max(String(item)):
				return "inventory holds more than a stack"
	var salvage: Variant = (state["world"] as Dictionary).get("salvage")
	if typeof(salvage) != TYPE_DICTIONARY:
		return "world.salvage must be an object"
	for scene: Variant in salvage:
		if typeof(salvage[scene]) != TYPE_DICTIONARY:
			return "world.salvage entries must be objects"
		for node: Variant in salvage[scene]:
			if typeof(salvage[scene][node]) != TYPE_INT or int(salvage[scene][node]) < 1:
				return "world.salvage weeks must be whole numbers ≥ 1"
			# M09 review: a pile can't have been taken in a week that hasn't happened yet.
			if int(salvage[scene][node]) > CalendarRules.week_of(int(cal["day"])):
				return "world.salvage holds a week after the saved day"
	var prog: Dictionary = state["progress"]
	if typeof(prog.get("level")) != TYPE_INT or int(prog["level"]) < 1 or int(prog["level"]) > Progress.MAX_LEVEL:
		return "progress.level must be a whole number from 1 to %d" % Progress.MAX_LEVEL
	if typeof(prog.get("xp")) != TYPE_INT or int(prog["xp"]) < 0:
		return "progress.xp must be a whole number ≥ 0"
	for id: Variant in state["vitals"]:
		var v: Variant = state["vitals"][id]
		if typeof(v) != TYPE_DICTIONARY:
			return "vitals entries must be objects"
		for k: String in ["hp", "grit"]:
			if (v as Dictionary).has(k) and (typeof(v[k]) != TYPE_INT or int(v[k]) < 0):
				return "vitals %s must be a whole number ≥ 0" % k
	var town_problem: String = TownRules.validate(state["town"])
	if town_problem != "":
		return town_problem
	var people_problem: String = ResidentRules.validate(state) # M12
	if people_problem != "":
		return people_problem
	var checklist_problem: String = ChecklistRules.validate(state)
	if checklist_problem != "":
		return checklist_problem
	var bond_problem: String = BondRules.validate(state) # M13
	if bond_problem != "":
		return bond_problem
	var talk_problem: String = MajlisRules.validate(state)
	if talk_problem != "":
		return talk_problem
	# Review #3: construction can only be credited up to now; a clock ahead of the calendar would
	# freeze building until the calendar caught up. Behind is normal (time passed below the Well).
	var tc: Dictionary = state["town"]["clock"]
	if ConstructionRules.pos(int(tc["day"]), StringName(tc["slot"])) > ConstructionRules.pos(int(cal["day"]), StringName(cal["slot"])):
		return "town.clock is ahead of the calendar"
	var rests: Variant = (state["delve"] as Dictionary).get("short_rests_left")
	if typeof(rests) != TYPE_INT or int(rests) < 0 or int(rests) > PartyVitals.SHORT_RESTS_PER_DELVE:
		return "delve.short_rests_left must be a whole number from 0 to %d" % PartyVitals.SHORT_RESTS_PER_DELVE
	return ""


## Empty player = no saved position. Otherwise: scene text, 3 finite numbers, finite yaw.
static func _validate_player(p: Dictionary) -> String:
	if p.is_empty():
		return ""
	if typeof(p.get("scene")) != TYPE_STRING:
		return "player.scene must be text"
	var pos: Variant = p.get("position")
	if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		return "player.position must be 3 numbers"
	for c: Variant in pos:
		if not _is_finite_number(c):
			return "player.position must be 3 numbers"
	if not _is_finite_number(p.get("yaw")):
		return "player.yaw must be a number"
	return ""


static func _is_finite_number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and is_finite(v))


static func _walk(v: Variant, depth: int, from_json: bool, reason: Array[String]) -> Variant:
	if reason[0] != "":
		return null
	if depth > MAX_DEPTH:
		reason[0] = "data is nested too deeply (or refers to itself)"
		return null
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return v
		TYPE_STRING_NAME:
			return String(v)
		TYPE_INT:
			if absi(v) > MAX_SAFE_INT:
				reason[0] = "a whole number is too large to save exactly"
				return null
			return v
		TYPE_FLOAT:
			var f: float = v
			if not is_finite(f):
				reason[0] = "a number is not finite (NaN/infinity)"
				return null
			if from_json and f == floorf(f) and absf(f) <= float(MAX_SAFE_INT):
				return int(f)
			return f
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in v:
				out.append(_walk(e, depth + 1, from_json, reason))
				if reason[0] != "":
					return null
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in v:
				if typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME:
					reason[0] = "dictionary keys must be text"
					return null
				d[String(k)] = _walk(v[k], depth + 1, from_json, reason)
				if reason[0] != "":
					return null
			return d
	reason[0] = "a value of type %s can't be saved" % type_string(typeof(v))
	return null
