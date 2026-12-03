class_name WaterNetwork
extends RefCounted
## The falaj water solver (M11, design/gdd/falaj-routing.md R3–R5, F1–F4). Pure: same input, same
## result; never mutates its input. Buildings are simply wet or dry (Kayed 2026-12-03: no amounts).
##
## solve(district, pieces, closed, destinations):
##   pieces:       {cell id → {"k", "o"}} — FINISHED pieces only (planned/digging carry no water)
##   closed:       [cell id] of closed gates
##   destinations: [{id, cells: [Vector2i]}] — built water-needing buildings and their plot cells
## Water spreads from each falaj head through connected pieces (both sides open toward each other);
## a closed gate is wet but passes nothing. A destination is reached by a wet piece orthogonally next
## to one of its cells, or by a wet cistern within CISTERN_REACH. Each head serves at most
## head_capacity destinations, nearest along the channel first (the Well too); the rest are "full".

const CISTERN_REACH: int = 2 ## Kayed 2026-12-03: a cistern waters plots within 2 cells
const WELL_ID: String = "__well__"


static func solve(d: DistrictDef, pieces: Dictionary, closed: Array, destinations: Array) -> Dictionary:
	var closed_set: Dictionary = {}
	for id: Variant in closed:
		closed_set[String(id)] = true
	# F1: one breadth-first walk per head; distances per head.
	var wet: Dictionary = {}
	var dist: Dictionary = {} ## head id → {cell id → steps}
	for head: Vector2i in d.falaj_heads:
		var hd: Dictionary = _walk(d, head, pieces, closed_set)
		dist[FalajGrid.cell_id(head)] = hd
		for id: String in hd:
			wet[id] = true
	# Who reaches what, and how near (per head).
	var reach: Dictionary = {} ## destination id → {head id → steps}
	for dest: Dictionary in destinations:
		var r: Dictionary = _reach_of(dest["cells"], pieces, dist)
		if not r.is_empty():
			reach[String(dest["id"])] = r
	var well_r: Dictionary = _reach_well(d, pieces, dist)
	if not well_r.is_empty():
		reach[WELL_ID] = well_r
	# F2b: nearest first, plot ids before the Well on a tie; each to its nearest head with room.
	var order: Array = reach.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool:
		var da: int = _nearest(reach[a])
		var db: int = _nearest(reach[b])
		if da != db:
			return da < db
		if (a == WELL_ID) != (b == WELL_ID):
			return b == WELL_ID
		return String(a) < String(b))
	var count: Dictionary = {}
	for head: Vector2i in d.falaj_heads:
		count[FalajGrid.cell_id(head)] = 0
	var served: Dictionary = {}
	var full: Dictionary = {}
	for dest_id: Variant in order:
		var heads: Array = (reach[dest_id] as Dictionary).keys()
		heads.sort_custom(func(a: Variant, b: Variant) -> bool:
			var x: int = int(reach[dest_id][a])
			var y: int = int(reach[dest_id][b])
			return x < y or (x == y and String(a) < String(b)))
		var given: bool = false
		for h: Variant in heads:
			if int(count[h]) < d.head_capacity:
				count[h] = int(count[h]) + 1
				given = true
				break
		if given:
			served[dest_id] = true
		else:
			full[dest_id] = true
	var reached: Dictionary = {}
	for id: Variant in reach:
		reached[id] = true
	var needs: int = destinations.size()
	var wet_count: int = 0
	for dest: Dictionary in destinations:
		if served.has(String(dest["id"])):
			wet_count += 1
	var well: bool = served.has(WELL_ID)
	served.erase(WELL_ID)
	reached.erase(WELL_ID)
	var well_full: bool = full.has(WELL_ID)
	full.erase(WELL_ID)
	return {
		"wet": wet, "served": served, "reached": reached, "full": full, "head_count": count,
		"well": well, "well_full": well_full,
		"coverage": float(wet_count) / float(needs) if needs > 0 else 0.0, "has_needs": needs > 0,
	}


## {cell id → steps} for every wet piece reachable from `head` (the head itself isn't a piece).
static func _walk(d: DistrictDef, head: Vector2i, pieces: Dictionary, closed: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var queue: Array = []
	for bit: int in FalajGrid.DIRS:
		var c: Vector2i = head + FalajGrid.DIRS[bit]
		var id: String = FalajGrid.cell_id(c)
		if pieces.has(id) and FalajGrid.openings(pieces[id]) & FalajGrid.opposite(bit) and not out.has(id):
			out[id] = 1
			queue.append(c)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var id: String = FalajGrid.cell_id(c)
		if closed.has(id) and String(pieces[id]["k"]) == "g":
			continue # a closed gate holds the water: wet itself, nothing beyond
		var o: int = FalajGrid.openings(pieces[id])
		for bit: int in FalajGrid.DIRS:
			if not o & bit:
				continue
			var n: Vector2i = c + FalajGrid.DIRS[bit]
			var nid: String = FalajGrid.cell_id(n)
			if out.has(nid) or not pieces.has(nid) or not (FalajGrid.openings(pieces[nid]) & FalajGrid.opposite(bit)):
				continue
			if not FalajGrid.in_grid(d, n):
				continue
			out[nid] = int(out[id]) + 1
			queue.append(n)
	return out


## {head id → nearest steps} over the wet pieces that reach these plot cells.
static func _reach_of(cells: Array, pieces: Dictionary, dist: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for h: String in dist:
		var hd: Dictionary = dist[h]
		var best: int = -1
		for id: String in hd:
			var c: Vector2i = FalajGrid.parse(id)
			var cistern: bool = String(pieces[id]["k"]) == "c"
			for pc: Vector2i in cells:
				var m: int = absi(pc.x - c.x) + absi(pc.y - c.y)
				if m == 1 or (cistern and m <= CISTERN_REACH):
					if best < 0 or int(hd[id]) < best:
						best = int(hd[id])
					break
		if best >= 0:
			out[h] = best
	return out


## The Well is reached by a wet piece next to it that opens into it.
static func _reach_well(d: DistrictDef, pieces: Dictionary, dist: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for h: String in dist:
		var hd: Dictionary = dist[h]
		for bit: int in FalajGrid.DIRS:
			var c: Vector2i = d.well_cell + FalajGrid.DIRS[bit]
			var id: String = FalajGrid.cell_id(c)
			if hd.has(id) and FalajGrid.openings(pieces[id]) & FalajGrid.opposite(bit):
				if not out.has(h) or int(hd[id]) < int(out[h]):
					out[h] = int(hd[id])
	return out


static func _nearest(per_head: Dictionary) -> int:
	var best: int = 1 << 30
	for h: Variant in per_head:
		best = mini(best, int(per_head[h]))
	return best
