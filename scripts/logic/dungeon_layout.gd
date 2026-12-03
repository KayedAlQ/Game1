class_name DungeonLayout
extends RefCounted
## A dungeon section as data on a 2 m grid (M08). Pure: the kit builds geometry from it, and
## tests walk it (path_length) to prove shortcuts really shorten the way back.
##
## Cell (cx, cz) covers x∈[2cx, 2cx+2], z∈[2cz, 2cz+2] metres. Anything not added is solid rock.
## Kinds: FLOOR (height h) · PIT (falls away) · STAIR (rises along `dir` from `lo` to `hi`).
## Buildable overlays (by build id): BRIDGE cells over a pit (walkable at h once built), RUBBLE on
## a floor (blocks until braced), LADDER edges between a low and a high cell (climbable once built).
## RAIL edges: a low wall on a ledge (looks + collision only; never a path).
## Movement between neighbours needs matching heights at the shared edge (±0.3 m); stairs only
## connect along their axis. Drops are not paths (rails or cliffs prevent soft-locks).

enum Kind { FLOOR, PIT, STAIR }

const CELL: float = 2.0
const STEP_TOLERANCE: float = 0.3
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var cells: Dictionary = {} ## Vector2i → {kind, h, lo, hi, dir}
var bridges: Dictionary = {} ## Vector2i → {id, h}
var rubble: Dictionary = {} ## Vector2i → id
var ladders: Array[Dictionary] = [] ## {id, bottom: Vector2i, top: Vector2i}
var rails: Array[Dictionary] = [] ## {cell: Vector2i, side: Vector2i}


static func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))


static func center_of(c: Vector2i, h: float = 0.0) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, h, (c.y + 0.5) * CELL)


