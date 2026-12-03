class_name TownRules
extends RefCounted
## Town plots, plans, site crates, the word, helpers, removal and refunds (M10). Pure over a game
## state dictionary `st` (GameState.data's shape): reads/writes st["town"], st["inventory"],
## st["storage"]. Design: design/gdd/town-district.md R6–R12, F4–F5; Kayed's decisions 2026-12-03.
##
## st["town"] (save v11):
##   plots: {plot id → building id}          what stands (day-1 houses included)
##   plans: {plot id → {building, crate: {item → n}, helpers: [worker ids]}}
##   queue: [plot id]                        the word was given; waiting for crate + builder
##   works: {plot id → {building, progress, builder, helpers}}   under construction
##   clock: {day, slot}                      time construction has been credited up to
##   help:  {} or {plot, day, slot}          Humaid helps on that shift
## Nothing here ever takes materials on its own: they move only through put_in / fill_from_storeroom
## (and back through cancel/refunds). Crate contents are reserved: not in the bag or storeroom.

const REFUND_SHARE_NUM: int = 1 ## refund = floor(cost × 1/2) per item (F4, Kayed: half)
const REFUND_SHARE_DEN: int = 2
const LIVED_IN: String = "Someone lives here."


## The town of a new game at (day, slot): the day-1 houses, nothing planned.
static func new_town(day: int = 1, slot: StringName = &"morning") -> Dictionary:
	var plots: Dictionary = {}
	for id: String in TownData.plot_ids():
		var p: PlotDef = TownData.plot(id)
		if p.start_building != &"":
			plots[id] = String(p.start_building)
	return {"plots": plots, "plans": {}, "queue": [], "works": {}, "clock": {"day": day, "slot": String(slot)}, "help": {}}


# --- fit and state -----------------------------------------------------------------------

## The building fits the plot: allowed category and exactly the plot's size (Kayed 2026-12-03).
static func fits(plot_id: String, building_id: String) -> bool:
	var p: PlotDef = TownData.plot(plot_id)
	var b: BuildingDef = TownData.building(building_id)
	return p != null and b != null and b.size == p.size and b.category in p.allowed_categories


