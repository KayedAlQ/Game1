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
