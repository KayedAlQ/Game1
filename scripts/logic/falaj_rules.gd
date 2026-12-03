class_name FalajRules
extends RefCounted
## Falaj planning, jobs and finished channel (M11, design/gdd/falaj-routing.md R6–R9, F5–F8). Pure
## over a game state `st`. Finished pieces live in st.town.falaj[district]; a dragged stroke is ONE
## job in the shared construction system (TownRules / ConstructionRules): its plan is
## st.town.plans["falaj:<district>:<n>"] = {falaj: {district, cells, start, up}, crate, helpers},
## dug by Hamdan (role falaj_keeper) like a building by Ustad Juma, with a site crate at its start cell.
##   cells: {cell id → {"k", "o"}} — the pieces the job lays (or changes, for "up" cells)
##   start: cell id of the site crate (the first new cell)
##   up:    [cell id] — finished pieces this job changes (a branch turns one into a split, a gate…)
## Water flows only through FINISHED pieces: a job's pieces join st.town.falaj when it finishes.

const KEY_PREFIX: String = "falaj:"
const PLAIN: String = "s"
const GATE: String = "g"
const CISTERN: String = "c"


static func new_state() -> Dictionary:
	var out: Dictionary = {}
	for d: DistrictDef in TownData.districts():
		out[String(d.id)] = {"pieces": {}, "closed": [], "next": 1}
	return out


static func is_key(key: String) -> bool:
	return key.begins_with(KEY_PREFIX)


static func district_of(key: String) -> String:
	var parts: PackedStringArray = key.split(":")
	return parts[1] if parts.size() == 3 else ""


static func pieces(st: Dictionary, district_id: String) -> Dictionary:
	return st["town"]["falaj"][district_id]["pieces"]


## Wet/dry for the district now (finished pieces only; built water-needing buildings as destinations).
static func solve(st: Dictionary, district_id: String) -> Dictionary:
	var d: DistrictDef = TownData.district(district_id)
	var f: Dictionary = st["town"]["falaj"][district_id]
	return WaterNetwork.solve(d, f["pieces"], f["closed"], destinations(st, d))


## The built buildings that need water, as solver destinations (plot id + its cells).
static func destinations(st: Dictionary, d: DistrictDef) -> Array:
	var out: Array = []
	for p: PlotDef in d.plots:
		var b: String = TownRules.built_on(st, String(p.id))
		var def: BuildingDef = TownData.building(b) if b != "" else null
		if def and def.needs_water:
			out.append({"id": String(p.id), "cells": FalajGrid.plot_cells(d, p)})
	return out


## "3 of 6 places used" for the planner's title (one head in the Well quarter).
static func head_summary(st: Dictionary, district_id: String) -> String:
	var d: DistrictDef = TownData.district(district_id)
	var r: Dictionary = solve(st, district_id)
	var parts: PackedStringArray = []
	for head: Vector2i in d.falaj_heads:
		parts.append("%d of %d" % [int(r["head_count"].get(FalajGrid.cell_id(head), 0)), d.head_capacity])
	var well: String = " · water to the Well" if r["well"] else ""
	return "the falaj head waters %s%s" % [", ".join(parts), well]


