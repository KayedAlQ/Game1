class_name ConstructionRules
extends RefCounted
## Town construction over time (M10, design/gdd/town-district.md R9–R10, F1–F3). Pure over a game
## state dictionary `st`. It READS time and never moves it: the town scene calls catch_up() with
## the calendar's (day, slot) after every move, on load and on arrival, and the work shifts that
## passed since st.town.clock are credited one by one.
##
## Work shifts: morning and afternoon; in summer the morning only (Kayed 2026-12-03). A shift
## counts once time has moved past it. Per shift: builder 2 + helper 1 each + Humaid 1 if he helps
## (F2). At every check point (each shift's start and "now") a free builder picks up the first
## queued plan whose crate is full (queue order; unready crates are skipped).

const BUILDER_POINTS: int = 2 ## p_B
const HELPER_POINTS: int = 1 ## p_H (helpers and Humaid)
const WORK_SLOTS: Array[StringName] = [&"morning", &"afternoon"]


## The work shifts passed moving from (from_day, from_slot) to (to_day, to_slot): [{day, slot}].
static func shifts_between(from_day: int, from_slot: StringName, to_day: int, to_slot: StringName) -> Array:
	var out: Array = []
	var a: int = _pos(from_day, from_slot)
	var b: int = _pos(to_day, to_slot)
	if b <= a:
		return out
	for d in range(from_day, to_day + 1):
		for s: StringName in WORK_SLOTS:
			var p: int = _pos(d, s)
			if p < a or p >= b:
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
	for shift: Dictionary in shifts_between(int(clock["day"]), StringName(clock["slot"]), day, slot):
		events.append_array(try_start(st))
		events.append_array(_work_shift(st, int(shift["day"]), StringName(shift["slot"])))
	if _pos(day, slot) > _pos(int(clock["day"]), StringName(clock["slot"])):
		t["clock"] = {"day": day, "slot": String(slot)}
		var help: Dictionary = t["help"]
		if not help.is_empty() and _pos(int(help["day"]), StringName(help["slot"])) < _pos(day, slot):
			t["help"] = {} # its shift is over
	events.append_array(try_start(st))
	return events


## A check point: each free builder takes the first queued plan whose crate is full. The crate is
## used up; for a replacement the old building comes down and half its cost is given back (bag
## first, then the storeroom) AFTER the crate is used, so it can't pay for the new one.
static func try_start(st: Dictionary) -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	for builder: String in _free_builders(st):
		var picked: String = ""
		for plot_id: Variant in t["queue"]:
			if TownRules.crate_full(st, String(plot_id)) and TownRules.fits(String(plot_id), String(t["plans"][plot_id]["building"])):
				picked = String(plot_id)
				break
		if picked == "":
			break
		var pl: Dictionary = t["plans"][picked]
		var ev: Dictionary = {"kind": "started", "plot": picked, "building": String(pl["building"]), "refund": {}}
		var old: String = TownRules.built_on(st, picked)
		t["plans"].erase(picked)
		t["queue"].erase(picked)
		if old != "":
			t["plots"].erase(picked)
			ev["refund"] = TownRules.half(TownData.building(old).cost)
			ev["given"] = TownRules.give(st, ev["refund"])
			ev["replaced"] = old
		t["works"][picked] = {"building": String(pl["building"]), "progress": 0, "builder": builder,
			"helpers": (pl["helpers"] as Array).duplicate()}
		events.append(ev)
	return events


static func _work_shift(st: Dictionary, day: int, slot: StringName) -> Array:
	var t: Dictionary = st["town"]
	var events: Array = []
	var help: Dictionary = t["help"]
	for plot_id: Variant in (t["works"] as Dictionary).keys():
		var w: Dictionary = t["works"][plot_id]
		var r: int = BUILDER_POINTS + HELPER_POINTS * (w["helpers"] as Array).size()
		if not help.is_empty() and String(help["plot"]) == String(plot_id) \
				and int(help["day"]) == day and StringName(help["slot"]) == slot:
			r += HELPER_POINTS
		w["progress"] = int(w["progress"]) + r
		var b: BuildingDef = TownData.building(String(w["building"]))
		if int(w["progress"]) >= TownData.work_points(b):
			t["works"].erase(plot_id)
			t["plots"][String(plot_id)] = String(w["building"])
			events.append({"kind": "finished", "plot": String(plot_id), "building": String(w["building"])})
	if not help.is_empty() and int(help["day"]) == day and StringName(help["slot"]) == slot:
		t["help"] = {}
	return events


static func _free_builders(st: Dictionary) -> Array[String]:
	var busy: Dictionary = {}
	for plot_id: Variant in st["town"]["works"]:
		busy[String(st["town"]["works"][plot_id]["builder"])] = true
	var day: int = int(st["town"]["clock"]["day"])
	var out: Array[String] = []
	for id: String in TownData.builder_ids():
		if not busy.has(id) and TownData.worker(id).present_from_day <= day:
			out.append(id)
	return out


static func _pos(day: int, slot: StringName) -> int:
	return day * CalendarRules.SLOTS.size() + CalendarRules.slot_index(slot)
