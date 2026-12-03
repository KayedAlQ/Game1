class_name BondRules
extends RefCounted
## Bond points and tiers (M13, design/gdd/majlis-bonds.md R5, F1–F3). Pure: everything reads and writes
## the GameState dict it is given. Saved as GameState.data["bonds"] = {person id: points}.
## Bonds only go up (Kayed 2026-12-03); points stop at the cap. Numbers: data/balance/bonds.tres.

const BALANCE_PATH: String = "res://data/balance/bonds.tres"

static var _balance: BondBalance


static func balance() -> BondBalance:
	if _balance == null:
		_balance = load(BALANCE_PATH) as BondBalance
	return _balance


## Every Well-quarter resident and the other bond people (Mahra, Umm Saif) have a bond.
static func is_person(id: String) -> bool:
	return ResidentData.resident(id) != null or balance().people.has(id)


static func name_of(id: String) -> String:
	return String(balance().people[id]) if balance().people.has(id) else ResidentData.name_of(id)


static func points(st: Dictionary, id: String) -> int:
	return int(st["bonds"].get(id, 0))


## Adds `n` ≥ 0 points (capped). False, and nothing changes, for a negative `n` or an unknown person.
static func add(st: Dictionary, id: String, n: int) -> bool:
	if n < 0 or not is_person(id):
		push_warning("BondRules.add refused: %s %d (bonds only go up; known people only)" % [id, n])
		return false
	if n == 0:
		return true
	st["bonds"][id] = mini(points(st, id) + n, balance().max_points)
	return true


## F3: the number of thresholds reached (equal counts as reached).
static func tier_of(p: int, b: BondBalance) -> int:
	var t: int = 0
	for th: int in b.thresholds:
		if p >= th:
			t += 1
	return t


static func tier(st: Dictionary, id: String) -> int:
	return tier_of(points(st, id), balance())


static func word(st: Dictionary, id: String) -> String:
	return balance().words[clampi(tier(st, id), 0, balance().words.size() - 1)]


## What the player sees (Kayed: word + number + points to the next tier + their wishes on the checklist).
static func view(st: Dictionary, id: String) -> Dictionary:
	var b: BondBalance = balance()
	var p: int = points(st, id)
	var t: int = tier_of(p, b)
	var v: Dictionary = {"word": b.words[clampi(t, 0, b.words.size() - 1)], "points": p, "tier": t,
		"to_next": -1, "next_word": "", "wishes": []}
	if t < b.thresholds.size():
		v["to_next"] = b.thresholds[t] - p
		v["next_word"] = b.words[clampi(t + 1, 0, b.words.size() - 1)]
	var step: int = int(st["town"]["wish_step"].get(id, 0))
	for it: ChecklistItemDef in ResidentData.items("fereej_al_bir"):
		if it.kind == &"wish" and String(it.resident_id) == id and it.step <= step:
			(v["wishes"] as Array).append({"text": it.text, "done": st["town"]["checklist_done"].has(String(it.id))})
	return v


## "Known · 11 (14 to Friendly)"; at the top tier just "Like family · 100".
static func view_text(st: Dictionary, id: String) -> String:
	var v: Dictionary = view(st, id)
	if int(v["to_next"]) < 0:
		return "%s · %d" % [v["word"], v["points"]]
	return "%s · %d (%d to %s)" % [v["word"], v["points"], v["to_next"], v["next_word"]]


## "" or why the saved bonds are wrong.
static func validate(st: Dictionary) -> String:
	for id: Variant in st["bonds"]:
		if not is_person(String(id)):
			return "bonds name an unknown person"
		var p: Variant = st["bonds"][id]
		if typeof(p) != TYPE_INT or int(p) < 0 or int(p) > balance().max_points:
			return "bond points must be whole numbers from 0 to %d" % balance().max_points
	return ""