## One plain line about a cell for the planner's info box.
static func describe_cell(st: Dictionary, district_id: String, c: Vector2i) -> String:
	var d: DistrictDef = TownData.district(district_id)
	if not FalajGrid.in_grid(d, c):
		return ""
	var id: String = FalajGrid.cell_id(c)
	if FalajGrid.is_head(d, c):
		return "The falaj head: water arrives here from the hills. Start a channel next to it."
	if c == d.well_cell:
		return "The Well. A channel that runs into it sends water to the Well (it takes one of the head's places)."
	var r: Dictionary = solve(st, district_id)
	for p: PlotDef in d.plots:
		if FalajGrid.plot_cells(d, p).has(c):
			var b: String = TownRules.built_on(st, String(p.id))
			if b == "":
				return "An empty plot. Channels run beside plots, not across them."
			var def: BuildingDef = TownData.building(b)
			if not def.needs_water:
				return "%s: doesn't need water." % def.display_name
			if r["served"].has(String(p.id)):
				return "%s: watered." % def.display_name
			if r["full"].has(String(p.id)):
				return "%s: dry — the falaj head is full. Close a gate, or water fewer buildings." % def.display_name
			return "%s: dry. Bring a channel to any side of it." % def.display_name
	var claimed: Dictionary = claimed_cells(st, district_id)
	if claimed.has(id):
		var key: String = claimed[id]
		var t: Dictionary = st["town"]
		if t["works"].has(key):
			var w: Dictionary = t["works"][key]
			return "Being dug: %s — %d of %d work done." % [TownRules.job_name(w), int(w["progress"]), TownRules.job_points(w)]
		var pl: Dictionary = t["plans"][key]
		var days: int = ceili(float(TownRules.job_points(pl)) / 4.0) # Hamdan alone: 2 a shift, 2 shifts a day
		var state: String = ("Waiting: " + TownRules.waiting_reason(st, key)) if key in t["queue"] \
			else ("Crate needs " + TownRules.needed_text(st, key) if not TownRules.crate_full(st, key) else "Crate full: give Hamdan the word")
		return "Planned: %s — %s, %d work (~%d day%s for Hamdan alone). %s." % [TownRules.job_name(pl),
			BuildRules.cost_text(TownRules.job_cost(pl)), TownRules.job_points(pl), days, "" if days == 1 else "s", state]
	var finished: Dictionary = pieces(st, district_id)
	if finished.has(id):
		var kind: String = FalajGrid.kind_of(finished[id])
		var noun: String = {"end": "channel", "straight": "channel", "corner": "channel"}.get(kind, kind)
		var gate: String = (" (closed)" if is_closed(st, district_id, id) else " (open)") if kind == "gate" else ""
		return "Finished %s%s — %s." % [noun, gate, "water runs" if r["wet"].has(id) else "dry"]
	if not FalajGrid.is_routing_cell(d, c):
		return ""
	return "Free ground. Hold the action button and move to lay a channel."


# --- planning -----------------------------------------------------------------------------------

## Turns a dragged path into a job plan (free). {reason, key}. The path may start or end at the
## falaj head, the Well, or a finished/planned channel (which then gets the new opening: a split);
## every other cell must be a free routing cell. No 4-way junction from a drag (that's a cistern).
static func plan_stroke(st: Dictionary, district_id: String, path: Array[Vector2i]) -> Dictionary:
	var d: DistrictDef = TownData.district(district_id)
	if d == null:
		return {"reason": "There's no such quarter.", "key": ""}
	var problem: String = _path_problem(path)
	if problem != "":
		return {"reason": problem, "key": ""}
	var finished: Dictionary = pieces(st, district_id)
	var claimed: Dictionary = claimed_cells(st, district_id)
	var cells: Dictionary = {}
	var up: Array = []
	var joins: Dictionary = {} ## planned cell of another unstarted job → bit to add
	var start: String = ""
	for n in path.size():
		var c: Vector2i = path[n]
		var id: String = FalajGrid.cell_id(c)
		var bits: int = 0
		if n > 0:
			bits |= FalajGrid.dir_bit(c, path[n - 1])
		if n < path.size() - 1:
			bits |= FalajGrid.dir_bit(c, path[n + 1])
		var is_end: bool = n == 0 or n == path.size() - 1
		if c == d.well_cell or FalajGrid.is_head(d, c):
			if not is_end:
				return {"reason": "A channel can start or end at the falaj head or the Well, not run through it.", "key": ""}
			continue # fixed ends: no piece
		if finished.has(id):
			if not is_end:
				return {"reason": "That crosses a finished channel. Start or end a branch on it instead.", "key": ""}
			var old: Dictionary = finished[id]
			if String(old["k"]) == GATE:
				return {"reason": "A channel can't branch from a gate.", "key": ""}
			if claimed.has(id):
				return {"reason": "That piece is already being changed.", "key": ""}
			var mask: int = int(old["o"]) | bits
			if String(old["k"]) != CISTERN and FalajGrid.bit_count(mask) > 3:
				return {"reason": "Four channels can only meet at a cistern.", "key": ""}
			if mask != int(old["o"]):
				cells[id] = {"k": String(old["k"]), "o": mask}
				up.append(id)
			continue
		if claimed.has(id):
			var owner: String = String(claimed[id])
			if not is_end:
				return {"reason": "Another channel is planned there.", "key": ""}
			if st["town"]["works"].has(owner):
				return {"reason": "That channel is being dug. Branch from it once it's finished.", "key": ""}
			var other: Dictionary = st["town"]["plans"][owner]["falaj"]["cells"][id]
			var m2: int = int(other["o"]) | bits
			if String(other["k"]) == GATE:
				return {"reason": "A channel can't branch from a gate.", "key": ""}
			if String(other["k"]) != CISTERN and FalajGrid.bit_count(m2) > 3:
				return {"reason": "Four channels can only meet at a cistern.", "key": ""}
			joins[id] = [owner, m2]
			continue
		if not FalajGrid.is_routing_cell(d, c):
			return {"reason": "Channels run between the plots, not across them.", "key": ""}
		if bits == 0:
			return {"reason": "Drag along at least two cells.", "key": ""}
		cells[id] = {"k": PLAIN, "o": bits}
		if start == "":
			start = id
	if start == "":
		return {"reason": "Drag across at least one free cell.", "key": ""}
	var f: Dictionary = st["town"]["falaj"][district_id]
	var key: String = "%s%s:%d" % [KEY_PREFIX, district_id, int(f["next"])]
	f["next"] = int(f["next"]) + 1
	var joined: Array = []
	for id: String in joins:
		var owner: String = joins[id][0]
		var cell_ref: Dictionary = st["town"]["plans"][owner]["falaj"]["cells"][id]
		joined.append([owner, id, int(cell_ref["o"])])
		cell_ref["o"] = joins[id][1]
		_trim_crate(st, owner)
	st["town"]["plans"][key] = {"falaj": {"district": district_id, "cells": cells, "start": start, "up": up},
		"crate": {}, "helpers": []}
	return {"reason": "", "key": key, "joined": joined}


