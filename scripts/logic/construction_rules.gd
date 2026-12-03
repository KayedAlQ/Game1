class_name ConstructionRules
extends RefCounted
## Town construction over time (M10, design/gdd/town-district.md R9–R10, F1–F3). Pure over a game
## state dictionary `st`. It READS time and never moves it: the town scene calls catch_up() with
## the calendar's (day, slot) after every move, on load and on arrival, and the work shifts that
## passed since st.town.clock are credited one by one.
##
## Work shifts: morning and afternoon; in summer the morning only (Kayed 2026-12-03). A shift's work
## shows AT ITS START (M10 playtest, Kayed: "the building should grow at the start of the day"):
## when time reaches a morning or afternoon, that shift is credited — you wake up and the walls are
## higher. A job that starts during a slot gets its first work at the next shift. Per shift: builder
## 2 + helper 1 each (F2); Humaid's help is added at once when he helps (help_now). At every check
## point (the clock, each shift after its work, "now") a free builder picks up the first queued plan
## whose crate is full (queue order; unready crates are skipped).

const BUILDER_POINTS: int = 2 ## p_B
const HELPER_POINTS: int = 1 ## p_H (helpers and Humaid)
const WORK_SLOTS: Array[StringName] = [&"morning", &"afternoon"]
const MAX_CATCH_UP_DAYS: int = 400 ## a saved interval longer than a year is clamped (review #3)


## The work shifts that BEGIN while moving from (from_day, from_slot) to (to_day, to_slot), i.e. in
## (from, to]: [{day, slot}]. The shift time is at already began (and was credited) when it arrived.
static func shifts_between(from_day: int, from_slot: StringName, to_day: int, to_slot: StringName) -> Array:
	var out: Array = []
	var a: int = _pos(from_day, from_slot)
	var b: int = _pos(to_day, to_slot)
	if b <= a:
		return out
	if to_day - from_day > MAX_CATCH_UP_DAYS:
		from_day = to_day - MAX_CATCH_UP_DAYS # a hand-edited or ancient interval: never loop for ages
		a = _pos(from_day, &"morning")
	for d in range(from_day, to_day + 1):
		for s: StringName in WORK_SLOTS:
			var p: int = _pos(d, s)
			if p <= a or p > b:
				continue
			if s == &"afternoon" and CalendarRules.is_summer(d):
				continue # no work in the summer afternoon heat
			out.append({"day": d, "slot": String(s)})
	return out


## Credits every shift between the town clock and (day, slot), starting and finishing jobs on the
## way; sets the clock to (day, slot). Returns events: {kind: "started"|"finished", plot, building,
## refund?, given?}. Safe to call any number of times.
static func catch_up(st: Dictionary, day: int, slot: StringName) -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	var clock: Dictionary = t["clock"]
	var shifts: Array = shifts_between(int(clock["day"]), StringName(clock["slot"]), day, slot)
	if not shifts.is_empty():
		events.append_array(try_start(st, int(clock["day"]))) # a job waiting at the clock gets these shifts
	for shift: Dictionary in shifts:
		# The shift's work first (a job that finishes here used this shift), then the next job starts
		# and is credited from the following shift.
		events.append_array(_work_shift(st, int(shift["day"]), StringName(shift["slot"])))
		events.append_array(try_start(st, int(shift["day"])))
	if _pos(day, slot) > _pos(int(clock["day"]), StringName(clock["slot"])):
		t["clock"] = {"day": day, "slot": String(slot)}
	events.append_array(try_start(st, day))
	return events


## Humaid works beside them for the current slot (M10 playtest: shifts show at their start, so his
## part is added at once). The caller checks TownRules.can_help and the calendar, then spends the
## slot. Returns events (a "finished" if his work completes it).
static func help_now(st: Dictionary, plot_id: String) -> Array:
	var w: Dictionary = st["town"]["works"].get(plot_id, {})
	if w.is_empty() or TownRules.can_help(st, plot_id) != "":
		return []
	w["progress"] = int(w["progress"]) + HELPER_POINTS
	return _finish_if_done(st, plot_id)


