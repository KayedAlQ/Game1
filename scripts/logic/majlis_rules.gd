class_name MajlisRules
extends RefCounted
## The majlis (M13, design/gdd/majlis-bonds.md R1–R4): rebuilt from ruins on its fixed plot; open in the
## evening; who is gathered; the next talk or a quiet evening; finishing them gives bond points.
## Pure. The scene spends the calendar's `social` slot when a sitting ends (Kayed: walking in is free).
## Saved: GameState.data["talks"] = {person: {"seen": [talk ids], "quiet": next quiet-evening index}}.

const PLOT: String = "fb_majlis"
const BUILDING: String = "majlis"
const RUINS: String = "The majlis is still in ruins."
const STAYS: String = "The majlis stays."
const FIRST_GUESTS: Array[String] = ["mahra", "umm_saif"] ## in town from the prologue (R3.2)


static func is_rebuilt(st: Dictionary) -> bool:
	return TownRules.built_on(st, PLOT) == BUILDING


## "" if Humaid can sit with someone now, else why not (ruins first, then the calendar's own text).
static func can_enter(st: Dictionary) -> String:
	if not is_rebuilt(st):
		return RUINS
	var cal: Dictionary = st["calendar"]
	return CalendarRules.can_do(&"social", int(cal["day"]), StringName(cal["slot"]))


## Mahra and Umm Saif, then every resident living in the quarter (Kayed: all on the guest list).
static func guests(st: Dictionary) -> Array[String]:
	var out: Array[String] = FIRST_GUESTS.duplicate()
	for id: String in ResidentRules.present(st):
		if not id in out:
			out.append(id)
	return out


static func _talks_of(st: Dictionary, person: String) -> Dictionary:
	if not st["talks"].has(person):
		st["talks"][person] = {"seen": [], "quiet": 0}
	return st["talks"][person]


static func seen(st: Dictionary, person: String) -> Array:
	return (st["talks"].get(person, {}) as Dictionary).get("seen", [])


## The next unseen talk (fixed order), or {} → a quiet evening.
static func next_talk(st: Dictionary, person: String) -> Dictionary:
	var done: Array = seen(st, person)
	for t: Dictionary in ConversationData.talks(person):
		if not String(t["id"]) in done:
			return t
	return {}


## A sitting ends with choice `choice`: +G_sit + effect, the talk is seen. {reason, gain}.
static func finish_talk(st: Dictionary, person: String, talk_id: String, choice: int) -> Dictionary:
	var t: Dictionary = ConversationData.talk(talk_id)
	if t.is_empty() or String(t["person"]) != person:
		return {"reason": "That isn't %s's talk." % BondRules.name_of(person), "gain": 0}
	if talk_id in seen(st, person):
		return {"reason": "You've had that talk.", "gain": 0}
	if choice < 0 or choice >= (t["choices"] as Array).size():
		return {"reason": "There's no such answer.", "gain": 0}
	var before: int = BondRules.points(st, person)
	BondRules.add(st, person, BondRules.balance().sit_gain + int(t["choices"][choice]["effect"]))
	(_talks_of(st, person)["seen"] as Array).append(talk_id)
	return {"reason": "", "gain": BondRules.points(st, person) - before}


## Tonight's quiet-evening lines for `person` ({name} filled in), looping through their pool.
static func quiet_lines(st: Dictionary, person: String) -> Array:
	var pool: Array = ConversationData.quiet_pool(person)
	if pool.is_empty():
		return [["", "You sit together for a while."]]
	var i: int = int((st["talks"].get(person, {}) as Dictionary).get("quiet", 0)) % pool.size()
	var out: Array = []
	for line: Array in pool[i]:
		out.append([String(line[0]).replace("{name}", BondRules.name_of(person)), String(line[1]).replace("{name}", BondRules.name_of(person))])
	return out


## A quiet evening ends: +G_repeat and the next lines next time. Returns the points gained.
static func finish_quiet(st: Dictionary, person: String) -> int:
	if not BondRules.is_person(person):
		return 0
	var before: int = BondRules.points(st, person)
	BondRules.add(st, person, BondRules.balance().quiet_gain)
	var t: Dictionary = _talks_of(st, person)
	t["quiet"] = int(t["quiet"]) + 1
	return BondRules.points(st, person) - before


## "" or why the saved talks are wrong.
static func validate(st: Dictionary) -> String:
	for person: Variant in st["talks"]:
		if not BondRules.is_person(String(person)):
			return "talks name an unknown person"
		var t: Variant = st["talks"][person]
		if typeof(t) != TYPE_DICTIONARY or typeof((t as Dictionary).get("seen")) != TYPE_ARRAY:
			return "talks must hold a seen list"
		var q: Variant = (t as Dictionary).get("quiet")
		if typeof(q) != TYPE_INT or int(q) < 0:
			return "talks.quiet must be a whole number ≥ 0"
		for id: Variant in t["seen"]:
			var talk: Dictionary = ConversationData.talk(String(id))
			if talk.is_empty() or String(talk["person"]) != String(person):
				return "talks record an unknown talk"
	return ""