## Cells covered by a metre rectangle [x0, x1) × [z0, z1) (corners must sit on the 2 m grid).
static func cells_in(x0: float, z0: float, x1: float, z1: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var a: Vector2i = cell_of(x0, z0)
	var b: Vector2i = cell_of(x1 - 0.001, z1 - 0.001)
	for cz in range(a.y, b.y + 1):
		for cx in range(a.x, b.x + 1):
			out.append(Vector2i(cx, cz))
	return out


func add_floor(x0: float, z0: float, x1: float, z1: float, h: float) -> void:
	for c in cells_in(x0, z0, x1, z1):
		cells[c] = {"kind": Kind.FLOOR, "h": h}


func add_pit(x0: float, z0: float, x1: float, z1: float) -> void:
	for c in cells_in(x0, z0, x1, z1):
		cells[c] = {"kind": Kind.PIT, "h": -INF}


## A flight of stairs rising along `dir` (a unit grid step) from `from_h` to `to_h`, spread evenly
## over the rectangle's cells along that axis.
func add_stair(x0: float, z0: float, x1: float, z1: float, from_h: float, to_h: float, dir: Vector2i) -> void:
	var cs: Array[Vector2i] = cells_in(x0, z0, x1, z1)
	var along: Array[int] = []
	for c in cs:
		var k: int = c.x * dir.x + c.y * dir.y
		if not along.has(k):
			along.append(k)
	along.sort()
	var n: int = along.size()
	for c in cs:
		var i: int = along.find(c.x * dir.x + c.y * dir.y)
		var lo: float = lerpf(from_h, to_h, float(i) / n)
		var hi: float = lerpf(from_h, to_h, float(i + 1) / n)
		cells[c] = {"kind": Kind.STAIR, "h": (lo + hi) * 0.5, "lo": lo, "hi": hi, "dir": dir}


func add_bridge(id: StringName, x0: float, z0: float, x1: float, z1: float, h: float) -> void:
	for c in cells_in(x0, z0, x1, z1):
		bridges[c] = {"id": id, "h": h}


func add_rubble(id: StringName, x0: float, z0: float, x1: float, z1: float) -> void:
	for c in cells_in(x0, z0, x1, z1):
		rubble[c] = id


func add_ladder(id: StringName, bottom: Vector2i, top: Vector2i) -> void:
	ladders.append({"id": id, "bottom": bottom, "top": top})


## A low wall on the `side` edge of every cell in the rectangle.
func add_rail(x0: float, z0: float, x1: float, z1: float, side: Vector2i) -> void:
	for c in cells_in(x0, z0, x1, z1):
		rails.append({"cell": c, "side": side})


func kind(c: Vector2i) -> int:
	return int(cells[c]["kind"]) if cells.has(c) else -1


## Can Humaid stand here, given what is built ({build id → true})?
func walkable(c: Vector2i, built: Dictionary) -> bool:
	if bridges.has(c) and built.get(bridges[c]["id"], false):
		return true
	if not cells.has(c) or kind(c) == Kind.PIT:
		return false
	if rubble.has(c) and not built.get(rubble[c], false):
		return false
	return true


## Height of cell `c` at its edge facing `side`, or NAN if it can't be entered/left that way.
func edge_height(c: Vector2i, side: Vector2i, built: Dictionary) -> float:
	if bridges.has(c) and built.get(bridges[c]["id"], false):
		return float(bridges[c]["h"])
	var cell: Dictionary = cells[c]
	if int(cell["kind"]) == Kind.STAIR:
		var dir: Vector2i = cell["dir"]
		if side == dir:
			return float(cell["hi"])
		if side == -dir:
			return float(cell["lo"])
		return NAN # no stepping off the side of a flight
	return float(cell["h"])


func neighbors(c: Vector2i, built: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not walkable(c, built):
		return out
	for d in DIRS:
		var n: Vector2i = c + d
		if not walkable(n, built):
			continue
		var a: float = edge_height(c, d, built)
		var b: float = edge_height(n, -d, built)
		if is_nan(a) or is_nan(b):
			continue
		if absf(a - b) <= STEP_TOLERANCE:
			out.append(n)
	for l in ladders:
		if not built.get(l["id"], false):
			continue
		if c == l["bottom"]:
			out.append(l["top"])
		elif c == l["top"]:
			out.append(l["bottom"])
	return out


## Fewest cell steps from `from` to `to` (breadth-first), or -1 if unreachable.
func path_length(from: Vector2i, to: Vector2i, built: Dictionary = {}) -> int:
	if not walkable(from, built) or not walkable(to, built):
		return -1
	var dist: Dictionary = {from: 0}
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		if c == to:
			return int(dist[c])
		for n in neighbors(c, built):
			if not dist.has(n):
				dist[n] = int(dist[c]) + 1
				queue.append(n)
	return -1


## Bounding box of every cell (and bridge) in grid coordinates: Rect2i.
func bounds() -> Rect2i:
	var r := Rect2i()
	var first: bool = true
	for c: Vector2i in cells.keys() + bridges.keys():
		if first:
			r = Rect2i(c, Vector2i.ONE)
			first = false
		else:
			r = r.expand(c).expand(c + Vector2i.ONE)
	return r


# --- free building (M08 playtest: "build and place things any valid place") -------------------
## Placement ids are stored as text in WorldState.built and say exactly what stands where:
##   "ladder@bx,bz>tx,tz"  — a ladder from bottom cell b up to top cell t (neighbours, 1.5–5 m up);
##                           a rail on that edge is opened by the ladder;
##   "bridge@fx,fz>tx,tz"  — a deck between the FLOOR cells f and t at either end of a straight gap
##                           of 1–MAX_BRIDGE pit cells (both ends level; f before t in grid order);
##   "<room>@cx,cz>dx,dz"  — a built room's door in the rock wall on side d of floor cell c, where
##                           <room> is one of ROOM_KINDS ("door" = the safe room, kept for old saves).
## Saved ids are UNTRUSTED (M08 review #1): every one is canonicalised and validated against this
## layout and what is already placed before anything is rebuilt; invalid ones are dropped.

## Rooms built through a wall door (M08 playtest 2): safe room, monster pit, shelter, coffee house,
## storeroom. One wall takes one door; one room of each kind per area.
const ROOM_KINDS: Array[String] = ["door", "pit", "shelter", "maqha", "store"]
const LADDER_MIN: float = 1.5
const LADDER_MAX: float = 5.0
const MAX_BRIDGE: int = 3
const REACH: float = 3.0 ## how far ahead of Humaid a spot may be picked (metres)
const BRIDGE_REACH: float = 5.0 ## a bridge's middle can be most of a 6 m gap away
const NO_CELL: Vector2i = Vector2i(-99999, -99999)

var no_build: Dictionary = {} ## cells where no room door may go (e.g. a monster nest)
var opened_rails: Dictionary = {} ## "cx,cz>sx,sz" → ladder id (a rail a ladder replaced)
var _placed: Dictionary = {} ## canonical placement id → true
var _walls_taken: Dictionary = {} ## "cx,cz>dx,dz" → room id (one door per wall face)
var _rooms_placed: Dictionary = {} ## room kind → id (one of each per area)
var _spot_cache: Dictionary = {} ## kind → Array[Dictionary] (cleared when placements change)
var _braced: Dictionary = {} ## rubble id → true once braced (its cells take a ladder; A4)


static func placement_kind(id: String) -> String:
	return id.get_slice("@", 0) if id.contains("@") else ""


static func is_room_kind(kind: String) -> bool:
	return ROOM_KINDS.has(kind)


static func placement_id(kind: String, a: Vector2i, b: Vector2i) -> String:
	return "%s@%d,%d>%d,%d" % [kind, a.x, a.y, b.x, b.y]


static func rail_key(cell: Vector2i, side: Vector2i) -> String:
	return "%d,%d>%d,%d" % [cell.x, cell.y, side.x, side.y]


## {kind, a: Vector2i, b: Vector2i} or {} if `id` isn't shaped like a placement id.
static func parse_placement(id: String) -> Dictionary:
	var kind: String = placement_kind(id)
	if not (kind in ["ladder", "bridge"] or is_room_kind(kind)):
		return {}
	var parts: PackedStringArray = id.get_slice("@", 1).split(">")
	if parts.size() != 2:
		return {}
	var a: Vector2i = _cell_from(parts[0])
	var b: Vector2i = _cell_from(parts[1])
	if a == NO_CELL or b == NO_CELL:
		return {}
	return {"kind": kind, "a": a, "b": b}


static func _cell_from(text: String) -> Vector2i:
	var xy: PackedStringArray = text.split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int():
		return NO_CELL
	var x: int = int(xy[0])
	var y: int = int(xy[1])
	if absi(x) > 10000 or absi(y) > 10000:
		return NO_CELL
	return Vector2i(x, y)


func _floor_h(c: Vector2i) -> float:
	return float(cells[c]["h"]) if kind(c) == Kind.FLOOR and not rubble.has(c) else NAN


## Like _floor_h, but a braced rubble cell counts too: bracing makes it solid enough to stand a
## ladder on (Kayed 2026-12-03, design/gdd/dungeon-building.md A4). Unbraced rubble: NAN.
func _ladder_h(c: Vector2i) -> float:
	if kind(c) != Kind.FLOOR:
		return NAN
	if rubble.has(c) and not _braced.has(rubble[c]):
		return NAN
	return float(cells[c]["h"])


## Marks the rubble `id` as braced (the brace was built or loaded): its cells become valid ladder
## spots. Placement ids are unchanged. Unknown ids are ignored. Call before apply_placements on load
## so a saved ladder on braced rubble is accepted.
func set_braced(id: StringName) -> void:
	if _braced.has(id) or not rubble.values().has(id):
		return
	_braced[id] = true
	_spot_cache.clear()


func is_braced(id: StringName) -> bool:
	return _braced.has(id)


## The canonical form of `id` if it describes a structure this layout can hold (ignoring what is
## already placed), else "". Converts the first free-building bridge format (pit-cell endpoints).
func canonical_placement(id: String) -> String:
	var p: Dictionary = parse_placement(id)
	if p.is_empty():
		return ""
	var a: Vector2i = p["a"]
	var b: Vector2i = p["b"]
	match p["kind"]:
		"ladder":
			var lo: float = _ladder_h(a)
			var hi: float = _ladder_h(b)
			if not DIRS.has(b - a) or is_nan(lo) or is_nan(hi) or bridges.has(b):
				return ""
			return id if hi - lo >= LADDER_MIN and hi - lo <= LADDER_MAX else ""
		"bridge":
			if kind(a) == Kind.PIT and kind(b) == Kind.PIT:
				return _bridge_from_pits(a, b)
			return _bridge_between(a, b)
		_:
			var side: Vector2i = b - a
			if not DIRS.has(side) or is_nan(_floor_h(a)) or no_build.has(a) or cells.has(b) or bridges.has(b):
				return ""
			return id


## A bridge between floor ends f and t ("" if invalid). Canonical order: f before t.
func _bridge_between(f: Vector2i, t: Vector2i) -> String:
	if f == t or (f.x != t.x and f.y != t.y):
		return ""
	if t.x < f.x or t.y < f.y:
		var tmp: Vector2i = f
		f = t
		t = tmp
	var d: Vector2i = (t - f).sign()
	var gap: int = maxi(absi(t.x - f.x), absi(t.y - f.y)) - 1
	if gap < 1 or gap > MAX_BRIDGE:
		return ""
	var h1: float = _floor_h(f)
	var h2: float = _floor_h(t)
	if is_nan(h1) or is_nan(h2) or absf(h1 - h2) > STEP_TOLERANCE:
		return ""
	for k in range(1, gap + 1): # bounded: never more than MAX_BRIDGE steps (review #1)
		if kind(f + d * k) != Kind.PIT:
			return ""
	return placement_id("bridge", f, t)


## Old saves stored the first and last PIT cell; find the floor ends along the gap's axis.
func _bridge_from_pits(a: Vector2i, b: Vector2i) -> String:
	var axes: Array[Vector2i] = []
	if a.x == b.x and a.y != b.y:
		axes = [Vector2i(0, 1)]
	elif a.y == b.y and a.x != b.x:
		axes = [Vector2i(1, 0)]
	elif a == b:
		axes = [Vector2i(0, 1), Vector2i(1, 0)]
	for d: Vector2i in axes:
		var lo: Vector2i = a if (a.x + a.y) <= (b.x + b.y) else b
		var hi: Vector2i = b if lo == a else a
		var id: String = _bridge_between(lo - d, hi + d)
		if id != "":
			return id
	return ""


## The cells under a (canonical) bridge.
func bridge_cells(id: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var p: Dictionary = parse_placement(id)
	if p.is_empty():
		return out
	var d: Vector2i = (p["b"] - p["a"]).sign()
	var n: int = maxi(absi(p["b"].x - p["a"].x), absi(p["b"].y - p["a"].y)) - 1
	for k in range(1, mini(n, MAX_BRIDGE) + 1):
		out.append(p["a"] + d * k)
	return out


## Applies saved/new placements: each is canonicalised, validated and checked against what is
## already placed (no overlapping bridges, one door per wall, one room per kind, no duplicates).
## Returns the canonical ids that were accepted, in order; everything else is ignored.
func apply_placements(ids: Array) -> Array[String]:
	var accepted: Array[String] = []
	for raw: Variant in ids:
		if typeof(raw) != TYPE_STRING and typeof(raw) != TYPE_STRING_NAME:
			continue
		var id: String = canonical_placement(String(raw))
		if id == "" or _placed.has(id):
			continue
		var p: Dictionary = parse_placement(id)
		var k: String = p["kind"]
		if is_room_kind(k):
			var wall: String = id.get_slice("@", 1)
			if _walls_taken.has(wall) or _rooms_placed.has(k):
				continue
			_walls_taken[wall] = id
			_rooms_placed[k] = id
		elif k == "bridge":
			var under: Array[Vector2i] = bridge_cells(id)
			var free: bool = true
			for c in under:
				if bridges.has(c):
					free = false
			if not free:
				continue
			for c in under:
				bridges[c] = {"id": StringName(id), "h": _floor_h(p["a"])}
		elif k == "ladder":
			add_ladder(StringName(id), p["a"], p["b"])
			opened_rails[rail_key(p["b"], p["a"] - p["b"])] = id
		_placed[id] = true
		accepted.append(id)
	if not accepted.is_empty():
		_spot_cache.clear()
	return accepted


## True if `id` (any form) could be placed right now: valid here and nothing in its way.
func can_place(id: String) -> bool:
	var c: String = canonical_placement(id)
	if c == "" or _placed.has(c):
		return false
	var p: Dictionary = parse_placement(c)
	if is_room_kind(p["kind"]):
		return not _walls_taken.has(c.get_slice("@", 1)) and not _rooms_placed.has(p["kind"])
	if p["kind"] == "bridge":
		for u in bridge_cells(c):
			if bridges.has(u):
				return false
	return true


func has_room(room: String) -> bool:
	return _rooms_placed.has(room)


## Every free ladder spot: {id, bottom, top}.
func ladder_spots() -> Array[Dictionary]:
	if _spot_cache.has("ladder"):
		return _spot_cache["ladder"]
	var out: Array[Dictionary] = []
	for c: Vector2i in cells:
		for d in DIRS:
			var id: String = placement_id("ladder", c, c + d)
			if not _placed.has(id) and canonical_placement(id) == id:
				out.append({"id": id, "bottom": c, "top": c + d})
	_spot_cache["ladder"] = out
	return out


## Every free bridge spot: {id, from, to} (floor ends; the pit cells lie between).
func bridge_spots() -> Array[Dictionary]:
	if _spot_cache.has("bridge"):
		return _spot_cache["bridge"]
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for c: Vector2i in cells:
		if is_nan(_floor_h(c)):
			continue
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			for k in range(2, MAX_BRIDGE + 2):
				var id: String = _bridge_between(c, c + d * k)
				if id == "" or seen.has(id) or _placed.has(id):
					continue
				var taken: bool = false
				for u in bridge_cells(id):
					if bridges.has(u):
						taken = true
				if taken:
					continue
				seen[id] = true
				var p: Dictionary = parse_placement(id)
				out.append({"id": id, "from": p["a"], "to": p["b"]})
	_spot_cache["bridge"] = out
	return out


## Every free wall spot for a room door of `room` (default: the safe room): {id, cell, side}.
func door_spots(room: String = "door") -> Array[Dictionary]:
	if _rooms_placed.has(room):
		return []
	if _spot_cache.has("room"):
		var out_cached: Array[Dictionary] = []
		for s: Dictionary in _spot_cache["room"]:
			if no_build.has(s["cell"]):
				continue # no_build may be set after the cache was filled
			out_cached.append({"id": placement_id(room, s["cell"], s["cell"] + s["side"]), "cell": s["cell"], "side": s["side"]})
		return out_cached
	var walls: Array[Dictionary] = []
	for c: Vector2i in cells:
		if is_nan(_floor_h(c)) or no_build.has(c):
			continue
		for d in DIRS:
			if cells.has(c + d) or bridges.has(c + d):
				continue
			var wall: String = "%d,%d>%d,%d" % [c.x, c.y, (c + d).x, (c + d).y] # same text as a door id's body
			if not _walls_taken.has(wall):
				walls.append({"cell": c, "side": d})
	_spot_cache["room"] = walls
	return door_spots(room)


## World point a spot is aimed at (for picking the one in front of Humaid).
func spot_anchor(kind_name: String, spot: Dictionary) -> Vector3:
	match kind_name:
		"ladder":
			var b: Vector3 = center_of(spot["bottom"], _ladder_h(spot["bottom"]))
			var t: Vector3 = center_of(spot["top"], _ladder_h(spot["bottom"]))
			return (b + t) * 0.5
		"bridge":
			var h: float = _floor_h(spot["from"])
			return (center_of(spot["from"], h) + center_of(spot["to"], h)) * 0.5
		_ when is_room_kind(kind_name):
			var c: Vector3 = center_of(spot["cell"], _floor_h(spot["cell"]))
			return c + Vector3(spot["side"].x, 0, spot["side"].y) * CELL * 0.5
	return Vector3.INF


## The best spot of `kind_name` for Humaid at `pos` facing `facing` (horizontal), or {}.
## A spot must be reachable from where he stands: he is on one of its end cells (ladder: either
## end; bridge: either floor end; room door: its cell) or right next to it, and it lies ahead.
func choose_spot(kind_name: String, pos: Vector3, facing: Vector3) -> Dictionary:
	var spots: Array[Dictionary] = []
	match kind_name:
		"ladder": spots = ladder_spots()
		"bridge": spots = bridge_spots()
		_ when is_room_kind(kind_name): spots = door_spots(kind_name)
	var here: Vector2i = cell_of(pos.x, pos.z)
	var aim: Vector3 = pos + facing.normalized() * 1.5
	var best: Dictionary = {}
	var best_d: float = INF
	for s: Dictionary in spots:
		var ends: Array = []
		match kind_name:
			"ladder": ends = [s["bottom"], s["top"]]
			"bridge": ends = [s["from"], s["to"]]
			_: ends = [s["cell"]]
		var near: bool = false
		for e: Vector2i in ends:
			if absi(e.x - here.x) + absi(e.y - here.y) <= 1:
				near = true
		if not near:
			continue
		var anchor: Vector3 = spot_anchor(kind_name, s)
		var flat := Vector3(anchor.x - pos.x, 0, anchor.z - pos.z)
		var reach: float = BRIDGE_REACH if kind_name == "bridge" else REACH
		if flat.length() > reach or (flat.length() > 0.3 and flat.normalized().dot(facing.normalized()) < 0.2):
			continue
		var d: float = Vector2(anchor.x - aim.x, anchor.z - aim.z).length()
		if d < best_d:
			best_d = d
			best = s
	return best
