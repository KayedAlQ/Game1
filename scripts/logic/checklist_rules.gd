class_name ChecklistRules
extends RefCounted
## The district checklist (M12, design/gdd/residents-seal.md R8, F4). Pure over a game state `st`.
## An item is TICKED while it has appeared (wishes: their resident is home and it is their current
## or an earlier wish; hidden goals: revealed) and its condition is true — so a tick can be lost and
## comes back by itself. The FIRST tick is recorded in st.town.checklist_done {item → day} and gives
## the one-time rewards (a wish: bond points with its resident; story/hidden: an unlocked building);
## those are never taken back nor given twice. st.town.wish_step {resident → index of their current wish}.

const CONDITIONS: Array[StringName] = [&"built_count", &"built_building", &"watered_count", &"home_watered",
	&"home_near", &"home_category", &"job_category", &"has_job", &"has_home", &"role", &"all_homes_watered",
	&"nobody_unhoused", &"nobody_jobless", &"person_home", &"flag"]


## Records first ticks and gives their rewards; advances wish chains. Returns events:
## {kind: "ticked", item, text, resident?, bond?, unlocked?}. Safe to call any number of times.
static func update(st: Dictionary, district_id: String = "fereej_al_bir") -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	var ctx: Dictionary = context(st, district_id)
	var changed: bool = true
	while changed: # a wish that ticks can bring on the next one, already true
		changed = false
		for it: ChecklistItemDef in ResidentData.items(district_id):
			var id: String = String(it.id)
			if t["checklist_done"].has(id) or not _ticked(st, it, ctx):
				continue
			t["checklist_done"][id] = int(st["calendar"]["day"])
			var ev: Dictionary = {"kind": "ticked", "item": id, "text": it.text}
			if it.kind == &"wish":
				var rid: String = String(it.resident_id)
				var bond: int = ResidentData.balance().bond_per_wish
				st["bonds"][rid] = int(st["bonds"].get(rid, 0)) + bond
				ev["resident"] = rid
				ev["bond"] = bond
				if int(t["wish_step"].get(rid, 0)) == it.step and _has_step(district_id, rid, it.step + 1):
					t["wish_step"][rid] = it.step + 1
					changed = true
			if it.reward_building != &"":
				ev["unlocked"] = String(it.reward_building)
			events.append(ev)
	return events


## Precomputed facts the conditions read (one water solve per check).
static func context(st: Dictionary, district_id: String) -> Dictionary:
	return {"district": district_id, "solve": FalajRules.solve(st, district_id)}


static func is_ticked(st: Dictionary, item_id: String, district_id: String = "fereej_al_bir") -> bool:
	var it: ChecklistItemDef = ResidentData.item(item_id)
	return it != null and _ticked(st, it, context(st, district_id))


## Ticked now: appeared, revealed and its condition true.
static func _ticked(st: Dictionary, it: ChecklistItemDef, ctx: Dictionary) -> bool:
	return appeared(st, it) and revealed(st, it) and condition_true(st, it, ctx)


## On the list: needs/story/hidden always; a wish when its resident lives here and it is their
## current or an earlier wish (R8.5).
static func appeared(st: Dictionary, it: ChecklistItemDef) -> bool:
	if it.kind != &"wish":
		return true
	var rid: String = String(it.resident_id)
	return st["town"]["residents"].has(rid) and it.step <= int(st["town"]["wish_step"].get(rid, 0))


static func revealed(st: Dictionary, it: ChecklistItemDef) -> bool:
	return it.kind != &"hidden" or bool(st["flags"].get(String(it.reveal_flag), false))


## "?????" for an unrevealed hidden goal, else the item's words.
static func display_text(st: Dictionary, it: ChecklistItemDef) -> String:
	return it.text if revealed(st, it) else "?????"


## The resident's current wish (its id), or "".
static func active_wish(st: Dictionary, resident_id: String, district_id: String = "fereej_al_bir") -> String:
	var step: int = int(st["town"]["wish_step"].get(resident_id, 0))
	for it: ChecklistItemDef in ResidentData.items(district_id):
		if it.kind == &"wish" and String(it.resident_id) == resident_id and it.step == step:
			return String(it.id)
	return ""


