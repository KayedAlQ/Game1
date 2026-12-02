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
##   "bridge@ax,az>bx,bz"  — a deck over the straight run of pit cells from a to b (1–MAX_BRIDGE);
##   "<room>@cx,cz>dx,dz"  — a built room's door in the rock wall on side d of floor cell c, where
##                           <room> is one of ROOM_KINDS ("door" = the safe room, kept for old saves).

## Rooms built through a wall door (M08 playtest 2): safe room, monster pit, shelter, coffee house,
## storeroom. One wall takes one door.
const ROOM_KINDS: Array[String] = ["door", "pit", "shelter", "maqha", "store"]
const LADDER_MIN: float = 1.5
const LADDER_MAX: float = 5.0
const MAX_BRIDGE: int = 3
const REACH: float = 3.0 ## how far ahead of Humaid a spot may be picked (metres)
const BRIDGE_REACH: float = 5.0 ## a bridge's middle can be most of a 6 m gap away

var _placed: Dictionary = {} ## placement id → true (applied with apply_placements)
var _walls_taken: Dictionary = {} ## "cx,cz>dx,dz" → room id (one door per wall face)


static func placement_kind(id: String) -> String:
	return id.get_slice("@", 0) if id.contains("@") else ""


## Adds placed ladders/bridges/doors (ids as above) to the layout; ignores anything else.
func apply_placements(ids: Array) -> void:
	for raw: Variant in ids:
		var id: String = String(raw)
		var p: Dictionary = parse_placement(id)
		if p.is_empty() or _placed.has(id):
			continue
		_placed[id] = true
		if is_room_kind(p["kind"]):
			_walls_taken[id.get_slice("@", 1)] = id
			continue
		match p["kind"]:
			"ladder":
				add_ladder(StringName(id), p["a"], p["b"])
			"bridge":
				var d: Vector2i = (p["b"] - p["a"]).sign()
				var c: Vector2i = p["a"]
				var h: float = _bridge_height(p["a"], p["b"])
				while true:
					bridges[c] = {"id": StringName(id), "h": h}
					if c == p["b"]:
						break
					c += d


## {kind, a: Vector2i, b: Vector2i} or {} if `id` isn't a placement id.
static func parse_placement(id: String) -> Dictionary:
	var kind: String = placement_kind(id)
	if not (kind in ["ladder", "bridge"] or is_room_kind(kind)):
		return {}
	var body: String = id.get_slice("@", 1)
	var parts: PackedStringArray = body.split(">")
	if parts.size() != 2:
		return {}
	var a: Vector2i = _cell_from(parts[0])
	var b: Vector2i = _cell_from(parts[1])
	if a == Vector2i(-99999, -99999) or b == Vector2i(-99999, -99999):
		return {}
	return {"kind": kind, "a": a, "b": b}


static func is_room_kind(kind: String) -> bool:
	return ROOM_KINDS.has(kind)


static func placement_id(kind: String, a: Vector2i, b: Vector2i) -> String:
	return "%s@%d,%d>%d,%d" % [kind, a.x, a.y, b.x, b.y]


static func _cell_from(text: String) -> Vector2i:
	var xy: PackedStringArray = text.split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int():
		return Vector2i(-99999, -99999)
	return Vector2i(int(xy[0]), int(xy[1]))


func _floor_h(c: Vector2i) -> float:
	return float(cells[c]["h"]) if kind(c) == Kind.FLOOR and not rubble.has(c) else NAN


func _bridge_height(a: Vector2i, b: Vector2i) -> float:
	var d: Vector2i = (b - a).sign()
	var h: float = _floor_h(a - d)
	return h if not is_nan(h) else 0.0


## Every free ladder spot: {id, bottom, top}.
func ladder_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Vector2i in cells:
		var lo: float = _floor_h(c)
		if is_nan(lo):
			continue
		for d in DIRS:
			var hi: float = _floor_h(c + d)
			if is_nan(hi) or bridges.has(c + d):
				continue
			var rise: float = hi - lo
			if rise >= LADDER_MIN and rise <= LADDER_MAX:
				var id: String = placement_id("ladder", c, c + d)
				if not _placed.has(id):
					out.append({"id": id, "bottom": c, "top": c + d})
	return out


## Every free bridge spot: {id, a, b, from, to} (a..b the pit cells; from/to the floor ends).
func bridge_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for c: Vector2i in cells:
		var h: float = _floor_h(c)
		if is_nan(h):
			continue
		for d in DIRS:
			var k: int = 1
			while k <= MAX_BRIDGE and kind(c + d * k) == Kind.PIT and not bridges.has(c + d * k):
				k += 1
			if k == 1 or k > MAX_BRIDGE + 1:
				continue
			var end: Vector2i = c + d * k
			var h2: float = _floor_h(end)
			if is_nan(h2) or absf(h2 - h) > STEP_TOLERANCE:
				continue
			var a: Vector2i = c + d
			var b: Vector2i = c + d * (k - 1)
			if b.x < a.x or b.y < a.y:
				var t: Vector2i = a
				a = b
				b = t
			var id: String = placement_id("bridge", a, b)
			if seen.has(id) or _placed.has(id):
				continue
			seen[id] = true
			out.append({"id": id, "a": a, "b": b, "from": c, "to": end})
	return out


## Every free wall spot for a room door of `room` (default: the safe room): {id, cell, side} —
## a floor cell next to solid rock whose wall face no other room uses.
func door_spots(room: String = "door") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: Vector2i in cells:
		if is_nan(_floor_h(c)) or no_build.has(c):
			continue
		for d in DIRS:
			if cells.has(c + d) or bridges.has(c + d):
				continue
			var id: String = placement_id(room, c, c + d)
			if not _walls_taken.has(id.get_slice("@", 1)):
				out.append({"id": id, "cell": c, "side": d})
	return out


var no_build: Dictionary = {} ## cells where no safe-room door may go (e.g. a monster nest)


## World point a spot is aimed at (for picking the one in front of Humaid).
func spot_anchor(kind_name: String, spot: Dictionary) -> Vector3:
	match kind_name:
		"ladder":
			var b: Vector3 = center_of(spot["bottom"], _floor_h(spot["bottom"]))
			var t: Vector3 = center_of(spot["top"], _floor_h(spot["bottom"]))
			return (b + t) * 0.5
		"bridge":
			var h: float = _floor_h(spot["from"])
			return (center_of(spot["a"], h) + center_of(spot["b"], h)) * 0.5
		_ when is_room_kind(kind_name):
			var c: Vector3 = center_of(spot["cell"], _floor_h(spot["cell"]))
			return c + Vector3(spot["side"].x, 0, spot["side"].y) * CELL * 0.5
	return Vector3.INF


## The best spot of `kind_name` for Humaid at `pos` facing `facing` (horizontal), or {}.
## A spot must be reachable from where he stands: he is on one of its end cells (ladder: either
## end; bridge: either floor end; door: its cell) or right next to it, and it lies ahead of him.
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
