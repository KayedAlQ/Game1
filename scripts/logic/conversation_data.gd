class_name ConversationData
extends RefCounted
## Conversation v0 (M13, majlis-bonds.md R4; replaced by the Dialogue Manager in M23): JSON files in
## data/conversations_v0/. A talk = {id, person, order, title, lines: [[speaker, text]], choices:
## [{text, effect 0…max, reply: [[speaker, text]]}]} (2–3 choices). quiet.json: person → list of quiet
## evenings (each a list of lines); "_resident" is the shared pool, with {name} for the person.

const DIR: String = "res://data/conversations_v0/"
const QUIET: String = "quiet.json"
const SHARED_QUIET: String = "_resident"

static var _talks: Dictionary = {} ## id → talk
static var _quiet: Dictionary = {}
static var _loaded: bool = false


## A person's talks in their fixed order (Kayed's default: each once, in order).
static func talks(person: String) -> Array:
	_load()
	var out: Array = []
	for t: Dictionary in _talks.values():
		if String(t["person"]) == person:
			out.append(t)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out


static func talk(id: String) -> Dictionary:
	_load()
	return _talks.get(id, {})


## Quiet evenings for `person` (their own pool, else the shared residents' pool).
static func quiet_pool(person: String) -> Array:
	_load()
	return _quiet.get(person, _quiet.get(SHARED_QUIET, []))


## "" or what is wrong with a talk (the gate's content test; bad files are skipped at runtime).
static func problem(t: Dictionary) -> String:
	if String(t.get("id", "")) == "":
		return "no id"
	if not BondRules.is_person(String(t.get("person", ""))):
		return "unknown person"
	if typeof(t.get("lines")) != TYPE_ARRAY or typeof(t.get("choices")) != TYPE_ARRAY:
		return "lines and choices must be lists"
	var n: int = (t["choices"] as Array).size()
	if n < 2 or n > 3:
		return "a talk has 2–3 choices"
	for c: Variant in t["choices"]:
		if typeof(c) != TYPE_DICTIONARY or String((c as Dictionary).get("text", "")) == "":
			return "a choice needs text"
		var e: int = int((c as Dictionary).get("effect", -1))
		if e < 0 or e > BondRules.balance().max_effect:
			return "a choice's effect must be 0…%d (bonds only go up)" % BondRules.balance().max_effect
	return ""


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var dir := DirAccess.open(DIR)
	if dir == null:
		push_error("ConversationData: no " + DIR)
		return
	for f: String in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + f))
		if f == QUIET:
			if typeof(data) == TYPE_DICTIONARY:
				_quiet = data
			continue
		if typeof(data) != TYPE_DICTIONARY or problem(data) != "":
			push_error("ConversationData: skipped %s (%s)" % [f, problem(data) if typeof(data) == TYPE_DICTIONARY else "not an object"])
			continue
		_talks[String(data["id"])] = data