## Undoes the branch openings a stroke added to other planned (unstarted) channels: [[owner, cell, old]].
static func unjoin(st: Dictionary, joined: Array) -> void:
	for j: Array in joined:
		var pl: Dictionary = st["town"]["plans"].get(String(j[0]), {})
		if pl.has("falaj") and (pl["falaj"]["cells"] as Dictionary).has(String(j[1])):
			pl["falaj"]["cells"][String(j[1])]["o"] = int(j[2])


## Changes a cell of a job that hasn't started: "s" plain, "g" gate (straight runs only), "c" cistern.
static func set_kind(st: Dictionary, key: String, cell: String, k: String) -> String:
	var pl: Dictionary = st["town"]["plans"].get(key, {})
	if pl.is_empty() or not pl.has("falaj"):
		return "That channel isn't planned."
	if st["town"]["works"].has(key):
		return "It's being dug."
	var cells: Dictionary = pl["falaj"]["cells"]
	if not cells.has(cell):
		return "That cell isn't part of this channel."
	if not k in [PLAIN, GATE, CISTERN]:
		return "Unknown piece."
	if k == GATE and FalajGrid.kind_of({"k": PLAIN, "o": int(cells[cell]["o"])}) != "straight":
		return "A gate goes on a straight run."
	cells[cell]["k"] = k
	_trim_crate(st, key)
	return ""


## A gate or cistern on a FINISHED cell = a small job of its own (Kayed 2026-12-03, Q36).
static func plan_change(st: Dictionary, district_id: String, cell: String, k: String) -> Dictionary:
	var finished: Dictionary = pieces(st, district_id)
	if not finished.has(cell):
		return {"reason": "There's no channel there.", "key": ""}
	if claimed_cells(st, district_id).has(cell):
		return {"reason": "That piece is already being changed.", "key": ""}
	var old: Dictionary = finished[cell]
	if String(old["k"]) == k:
		return {"reason": "It already is one.", "key": ""}
	if k == GATE and FalajGrid.kind_of({"k": PLAIN, "o": int(old["o"])}) != "straight":
		return {"reason": "A gate goes on a straight run.", "key": ""}
	var f: Dictionary = st["town"]["falaj"][district_id]
	var key: String = "%s%s:%d" % [KEY_PREFIX, district_id, int(f["next"])]
	f["next"] = int(f["next"]) + 1
	st["town"]["plans"][key] = {"falaj": {"district": district_id, "cells": {cell: {"k": k, "o": int(old["o"])}},
		"start": cell, "up": [cell]}, "crate": {}, "helpers": []}
	return {"reason": "", "key": key}