static func fitting_buildings(plot_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in TownData.building_ids():
		if fits(plot_id, id):
			out.append(id)
	return out


## &"empty" | &"planned" | &"waiting" | &"building" | &"built". A built plot with a replacement plan
## reads planned/waiting (the old building still stands: see built_on()).
static func plot_state(st: Dictionary, plot_id: String) -> StringName:
	var t: Dictionary = st["town"]
	if t["works"].has(plot_id):
		return &"building"
	if t["plans"].has(plot_id):
		return &"waiting" if plot_id in t["queue"] else &"planned"
	if t["plots"].has(plot_id):
		return &"built"
	return &"empty"


static func built_on(st: Dictionary, plot_id: String) -> String:
	return String(st["town"]["plots"].get(plot_id, ""))


## A day-1 house with its people still in it (M12 lets residents move; until then it stays).
static func is_lived_in(st: Dictionary, plot_id: String) -> bool:
	var p: PlotDef = TownData.plot(plot_id)
	return p != null and p.start_lived_in and built_on(st, plot_id) == String(p.start_building)


static func building_name(id: String) -> String:
	var b: BuildingDef = TownData.building(id)
	return b.display_name if b else id


# --- plans ---------------------------------------------------------------------------------

## Makes a plan (free; any number of plots, one plan per plot). "" or the reason it can't.
static func plan(st: Dictionary, plot_id: String, building_id: String) -> String:
	var t: Dictionary = st["town"]
	if TownData.plot(plot_id) == null:
		return "There's no plot here."
	if t["plans"].has(plot_id) or t["works"].has(plot_id):
		return "This plot already has a plan."
	if is_lived_in(st, plot_id):
		return LIVED_IN
	if not fits(plot_id, building_id):
		return "That doesn't fit this plot."
	if built_on(st, plot_id) == building_id:
		return "already built here"
	t["plans"][plot_id] = {"building": building_id, "crate": {}, "helpers": []}
	return ""


## Another building for a plan that hasn't started: items the new one also needs stay in the crate
## (up to its cost), the rest go to the storeroom; the word must be given again.
static func change_plan(st: Dictionary, plot_id: String, building_id: String) -> String:
	var t: Dictionary = st["town"]
	if not t["plans"].has(plot_id):
		return "There's no plan here."
	if not fits(plot_id, building_id):
		return "That doesn't fit this plot."
	if built_on(st, plot_id) == building_id:
		return "already built here"
	var new_cost: Dictionary = TownData.building(building_id).cost
	var old_crate: Dictionary = t["plans"][plot_id]["crate"]
	var kept: Dictionary = {}
	for item: Variant in old_crate:
		var keep: int = mini(int(old_crate[item]), int(new_cost.get(String(item), 0)))
		if keep > 0:
			kept[String(item)] = keep
		_add(st["storage"], String(item), int(old_crate[item]) - keep, false)
	t["plans"][plot_id] = {"building": building_id, "crate": kept, "helpers": []}
	t["queue"].erase(plot_id)
	return ""


## Cancels a plan before work starts: everything in its crate goes back, in full, to the storeroom.
static func cancel_plan(st: Dictionary, plot_id: String) -> String:
	var t: Dictionary = st["town"]
	if not t["plans"].has(plot_id):
		return "There's no plan here."
	var crate: Dictionary = t["plans"][plot_id]["crate"]
	for item: Variant in crate:
		_add(st["storage"], String(item), int(crate[item]), false)
	t["plans"].erase(plot_id)
	t["queue"].erase(plot_id)
	return ""


# --- site crates (F5) ------------------------------------------------------------------------

## What the plan's crate still needs: {item → n > 0}.
static func needed(st: Dictionary, plot_id: String) -> Dictionary:
	var pl: Dictionary = st["town"]["plans"].get(plot_id, {})
	if pl.is_empty():
		return {}
	var cost: Dictionary = TownData.building(String(pl["building"])).cost
	var out: Dictionary = {}
	for item: Variant in cost:
		var n: int = int(cost[item]) - int((pl["crate"] as Dictionary).get(String(item), 0))
		if n > 0:
			out[String(item)] = n
	return out


static func needed_text(st: Dictionary, plot_id: String) -> String:
	return BuildRules.cost_text(needed(st, plot_id))


static func crate_full(st: Dictionary, plot_id: String) -> bool:
	return st["town"]["plans"].has(plot_id) and needed(st, plot_id).is_empty()


## Put in from the bag: per item min(chosen, still needed, in the bag). Returns what moved.
static func put_in(st: Dictionary, plot_id: String, chosen: Dictionary) -> Dictionary:
	var need: Dictionary = needed(st, plot_id)
	var moved: Dictionary = {}
	for item: Variant in chosen:
		var id: String = String(item)
		var n: int = mini(mini(int(chosen[item]), int(need.get(id, 0))), int(st["inventory"].get(id, 0)))
		if n > 0:
			_take(st["inventory"], id, n)
			_add(st["town"]["plans"][plot_id]["crate"], id, n, false)
			moved[id] = n
	return moved


## Fill from the storeroom (one button): per item min(still needed, in the storeroom).
static func fill_from_storeroom(st: Dictionary, plot_id: String) -> Dictionary:
	var need: Dictionary = needed(st, plot_id)
	var moved: Dictionary = {}
	for id: String in need:
		var n: int = mini(int(need[id]), int(st["storage"].get(id, 0)))
		if n > 0:
			_take(st["storage"], id, n)
			_add(st["town"]["plans"][plot_id]["crate"], id, n, false)
			moved[id] = n
	return moved


## Everything sitting in site crates, per item (the bag screen's "In site crates" line).
static func crate_totals(st: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var plans: Dictionary = st["town"]["plans"]
	for plot_id: Variant in plans:
		var crate: Dictionary = plans[plot_id]["crate"]
		for item: Variant in crate:
			_add(out, String(item), int(crate[item]), false)
	return out


static func crate_totals_text(st: Dictionary) -> String:
	return BuildRules.cost_text(crate_totals(st))


# --- the word, helpers, the queue -----------------------------------------------------------

## Humaid gives the word (free, no slot): the plan joins the builder's queue with these helpers.
## Small buildings take the builder only; medium up to 2 helpers, large up to 4; each helper must be
## free (not on another running or queued job).
static func give_word(st: Dictionary, plot_id: String, helpers: Array) -> String:
	var t: Dictionary = st["town"]
	if not t["plans"].has(plot_id):
		return "There's no plan here."
	if plot_id in t["queue"]:
		return "The word is already given."
	var b: BuildingDef = TownData.building(String(t["plans"][plot_id]["building"]))
	if helpers.size() > TownData.helper_cap(b):
		return "Small buildings are Ustad Juma's alone." if TownData.helper_cap(b) == 0 \
			else "At most %d helpers on this building." % TownData.helper_cap(b)
	var seen: Dictionary = {}
	for h: Variant in helpers:
		var id: String = String(h)
		var w: WorkerDef = TownData.worker(id)
		if w == null or w.role != &"helper":
			return "%s can't help on a build." % (w.display_name if w else id)
		if seen.has(id):
			return "%s is chosen twice." % w.display_name
		seen[id] = true
		if not helper_free(st, id):
			return "%s is %s." % [w.display_name, helper_status(st, id)]
	var list: Array = []
	for h: Variant in helpers:
		list.append(String(h))
	t["plans"][plot_id]["helpers"] = list
	t["queue"].append(plot_id)
	return ""


## A helper is free unless chosen for a running job or a queued plan.
static func helper_free(st: Dictionary, worker_id: String) -> bool:
	return _helping_on(st, worker_id) == ""


## What the helper is doing now: "helping on the <building>" or their own job line.
static func helper_status(st: Dictionary, worker_id: String) -> String:
	var b: String = _helping_on(st, worker_id)
	if b != "":
		return "helping on the %s" % building_name(b)
	var w: WorkerDef = TownData.worker(worker_id)
	return w.job_line if w else ""


static func move_to_front(st: Dictionary, plot_id: String) -> String:
	var q: Array = st["town"]["queue"]
	if not plot_id in q:
		return "That plan isn't waiting for Ustad Juma."
	q.erase(plot_id)
	q.push_front(plot_id)
	return ""


## "" if this plot's plan may start right now (builder aside): the same rules as planning — it
## fits, it doesn't replace a lived-in home or itself — and its crate is full. The queue checks
## this before using up a crate or giving a refund (M10 review #1).
static func start_problem(st: Dictionary, plot_id: String) -> String:
	var pl: Dictionary = st["town"]["plans"].get(plot_id, {})
	if pl.is_empty():
		return "There's no plan here."
	var b: String = String(pl["building"])
	if not fits(plot_id, b):
		return "That doesn't fit this plot."
	if is_lived_in(st, plot_id):
		return LIVED_IN
	if built_on(st, plot_id) == b:
		return "already built here"
	if not crate_full(st, plot_id):
		return "crate needs " + needed_text(st, plot_id)
	return ""


## Why a queued plan hasn't started: "crate needs …" or "<builder> is building the <x>".
static func waiting_reason(st: Dictionary, plot_id: String) -> String:
	if not crate_full(st, plot_id):
		return "crate needs " + needed_text(st, plot_id)
	var works: Dictionary = st["town"]["works"]
	for b: String in TownData.builder_ids():
		for other: Variant in works:
			if String(works[other]["builder"]) == b:
				return "%s is building the %s" % [TownData.worker(b).display_name, building_name(String(works[other]["building"]))]
	return "starting soon"


# --- Humaid helping (one slot; medium/large under construction) ------------------------------

## "" if Humaid may help on this plot's build (the calendar check is the caller's).
static func can_help(st: Dictionary, plot_id: String) -> String:
	var w: Dictionary = st["town"]["works"].get(plot_id, {})
	if w.is_empty():
		return "Nothing is being built here."
	if TownData.helper_cap(TownData.building(String(w["building"]))) == 0:
		return "Ustad Juma builds the small ones alone."
	return ""


## Humaid works on `plot_id` during the shift (day, slot); counted when time moves past it.
static func set_help(st: Dictionary, plot_id: String, day: int, slot: StringName) -> void:
	st["town"]["help"] = {"plot": plot_id, "day": day, "slot": String(slot)}


# --- removal and refunds (F4) ----------------------------------------------------------------

## floor(half) of each item in `cost`; zero items dropped.
static func half(cost: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for item: Variant in cost:
		var n: int = int(cost[item]) * REFUND_SHARE_NUM / REFUND_SHARE_DEN
		if n > 0:
			out[String(item)] = n
	return out


## Removes a standing building at once; half its cost to the storeroom. A waiting replacement plan
## (and its crate) stays. {reason, refund}.
static func remove(st: Dictionary, plot_id: String) -> Dictionary:
	var t: Dictionary = st["town"]
	var b: String = built_on(st, plot_id)
	if b == "":
		return {"reason": "Nothing stands here.", "refund": {}}
	if is_lived_in(st, plot_id):
		return {"reason": LIVED_IN, "refund": {}}
	var refund: Dictionary = half(TownData.building(b).cost)
	for item: String in refund:
		_add(st["storage"], item, int(refund[item]), false)
	t["plots"].erase(plot_id)
	return {"reason": "", "refund": refund}


## Stops a build in progress: progress lost, half the building's cost to the storeroom, workers freed.
static func cancel_build(st: Dictionary, plot_id: String) -> Dictionary:
	var t: Dictionary = st["town"]
	var w: Dictionary = t["works"].get(plot_id, {})
	if w.is_empty():
		return {"reason": "Nothing is being built here.", "refund": {}}
	var refund: Dictionary = half(TownData.building(String(w["building"])).cost)
	for item: String in refund:
		_add(st["storage"], item, int(refund[item]), false)
	t["works"].erase(plot_id)
	if not (t["help"] as Dictionary).is_empty() and String(t["help"].get("plot", "")) == plot_id:
		t["help"] = {}
	return {"reason": "", "refund": refund}


## Gives `items` bag first, overflow to the storeroom (as Inventory.give, on `st`).
static func give(st: Dictionary, items: Dictionary) -> Dictionary:
	var bag: Dictionary = {}
	var stored: Dictionary = {}
	for key: Variant in items:
		var id: String = String(key)
		var n: int = int(items[key])
		if n <= 0 or not Items.exists(id):
			continue
		var took: int = clampi(n, 0, maxi(Items.stack_max(id) - int(st["inventory"].get(id, 0)), 0))
		if took > 0:
			_add(st["inventory"], id, took, false)
			bag[id] = took
		if n - took > 0:
			_add(st["storage"], id, n - took, false)
			stored[id] = n - took
	return {"bag": bag, "stored": stored}


# --- validation (save v11) ---------------------------------------------------------------------

## "" if `town` is a valid town, else why not. Saved ids are untrusted.
static func validate(town: Dictionary) -> String:
	for key: String in ["plots", "plans", "works", "clock", "help"]:
		if typeof(town.get(key)) != TYPE_DICTIONARY:
			return "town.%s must be an object" % key
	if typeof(town.get("queue")) != TYPE_ARRAY:
		return "town.queue must be a list"
	for plot_id: Variant in town["plots"]:
		if TownData.plot(String(plot_id)) == null:
			return "town has an unknown plot"
		if typeof(town["plots"][plot_id]) != TYPE_STRING or not fits(String(plot_id), String(town["plots"][plot_id])):
			return "town has a building that doesn't fit its plot"
	# Day-1 homes stay until residents can move (M12): nothing may replace or remove them (review #1).
	for id: String in TownData.plot_ids():
		var p: PlotDef = TownData.plot(id)
		if p.start_lived_in and String(town["plots"].get(id, "")) != String(p.start_building):
			return "town is missing a lived-in house"
		if p.start_lived_in and (town["plans"].has(id) or town["works"].has(id)):
			return "town plans over a lived-in house"
	var busy: Dictionary = {} ## worker → true
	for plot_id: Variant in town["plans"]:
		var pl: Variant = town["plans"][plot_id]
		if typeof(pl) != TYPE_DICTIONARY or typeof(pl.get("building")) != TYPE_STRING \
				or typeof(pl.get("crate")) != TYPE_DICTIONARY or typeof(pl.get("helpers")) != TYPE_ARRAY:
			return "town plans must be {building, crate, helpers}"
		if not fits(String(plot_id), String(pl["building"])):
			return "town has a plan that doesn't fit its plot"
		if town["works"].has(plot_id):
			return "a plot can't be planned and under construction at once"
		var cost: Dictionary = TownData.building(String(pl["building"])).cost
		for item: Variant in pl["crate"]:
			if not cost.has(String(item)):
				return "a site crate holds an item its building doesn't need"
			var n: Variant = pl["crate"][item]
			if typeof(n) != TYPE_INT or int(n) < 1 or int(n) > int(cost[String(item)]):
				return "a site crate holds a bad count"
		if not (town["queue"] as Array).has(plot_id) and not (pl["helpers"] as Array).is_empty():
			return "a plan without the word can't hold helpers" # review #4
		var problem: String = _check_helpers(pl["helpers"], TownData.building(String(pl["building"])), busy)
		if problem != "":
			return problem
	for plot_id: Variant in town["queue"]:
		if typeof(plot_id) != TYPE_STRING or not town["plans"].has(plot_id):
			return "town.queue holds a plot without a plan"
		if (town["queue"] as Array).count(plot_id) > 1:
			return "town.queue holds a plot twice"
	for plot_id: Variant in town["works"]:
		var w: Variant = town["works"][plot_id]
		if typeof(w) != TYPE_DICTIONARY or typeof(w.get("building")) != TYPE_STRING \
				or typeof(w.get("progress")) != TYPE_INT or typeof(w.get("builder")) != TYPE_STRING \
				or typeof(w.get("helpers")) != TYPE_ARRAY:
			return "town works must be {building, progress, builder, helpers}"
		if not fits(String(plot_id), String(w["building"])):
			return "town has a build that doesn't fit its plot"
		if town["plots"].has(plot_id):
			return "a plot can't be built and under construction at once"
		var b: BuildingDef = TownData.building(String(w["building"]))
		if int(w["progress"]) < 0 or int(w["progress"]) >= TownData.work_points(b):
			return "town build progress is out of range"
		var builder: WorkerDef = TownData.worker(String(w["builder"]))
		if builder == null or builder.role != &"builder":
			return "town build has no builder"
		if busy.has(String(w["builder"])):
			return "a worker is on two jobs"
		busy[String(w["builder"])] = true
		var problem: String = _check_helpers(w["helpers"], b, busy)
		if problem != "":
			return problem
	var clock: Dictionary = town["clock"]
	if typeof(clock.get("day")) != TYPE_INT or int(clock["day"]) < 1 \
			or typeof(clock.get("slot")) != TYPE_STRING or not StringName(clock["slot"]) in CalendarRules.SLOTS:
		return "town.clock must be {day ≥ 1, slot}"
	var help: Dictionary = town["help"]
	if not help.is_empty():
		if typeof(help.get("plot")) != TYPE_STRING or not town["works"].has(help["plot"]) \
				or typeof(help.get("day")) != TYPE_INT or typeof(help.get("slot")) != TYPE_STRING:
			return "town.help must point at a build in progress"
		# Review #4: only on medium/large builds, only on a work shift that hasn't been credited yet.
		if TownData.helper_cap(TownData.building(String(town["works"][help["plot"]]["building"]))) == 0:
			return "town.help is on a small build"
		var hs: StringName = StringName(help["slot"])
		if not hs in ConstructionRules.WORK_SLOTS or (hs == &"afternoon" and CalendarRules.is_summer(int(help["day"]))):
			return "town.help is not on a work shift"
		if ConstructionRules.pos(int(help["day"]), hs) < ConstructionRules.pos(int(clock["day"]), StringName(clock["slot"])):
			return "town.help is on a shift already counted"
	return ""


static func _check_helpers(helpers: Array, b: BuildingDef, busy: Dictionary) -> String:
	if helpers.size() > TownData.helper_cap(b):
		return "a build has more helpers than allowed"
	for h: Variant in helpers:
		var w: WorkerDef = TownData.worker(String(h)) if typeof(h) == TYPE_STRING else null
		if w == null or w.role != &"helper":
			return "a build has an unknown helper"
		if busy.has(String(h)):
			return "a worker is on two jobs"
		busy[String(h)] = true
	return ""


# --- internals ---------------------------------------------------------------------------------

static func _helping_on(st: Dictionary, worker_id: String) -> String:
	var t: Dictionary = st["town"]
	for plot_id: Variant in t["works"]:
		if worker_id in t["works"][plot_id]["helpers"]:
			return String(t["works"][plot_id]["building"])
	for plot_id: Variant in t["queue"]:
		var pl: Dictionary = t["plans"].get(plot_id, {})
		if not pl.is_empty() and worker_id in pl["helpers"]:
			return String(pl["building"])
	return ""


static func _add(d: Dictionary, id: String, n: int, _cap: bool) -> void:
	if n > 0:
		d[id] = int(d.get(id, 0)) + n


static func _take(d: Dictionary, id: String, n: int) -> void:
	var left: int = int(d.get(id, 0)) - n
	if left > 0:
		d[id] = left
	else:
		d.erase(id)