## The buildings unlocked by first ticks (rewards are kept even if the tick is later lost).
static func unlocked(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in st["town"]["checklist_done"]:
		var it: ChecklistItemDef = ResidentData.item(String(id))
		if it and it.reward_building != &"":
			out.append(String(it.reward_building))
	return out


## F4: checklist progress K = ticked points now (hidden included) / points of appeared non-hidden items.
static func progress(st: Dictionary, district_id: String, b: SealBalance) -> float:
	var ctx: Dictionary = context(st, district_id)
	var num: float = 0.0
	var den: float = 0.0
	for it: ChecklistItemDef in ResidentData.items(district_id):
		if not appeared(st, it):
			continue
		var pts: float = points(it, b)
		if it.kind != &"hidden":
			den += pts
		if _ticked(st, it, ctx):
			num += pts
	return 0.0 if den <= 0.0 else minf(1.0, num / den)


static func points(it: ChecklistItemDef, b: SealBalance) -> float:
	match it.kind:
		&"wish":
			return b.p_wish
		&"need":
			return b.p_need
		&"story":
			return b.p_story
		_:
			return b.p_hidden


static func condition_true(st: Dictionary, it: ChecklistItemDef, ctx: Dictionary) -> bool:
	var p: Dictionary = it.params
	var rid: String = String(it.resident_id)
	var solve: Dictionary = ctx["solve"]
	match it.condition:
		&"built_count":
			return _built_of(st, String(p.get("category", ""))).size() >= int(p.get("n", 1))
		&"built_building":
			return String(p.get("building", "")) in (st["town"]["plots"] as Dictionary).values()
		&"watered_count":
			var n: int = 0
			for plot: String in _built_of(st, String(p.get("category", ""))):
				if solve["served"].has(plot):
					n += 1
			return n >= int(p.get("n", 1))
		&"home_watered":
			var h: String = ResidentRules.home_of(st, rid)
			return h != "" and solve["served"].has(h)
		&"home_near":
			var h2: String = ResidentRules.home_of(st, rid)
			if h2 == "":
				return false
			for n2: String in ResidentRules.neighbours(h2):
				var b: String = TownRules.built_on(st, n2)
				if b != "" and String(TownData.building(b).category) == String(p.get("category", "")):
					return true
			return false
		&"home_category":
			var h3: String = ResidentRules.home_of(st, rid)
			return h3 != "" and String(TownData.building(TownRules.built_on(st, h3)).category) == String(p.get("category", ""))
		&"job_category":
			var j: String = ResidentRules.job_of(st, rid)
			if j == "" or j in ResidentRules.LEAD_JOBS:
				return false
			return String(TownData.building(TownRules.built_on(st, j)).category) == String(p.get("category", ""))
		&"has_job":
			return ResidentRules.job_of(st, rid) != ""
		&"has_home":
			return ResidentRules.home_of(st, rid) != ""
		&"role":
			return ResidentRules.role_of(st, rid) == String(p.get("role", ""))
		&"all_homes_watered":
			var homes: Array[String] = []
			for c: StringName in ResidentRules.HOME_CATEGORIES:
				homes.append_array(_built_of(st, String(c)))
			if homes.is_empty():
				return false
			for h4: String in homes:
				if not solve["served"].has(h4):
					return false
			return true
		&"nobody_unhoused":
			return ResidentRules.unhoused(st).is_empty()
		&"nobody_jobless":
			return ResidentRules.jobless(st).is_empty()
		&"person_home":
			return ResidentRules.person_home(st, String(p.get("person", "")))
		&"flag":
			return bool(st["flags"].get(String(p.get("flag", "")), false))
	return false


static func _built_of(st: Dictionary, category: String) -> Array[String]:
	var out: Array[String] = []
	for plot: Variant in st["town"]["plots"]:
		var b: BuildingDef = TownData.building(String(st["town"]["plots"][plot]))
		if b and String(b.category) == category:
			out.append(String(plot))
	return out


static func _has_step(district_id: String, rid: String, step: int) -> bool:
	for it: ChecklistItemDef in ResidentData.items(district_id):
		if it.kind == &"wish" and String(it.resident_id) == rid and it.step == step:
			return true
	return false


## "" if the checklist state is valid.
static func validate(st: Dictionary) -> String:
	var t: Dictionary = st["town"]
	if typeof(t.get("checklist_done")) != TYPE_DICTIONARY or typeof(t.get("wish_step")) != TYPE_DICTIONARY:
		return "town.checklist_done and town.wish_step must be objects"
	for id: Variant in t["checklist_done"]:
		if ResidentData.item(String(id)) == null:
			return "the checklist records an unknown item"
		if typeof(t["checklist_done"][id]) != TYPE_INT or int(t["checklist_done"][id]) < 1:
			return "a checklist day must be a whole number ≥ 1"
	for rid: Variant in t["wish_step"]:
		if ResidentData.resident(String(rid)) == null:
			return "a wish chain names an unknown resident"
		var n: Variant = t["wish_step"][rid]
		if typeof(n) != TYPE_INT or int(n) < 0 or (int(n) > 0 and not _has_step("fereej_al_bir", String(rid), int(n))):
			return "a wish chain step is out of range"
	for rid: Variant in st["bonds"]:
		if ResidentData.resident(String(rid)) == null:
			return "bonds name an unknown person"
		if typeof(st["bonds"][rid]) != TYPE_INT or int(st["bonds"][rid]) < 0:
			return "bond points must be whole numbers ≥ 0"
	return ""