## Rubs planned cells out of their (unstarted) jobs — M11 playtest, Kayed: "I can't remove a planned
## piece if I change my mind". Neighbours lose the opening toward an erased cell; a plan cut in the
## middle splits into two (the part with the crate keeps the job; the other starts with an empty crate);
## an emptied plan is cancelled (crate back in full); a crate keeps only what its new cost needs (the rest
## to the storeroom). Dug or finished channel is never erased here (removing finished channel refunds
## half: remove_stretch). "" or why nothing was erased.
static func erase_planned(st: Dictionary, district_id: String, cell_ids: Array) -> String:
	var claimed: Dictionary = claimed_cells(st, district_id)
	var by_job: Dictionary = {} ## key → [cell ids]
	var reason: String = ""
	for v: Variant in cell_ids:
		var id: String = String(v)
		if not claimed.has(id):
			if pieces(st, district_id).has(id):
				reason = "That channel is dug. Remove it with [B] (half back)."
			continue
		var key: String = claimed[id]
		if st["town"]["works"].has(key):
			reason = "That channel is being dug. Stop it with [B] (half back)."
			continue
		if not by_job.has(key):
			by_job[key] = []
		by_job[key].append(id)
	if by_job.is_empty():
		return reason if reason != "" else "Nothing planned there."
	var touched: Dictionary = {}
	for key: String in by_job:
		var cells: Dictionary = st["town"]["plans"][key]["falaj"]["cells"]
		for id: String in by_job[key]:
			var c: Vector2i = FalajGrid.parse(id)
			cells.erase(id)
			(st["town"]["plans"][key]["falaj"]["up"] as Array).erase(id)
			touched[key] = true
			# Every planned neighbour (this job's or a branch's) closes its opening toward the erased cell.
			for bit: int in FalajGrid.DIRS:
				var nid: String = FalajGrid.cell_id(c + FalajGrid.DIRS[bit])
				var owner: String = String(claimed.get(nid, ""))
				if owner == "" or st["town"]["works"].has(owner) or not st["town"]["plans"].has(owner):
					continue
				var ncells: Dictionary = st["town"]["plans"][owner]["falaj"]["cells"]
				if ncells.has(nid):
					ncells[nid]["o"] = int(ncells[nid]["o"]) & ~FalajGrid.opposite(bit)
					touched[owner] = true
	for key: String in touched:
		if st["town"]["plans"].has(key):
			_normalize(st, district_id, key)
	return ""


## After an edit: drops changes that no longer change anything and cells with no openings, cancels an
## empty plan, and splits a plan that fell apart into connected parts.
static func _normalize(st: Dictionary, district_id: String, key: String) -> void:
	var job: Dictionary = st["town"]["plans"][key]["falaj"]
	var cells: Dictionary = job["cells"]
	var up: Array = job["up"]
	var finished: Dictionary = pieces(st, district_id)
	for id: Variant in up.duplicate():
		var f: Dictionary = finished.get(String(id), {})
		if not cells.has(id) or f.is_empty() or (int(cells[id]["o"]) == int(f["o"]) and String(cells[id]["k"]) == String(f["k"])):
			cells.erase(id)
			up.erase(id)
	for id: Variant in cells.keys():
		if not id in up and int(cells[id]["o"]) == 0:
			cells.erase(id)
		elif String(cells[id]["k"]) == GATE and FalajGrid.kind_of({"k": PLAIN, "o": int(cells[id]["o"])}) != "straight":
			cells[id]["k"] = PLAIN # a gate whose run was cut is plain channel again
	if cells.is_empty():
		TownRules.cancel_plan(st, key)
		return
	# Connected parts (through openings that face each other).
	var parts: Array = []
	var seen: Dictionary = {}
	var ids: Array = cells.keys()
	ids.sort()
	for start_id: Variant in ids:
		if seen.has(start_id):
			continue
		var part: Array = [String(start_id)]
		seen[start_id] = true
		var queue: Array = [String(start_id)]
		while not queue.is_empty():
			var id: String = queue.pop_front()
			var c: Vector2i = FalajGrid.parse(id)
			for bit: int in FalajGrid.DIRS:
				if not FalajGrid.openings(cells[id]) & bit:
					continue
				var nid: String = FalajGrid.cell_id(c + FalajGrid.DIRS[bit])
				if cells.has(nid) and not seen.has(nid) and FalajGrid.openings(cells[nid]) & FalajGrid.opposite(bit):
					seen[nid] = true
					part.append(nid)
					queue.append(nid)
		parts.append(part)
	var keep: int = 0
	for n in parts.size():
		if String(job["start"]) in parts[n]:
			keep = n
	for n in parts.size():
		if n == keep:
			continue
		var new_cells: Dictionary = {}
		var new_up: Array = []
		for id: String in parts[n]:
			new_cells[id] = cells[id]
			if id in up:
				new_up.append(id)
			cells.erase(id)
			up.erase(id)
		var f: Dictionary = st["town"]["falaj"][district_id]
		var nkey: String = "%s%s:%d" % [KEY_PREFIX, district_id, int(f["next"])]
		f["next"] = int(f["next"]) + 1
		st["town"]["plans"][nkey] = {"falaj": {"district": district_id, "cells": new_cells,
			"start": _first_start(new_cells, new_up), "up": new_up}, "crate": {}, "helpers": []}
	if not cells.has(String(job["start"])):
		job["start"] = _first_start(cells, up)
	_trim_crate(st, key)


