class_name Party
extends RefCounted
## Who fights (M08 playtest: party swap in safe rooms). GameState.data["party"] = [leader, a, b]:
## Humaid always leads; two companions from the roster. [] (new game / old save) = DEFAULT.
## Recruitment by story comes later (M18); until then the whole roster is available.

const LEADER: String = "humaid"
const SIZE: int = 3
const ROSTER: Array[String] = ["humaid", "mahra", "kayed", "george"]
const DEFAULT: Array[String] = ["humaid", "mahra", "kayed"]
const DIR: String = "res://data/characters/"


static func ids() -> Array[String]:
	var stored: Variant = GameState.data.get("party", [])
	var src: Array = DEFAULT
	if typeof(stored) == TYPE_ARRAY and not (stored as Array).is_empty() and problem(stored) == "":
		src = stored
	var out: Array[String] = []
	for id: Variant in src:
		out.append(String(id))
	return out


static func members() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	for id: String in ids():
		var c := load(DIR + id + ".tres") as CharacterDef
		if c:
			out.append(c)
	return out


## Companions available to swap in (everyone but the leader).
static func companions() -> Array[String]:
	var out: Array[String] = []
	for id: String in ROSTER:
		if id != LEADER:
			out.append(id)
	return out


## Sets the two companions. False (and nothing changes) if the choice isn't valid.
static func set_companions(a: String, b: String) -> bool:
	var p: Array = [LEADER, a, b]
	if problem(p) != "":
		return false
	GameState.data["party"] = p
	return true


## "" if `p` is a valid stored party ([] counts as valid: it means the default).
static func problem(p: Array) -> String:
	if p.is_empty():
		return ""
	if p.size() != SIZE:
		return "a party is %d people" % SIZE
	# Types and roster first, so nothing is coerced before it's known to be text (M08 review #9).
	for id: Variant in p:
		if typeof(id) != TYPE_STRING or not ROSTER.has(String(id)):
			return "unknown party member"
	if String(p[0]) != LEADER:
		return "Humaid leads the party"
	var seen: Dictionary = {}
	for id: Variant in p:
		if seen.has(id):
			return "someone is in the party twice"
		seen[id] = true
	return ""
