class_name StateSchema
extends RefCounted
## The shape of GameState.data and the rules for what may be persisted. Pure, no nodes.
## Persisted values must be JSON shapes: null, bool, int, float, String, Array, Dictionary
## (with String keys). JSON turns ints into floats, so normalize() turns integral floats back
## into ints after loading (consequence: a float flag like 2.0 comes back as int 2).

const MAX_SAFE_INT: float = 9007199254740991.0 # 2^53 - 1


static func defaults() -> Dictionary:
	return {
		"calendar": {"day": 1, "slot": "morning"},
		"flags": {},
		"party": [],
		"inventory": {},
		"town": {},
		"bonds": {},
		"player": {},
	}


## True if `v` (recursively) is made only of JSON-safe values.
static func is_json_value(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return true
		TYPE_FLOAT:
			return is_finite(v)
		TYPE_STRING_NAME:
			return true # stored as String
		TYPE_ARRAY:
			for e: Variant in v:
				if not is_json_value(e):
					return false
			return true
		TYPE_DICTIONARY:
			for k: Variant in v:
				if typeof(k) != TYPE_STRING and typeof(k) != TYPE_STRING_NAME:
					return false
				if not is_json_value(v[k]):
					return false
			return true
	return false


## Deep copy with integral floats turned back into ints and StringNames into Strings.
static func normalize(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			if is_finite(f) and f == floorf(f) and absf(f) <= MAX_SAFE_INT:
				return int(f)
			return f
		TYPE_STRING_NAME:
			return String(v)
		TYPE_ARRAY:
			var out: Array = []
			for e: Variant in v:
				out.append(normalize(e))
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in v:
				d[String(k)] = normalize(v[k])
			return d
	return v


## "" if `state` is a valid GameState payload, else a human-readable reason.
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
	if typeof(cal.get("slot")) != TYPE_STRING:
		return "calendar.slot must be text"
	if not is_json_value(state):
		return "state contains values that can't be saved"
	return ""