## A check point: each free builder takes the first queued plan whose crate is full. The crate is
## used up; for a replacement the old building comes down and half its cost is given back (bag
## first, then the storeroom) AFTER the crate is used, so it can't pay for the new one.
## `day`: the day of this check point (-1 = the town clock's); builders present from a later day wait.
## Every start condition is rechecked here (review #1), not only at planning time.
static func try_start(st: Dictionary, day: int = -1) -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	if day < 0:
		day = int(t["clock"]["day"])
	for lead: String in _free_leads(st, day):
		var role: StringName = TownData.worker(lead).role
		var picked: String = ""
		for key: Variant in t["queue"]:
			var pl: Dictionary = t["plans"].get(key, {})
			if TownRules.job_role(pl) == role and TownRules.start_problem(st, String(key)) == "":
				picked = String(key)
				break
		if picked == "":
			continue
		var pl: Dictionary = t["plans"][picked]
		var ev: Dictionary = {"kind": "started", "plot": picked, "building": String(pl.get("building", "")),
			"name": TownRules.job_name(pl), "lead": lead, "refund": {}}
		var old: String = "" if pl.has("falaj") else TownRules.built_on(st, picked)
		t["plans"].erase(picked)
		t["queue"].erase(picked)
		if old != "":
			t["plots"].erase(picked)
			ResidentRules.vacate_work(st, picked) # the old workplace's workers are out of work (M12)
			ev["refund"] = TownRules.half(TownData.building(old).cost)
			ev["given"] = TownRules.give(st, ev["refund"])
			ev["replaced"] = old
		var work: Dictionary = {"progress": 0, "builder": lead, "helpers": (pl["helpers"] as Array).duplicate()}
		if pl.has("falaj"):
			work["falaj"] = pl["falaj"]
		else:
			work["building"] = String(pl["building"])
		t["works"][picked] = work
		events.append(ev)
	return events


static func _work_shift(st: Dictionary, _day: int, _slot: StringName) -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	for key: Variant in (t["works"] as Dictionary).keys():
		var w: Dictionary = t["works"][key]
		w["progress"] = int(w["progress"]) + BUILDER_POINTS + HELPER_POINTS * (w["helpers"] as Array).size()
		events.append_array(_finish_if_done(st, String(key)))
	return events


static func _finish_if_done(st: Dictionary, key: String) -> Array:
	var t: Dictionary = st["town"]
	var w: Dictionary = t["works"][key]
	if int(w["progress"]) < TownRules.job_points(w):
		return []
	t["works"].erase(key)
	if w.has("falaj"):
		FalajRules.finish(st, w["falaj"]) # the whole job at once: water flows only now (Kayed 2026-12-03)
	else:
		t["plots"][key] = String(w["building"])
	return [{"kind": "finished", "plot": key, "building": String(w.get("building", "")), "name": TownRules.job_name(w),
		"lead": String(w["builder"])}]


## Leads present on `day` who neither lead nor help on a running job, nor are promised as a helper
## to a queued one (a lead helping the other trade is busy).
static func _free_leads(st: Dictionary, day: int) -> Array[String]:
	var busy: Dictionary = {}
	for key: Variant in st["town"]["works"]:
		var w: Dictionary = st["town"]["works"][key]
		busy[String(w["builder"])] = true
		for h: Variant in w["helpers"]:
			busy[String(h)] = true
	for key: Variant in st["town"]["queue"]:
		for h: Variant in (st["town"]["plans"].get(key, {}) as Dictionary).get("helpers", []):
			busy[String(h)] = true
	var out: Array[String] = []
	for id: String in TownData.all_lead_ids():
		if not busy.has(id) and TownData.worker(id).present_from_day <= day and ResidentRules.lead_at_work(st, id):
			out.append(id) # M12 playtest: only once Humaid has taken him on
	return out


## Position of (day, slot) on the one time line (4 slots a day). Public for validation.
static func pos(day: int, slot: StringName) -> int:
	return _pos(day, slot)


static func _pos(day: int, slot: StringName) -> int:
	return day * CalendarRules.SLOTS.size() + CalendarRules.slot_index(slot)