static func _first_start(cells: Dictionary, up: Array) -> String:
	var ids: Array = cells.keys()
	ids.sort()
	for id: Variant in ids:
		if not id in up:
			return String(id)
	return String(ids[0])


## Every cell some plan or dig of this district claims: {cell id → job key}.
static func claimed_cells(st: Dictionary, district_id: String) -> Dictionary:
	var out: Dictionary = {}
	for src: String in ["plans", "works"]:
		var table: Dictionary = st["town"][src]
		for key: Variant in table:
			var job: Dictionary = table[key]
			if job.has("falaj") and String(job["falaj"]["district"]) == district_id:
				for id: Variant in job["falaj"]["cells"]:
					out[String(id)] = String(key)
	return out


# --- cost and size (F5, F7) ------------------------------------------------------------------------

## A falaj job's materials: plain new cells pay per `cells_per_cost` (rounded up); splits, gates and
## cisterns pay each; an extended dead end costs nothing extra.
static func cost(job: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var plain_new: int = 0
	for id: Variant in job["cells"]:
		var kind: String = _cost_kind(job, String(id))
		if kind == "plain":
			plain_new += 1
		elif kind != "":
			_add_all(out, TownData.piece(kind).cost, 1)
	var plain: ChannelPieceDef = TownData.piece("plain")
	if plain_new > 0:
		_add_all(out, plain.cost, ceili(float(plain_new) / float(plain.cells_per_cost)))
	return out


## Work points (F5): the sum over the job's cells of their kind's points.
static func points(job: Dictionary) -> int:
	var total: int = 0
	for id: Variant in job["cells"]:
		var kind: String = _cost_kind(job, String(id))
		if kind != "":
			total += TownData.piece(kind).work_points
	return maxi(total, 1)


static func name_of(job: Dictionary) -> String:
	var n: int = (job["cells"] as Dictionary).size()
	for id: Variant in job["cells"]:
		var k: String = String(job["cells"][id]["k"])
		if n == 1 and k == GATE:
			return "sluice gate"
		if n == 1 and k == CISTERN:
			return "cistern"
	return "channel (%d cell%s)" % [n, "" if n == 1 else "s"]


## What a cell of a job costs as: "plain" | "split" | "gate" | "cistern", or "" (an up cell that only
## extends a straight/end: nothing new to build).
static func _cost_kind(job: Dictionary, id: String) -> String:
	var piece: Dictionary = job["cells"][id]
	var kind: String = FalajGrid.kind_of(piece)
	var name: String = {"straight": "plain", "corner": "plain", "end": "plain"}.get(kind, kind)
	if id in job.get("up", []) and name == "plain":
		return ""
	return name


# --- finished channel -------------------------------------------------------------------------------

## The job's pieces become real channel (its up cells replace the old pieces).
static func finish(st: Dictionary, job: Dictionary) -> void:
	var finished: Dictionary = pieces(st, String(job["district"]))
	for id: Variant in job["cells"]:
		finished[String(id)] = (job["cells"][id] as Dictionary).duplicate()


## "" if the job may still start: its new cells are free routing cells, its up cells still exist.
static func start_problem(st: Dictionary, job: Dictionary) -> String:
	var d: DistrictDef = TownData.district(String(job["district"]))
	if d == null:
		return "There's no such quarter."
	var finished: Dictionary = pieces(st, String(job["district"]))
	for id: Variant in job["cells"]:
		var c: Vector2i = FalajGrid.parse(String(id))
		if String(id) in job.get("up", []):
			if not finished.has(String(id)):
				return "The channel it changes is gone."
		elif finished.has(String(id)) or not FalajGrid.is_routing_cell(d, c):
			return "Something is in the way."
	return ""


## Opens or closes a finished gate (free, at once).
static func toggle_gate(st: Dictionary, district_id: String, cell: String) -> String:
	var finished: Dictionary = pieces(st, district_id)
	if not finished.has(cell) or String(finished[cell]["k"]) != GATE:
		return "There's no gate there."
	var closed: Array = st["town"]["falaj"][district_id]["closed"]
	if cell in closed:
		closed.erase(cell)
	else:
		closed.append(cell)
	return ""


static func is_closed(st: Dictionary, district_id: String, cell: String) -> bool:
	return cell in st["town"]["falaj"][district_id]["closed"]


## Removes the run of channel through `cell` up to (not including) the nearest junctions, gates,
## cisterns or ends; instant, half of its cost to the storeroom (F8). {reason, refund, cells}.
static func remove_stretch(st: Dictionary, district_id: String, cell: String) -> Dictionary:
	var finished: Dictionary = pieces(st, district_id)
	if not finished.has(cell):
		return {"reason": "There's no channel there.", "refund": {}, "cells": []}
	if claimed_cells(st, district_id).has(cell):
		return {"reason": "A planned change uses that piece. Cancel it first.", "refund": {}, "cells": []}
	var run: Array = _stretch(finished, cell)
	var claimed: Dictionary = claimed_cells(st, district_id)
	for id: String in run:
		if claimed.has(id):
			return {"reason": "A planned change uses part of that channel. Cancel it first.", "refund": {}, "cells": []}
	var job: Dictionary = {"cells": {}, "up": []}
	for id: String in run:
		job["cells"][id] = finished[id]
	var refund: Dictionary = TownRules.half(cost(job))
	for id: String in run:
		finished.erase(id)
		st["town"]["falaj"][district_id]["closed"].erase(id)
	for item: String in refund:
		st["storage"][item] = int(st["storage"].get(item, 0)) + int(refund[item])
	return {"reason": "", "refund": refund, "cells": run}


## A single junction/gate/cistern is its own stretch; a plain piece takes its plain neighbours along.
static func _stretch(finished: Dictionary, cell: String) -> Array:
	var start: Dictionary = finished[cell]
	if FalajGrid.kind_of(start) in ["split", "gate", "cistern"]:
		return [cell]
	var out: Array = [cell]
	var queue: Array = [cell]
	while not queue.is_empty():
		var id: String = queue.pop_front()
		var c: Vector2i = FalajGrid.parse(id)
		var o: int = FalajGrid.openings(finished[id])
		for bit: int in FalajGrid.DIRS:
			if not o & bit:
				continue
			var nid: String = FalajGrid.cell_id(c + FalajGrid.DIRS[bit])
			if out.has(nid) or not finished.has(nid):
				continue
			if not (FalajGrid.openings(finished[nid]) & FalajGrid.opposite(bit)):
				continue
			if FalajGrid.kind_of(finished[nid]) in ["split", "gate", "cistern"]:
				continue
			out.append(nid)
			queue.append(nid)
	return out


# --- validation (save v12) ---------------------------------------------------------------------------

## "" if the falaj state and every falaj job in plans/works are valid. Saved data is untrusted.
static func validate(town: Dictionary) -> String:
	if typeof(town.get("falaj")) != TYPE_DICTIONARY:
		return "town.falaj must be an object"
	var falaj: Dictionary = town["falaj"]
	for d: DistrictDef in TownData.districts():
		var f: Variant = falaj.get(String(d.id))
		if typeof(f) != TYPE_DICTIONARY or typeof(f.get("pieces")) != TYPE_DICTIONARY \
				or typeof(f.get("closed")) != TYPE_ARRAY or typeof(f.get("next")) != TYPE_INT or int(f["next"]) < 1:
			return "town.falaj needs {pieces, closed, next} for every quarter"
		for id: Variant in f["pieces"]:
			var problem: String = _piece_problem(d, String(id), f["pieces"][id])
			if problem != "":
				return problem
		for id: Variant in f["closed"]:
			if typeof(id) != TYPE_STRING or not f["pieces"].has(id) or String(f["pieces"][id]["k"]) != GATE:
				return "town.falaj closes something that isn't a gate"
	for key: Variant in falaj:
		if TownData.district(String(key)) == null:
			return "town.falaj has an unknown quarter"
	var seen: Dictionary = {}
	for src: String in ["plans", "works"]:
		for key: Variant in town[src]:
			if not is_key(String(key)):
				continue
			var job: Variant = town[src][key].get("falaj")
			if typeof(job) != TYPE_DICTIONARY:
				return "a falaj job has no channel"
			var problem: String = _job_problem(town, String(key), job, seen)
			if problem != "":
				return problem
	return ""


static func _piece_problem(d: DistrictDef, id: String, piece: Variant) -> String:
	var c: Vector2i = FalajGrid.parse(id)
	if c == FalajGrid.NONE or not FalajGrid.is_routing_cell(d, c):
		return "a falaj piece is off the routing grid"
	if typeof(piece) != TYPE_DICTIONARY or typeof(piece.get("k")) != TYPE_STRING or typeof(piece.get("o")) != TYPE_INT:
		return "a falaj piece must be {k, o}"
	var o: int = int(piece["o"])
	if not String(piece["k"]) in [PLAIN, GATE, CISTERN] or o < 1 or o > 15:
		return "a falaj piece has a bad kind or openings"
	if String(piece["k"]) == PLAIN and FalajGrid.bit_count(o) > 3:
		return "a falaj piece has four openings without a cistern"
	if String(piece["k"]) == GATE and FalajGrid.kind_of({"k": PLAIN, "o": o}) != "straight":
		return "a gate must sit on a straight run"
	return ""


static func _job_problem(town: Dictionary, key: String, job: Dictionary, seen: Dictionary) -> String:
	var district_id: String = String(job.get("district", ""))
	var d: DistrictDef = TownData.district(district_id)
	if d == null or district_of(key) != district_id:
		return "a falaj job names an unknown quarter"
	if typeof(job.get("cells")) != TYPE_DICTIONARY or (job["cells"] as Dictionary).is_empty() \
			or typeof(job.get("start")) != TYPE_STRING or typeof(job.get("up")) != TYPE_ARRAY:
		return "a falaj job must be {district, cells, start, up}"
	if not (job["cells"] as Dictionary).has(job["start"]):
		return "a falaj job's crate isn't on its channel"
	var finished: Dictionary = town["falaj"][district_id]["pieces"]
	for id: Variant in job["cells"]:
		var problem: String = _piece_problem(d, String(id), job["cells"][id])
		if problem != "":
			return problem
		if seen.has(String(id)):
			return "two falaj jobs claim one cell"
		seen[String(id)] = true
		var is_up: bool = String(id) in job["up"]
		if is_up != finished.has(String(id)):
			return "a falaj job and a finished piece share a cell"
	for id: Variant in job["up"]:
		if not (job["cells"] as Dictionary).has(id):
			return "a falaj job changes a cell it doesn't hold"
	return ""


# --- internals -------------------------------------------------------------------------------------------

static func _path_problem(path: Array[Vector2i]) -> String:
	if path.is_empty():
		return "Drag across at least one free cell."
	var seen: Dictionary = {}
	for n in path.size():
		if seen.has(path[n]):
			return "A channel can't cross itself."
		seen[path[n]] = true
		if n > 0 and FalajGrid.dir_bit(path[n - 1], path[n]) == 0:
			return "Channels run cell by cell, not diagonally."
	return ""


## A plan's crate never holds more than its (changed) cost: the excess goes to the storeroom.
static func _trim_crate(st: Dictionary, key: String) -> void:
	var pl: Dictionary = st["town"]["plans"][key]
	var c: Dictionary = cost(pl["falaj"])
	var crate: Dictionary = pl["crate"]
	for item: Variant in crate.keys():
		var keep: int = mini(int(crate[item]), int(c.get(String(item), 0)))
		var extra: int = int(crate[item]) - keep
		if extra > 0:
			st["storage"][String(item)] = int(st["storage"].get(String(item), 0)) + extra
		if keep > 0:
			crate[item] = keep
		else:
			crate.erase(item)


static func _add_all(into: Dictionary, items: Dictionary, times: int) -> void:
	for item: Variant in items:
		into[String(item)] = int(into.get(String(item), 0)) + int(items[item]) * times
