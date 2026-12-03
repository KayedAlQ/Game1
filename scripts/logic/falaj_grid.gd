class_name FalajGrid
extends RefCounted
## The falaj routing grid of a district (M11, design/gdd/falaj-routing.md R1–R2). Pure, over a
## DistrictDef. Cells are Vector2i (i toward +X, j toward -Z, up the quarter); saved as "i,j".
## A piece is {"k": "s" (plain) | "g" (gate) | "c" (cistern), "o": openings mask}; the mask uses
## N 1 (j+1), E 2 (i+1), S 4 (j-1), W 8 (i-1). Plain pieces are straights, corners, splits or a
## dead end by their openings.

const N: int = 1
const E: int = 2
const S: int = 4
const W: int = 8
const DIRS: Dictionary = {N: Vector2i(0, 1), E: Vector2i(1, 0), S: Vector2i(0, -1), W: Vector2i(-1, 0)}
const NONE: Vector2i = Vector2i(-1, -1)

static var _plot_cache: Dictionary = {} ## "district|plot" → Array[Vector2i]


static func cell_id(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


## Strict "i,j" → cell, or NONE.
static func parse(id: String) -> Vector2i:
	var parts: PackedStringArray = id.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return NONE
	if parts[0] != str(int(parts[0])) or parts[1] != str(int(parts[1])):
		return NONE
	return Vector2i(int(parts[0]), int(parts[1]))


static func in_grid(d: DistrictDef, c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < d.grid_size.x and c.y < d.grid_size.y


static func cell_center(d: DistrictDef, c: Vector2i) -> Vector3:
	return d.grid_origin + Vector3(c.x * d.cell_size, 0, -c.y * d.cell_size)


## The cell under a world position (may be outside the grid: check in_grid).
static func cell_at(d: DistrictDef, pos: Vector3) -> Vector2i:
	var rel: Vector3 = pos - d.grid_origin
	return Vector2i(roundi(rel.x / d.cell_size), roundi(-rel.z / d.cell_size))


## The direction bit from `a` to its neighbour `b`, or 0 if they aren't orthogonal neighbours.
static func dir_bit(a: Vector2i, b: Vector2i) -> int:
	for bit: int in DIRS:
		if a + DIRS[bit] == b:
			return bit
	return 0


static func opposite(bit: int) -> int:
	return {N: S, S: N, E: W, W: E}.get(bit, 0)


static func bit_count(mask: int) -> int:
	var n: int = 0
	for bit: int in DIRS:
		if mask & bit:
			n += 1
	return n


## The openings a piece really has: a cistern is a 4-way hub whatever path made it (R2.2).
static func openings(piece: Dictionary) -> int:
	return 15 if String(piece.get("k", "s")) == "c" else int(piece.get("o", 0))


## "straight" | "corner" | "split" | "end" | "gate" | "cistern" (for costs, looks and texts).
static func kind_of(piece: Dictionary) -> String:
	match String(piece.get("k", "s")):
		"g":
			return "gate"
		"c":
			return "cistern"
	var o: int = int(piece.get("o", 0))
	match bit_count(o):
		1:
			return "end"
		2:
			return "straight" if (o == (N | S) or o == (E | W)) else "corner"
		_:
			return "split"


## The cells of a plot: those whose centres lie strictly inside its lot footprint.
static func plot_cells(d: DistrictDef, p: PlotDef) -> Array[Vector2i]:
	var key: String = "%s|%s" % [String(d.id), String(p.id)]
	if _plot_cache.has(key):
		return _plot_cache[key]
	var fp: Vector2 = {&"small": Vector2(6, 6), &"medium": Vector2(8, 8), &"large": Vector2(10, 10)}.get(p.size, Vector2(6, 6))
	# PlotView turns the lot so its width runs along the street; facing ±90° → width along Z, depth along X.
	var sideways: bool = absf(sin(p.facing)) > 0.5
	var half_x: float = (fp.y if sideways else fp.x) * 0.5
	var half_z: float = (fp.x if sideways else fp.y) * 0.5
	var out: Array[Vector2i] = []
	for i in d.grid_size.x:
		for j in d.grid_size.y:
			var c: Vector3 = cell_center(d, Vector2i(i, j))
			if absf(c.x - p.position.x) < half_x and absf(c.z - p.position.z) < half_z:
				out.append(Vector2i(i, j))
	_plot_cache[key] = out
	return out


static func is_plot_cell(d: DistrictDef, c: Vector2i) -> bool:
	for p: PlotDef in d.plots:
		if plot_cells(d, p).has(c):
			return true
	return false


static func is_head(d: DistrictDef, c: Vector2i) -> bool:
	return d.falaj_heads.has(c)


## A cell a channel piece may stand on: inside the grid, not a plot, the Well or a falaj head.
static func is_routing_cell(d: DistrictDef, c: Vector2i) -> bool:
	return in_grid(d, c) and c != d.well_cell and not is_head(d, c) and not is_plot_cell(d, c)
