class_name DungeonKit
extends RefCounted
## Grey-box dungeon kit v0 (M08): turns a DungeonLayout into geometry on its 2 m grid.
##   floor  — merged slabs, top at the cell height, reaching down to BOTTOM (so cliffs and pit
##            sides are solid faces);
##   rock   — every non-walkable cell inside the bounds (+1 ring): merged blocks up to WALL_TOP;
##   stairs — visual steps (4 per cell) over a smooth ramp collider;
##   rails  — low walls on ledge edges;
## plus prop pieces for buildables: planks, posts, rubble, ladder. Art kits replace this in M38
## (same grid). Materials: ToonMaterial on the town palette, group "dungeon" (withered by the scene).

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const GROUP: StringName = &"dungeon"
const BOTTOM: float = -14.0
const WALL_TOP: float = 4.5
const STEPS_PER_CELL: int = 4
const RAIL_HEIGHT: float = 1.1
const RAMP_THICKNESS: float = 0.2
const RAMP_SINK: float = 0.03 ## the ramp surface sits this far below the stair line (no lip)
const C: float = DungeonLayout.CELL
## palette indices (assets/textures/palettes/town.png)
const FLOOR_COLOR: int = 7 ## mud-brick
const ROCK_COLOR: int = 6 ## coral white (old house walls)
const STAIR_COLOR: int = 0 ## sand
const WOOD_COLOR: int = 1 ## terracotta-brown timber
const ROPE_COLOR: int = 5 ## brass/straw
const RUBBLE_COLOR: int = 10 ## charcoal


## Builds floors, rock, stairs and rails of `layout` under `parent`. Returns the rail bodies by
## DungeonLayout.rail_key (a ladder built later opens its rail). Rails already opened are skipped.
static func build(layout: DungeonLayout, parent: Node3D) -> Dictionary:
	var rails: Dictionary = {}
	# Floors, merged per height.
	var by_height: Dictionary = {}
	for c: Vector2i in layout.cells:
		if layout.kind(c) == DungeonLayout.Kind.FLOOR:
			var h: float = float(layout.cells[c]["h"])
			if not by_height.has(h):
				by_height[h] = {}
			by_height[h][c] = true
	for h: float in by_height:
		for r: Rect2i in merge_rects(by_height[h]):
			slab(parent, "Floor", r, BOTTOM, h, FLOOR_COLOR)
	# Rock: everything else inside the bounds, one ring wider.
	var b: Rect2i = layout.bounds().grow(1)
	var rock: Dictionary = {}
	for cz in range(b.position.y, b.end.y):
		for cx in range(b.position.x, b.end.x):
			var c := Vector2i(cx, cz)
			if not layout.cells.has(c) and not layout.bridges.has(c):
				rock[c] = true
	for r: Rect2i in merge_rects(rock):
		slab(parent, "Rock", r, BOTTOM, WALL_TOP, ROCK_COLOR)
	# Stairs.
	for c: Vector2i in layout.cells:
		if layout.kind(c) == DungeonLayout.Kind.STAIR:
			stair_cell(parent, c, layout.cells[c])
	# Rails.
	for rail: Dictionary in layout.rails:
		var cell: Vector2i = rail["cell"]
		var side: Vector2i = rail["side"]
		var key: String = DungeonLayout.rail_key(cell, side)
		if layout.opened_rails.has(key):
			continue # a ladder stands here (M08 review #5)
		var h: float = float(layout.cells[cell]["h"]) if layout.cells.has(cell) else 0.0
		var center: Vector3 = DungeonLayout.center_of(cell, h + RAIL_HEIGHT * 0.5) \
			+ Vector3(side.x, 0, side.y) * (C * 0.5 - 0.15)
		var size := Vector3(0.3, RAIL_HEIGHT, C) if side.x != 0 else Vector3(C, RAIL_HEIGHT, 0.3)
		rails[key] = box(parent, "Rail", center, size, ROCK_COLOR, true, true)
	return rails


## Greedy merge of a set of cells ({Vector2i → true}) into rectangles (grid units).
static func merge_rects(cells: Dictionary) -> Array[Rect2i]:
	var left: Dictionary = cells.duplicate()
	var keys: Array = left.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array[Rect2i] = []
	for k: Vector2i in keys:
		if not left.has(k):
			continue
		var w: int = 1
		while left.has(k + Vector2i(w, 0)):
			w += 1
		var d: int = 1
		var grow: bool = true
		while grow:
			for x in w:
				if not left.has(k + Vector2i(x, d)):
					grow = false
					break
			if grow:
				d += 1
		for z in d:
			for x in w:
				left.erase(k + Vector2i(x, z))
		out.append(Rect2i(k, Vector2i(w, d)))
	return out


## A grid-aligned solid from y0 to y1 over grid rect `r`.
static func slab(parent: Node3D, node_name: String, r: Rect2i, y0: float, y1: float, color: int) -> StaticBody3D:
	var size := Vector3(r.size.x * C, y1 - y0, r.size.y * C)
	var center := Vector3((r.position.x + r.size.x * 0.5) * C, (y0 + y1) * 0.5, (r.position.y + r.size.y * 0.5) * C)
	return box(parent, node_name, center, size, color, true, false)


## A box with optional collision. Returns its StaticBody3D (or null without collision).
static func box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, color: int,
		collide: bool, outline: bool) -> StaticBody3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name + "Mesh"
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	if not collide:
		mi.position = center
		parent.add_child(mi)
		ToonMaterial.apply(mi, PALETTE, color, outline, GROUP)
		return null
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.add_child(mi)
	parent.add_child(body)
	ToonMaterial.apply(mi, PALETTE, color, outline, GROUP)
	return body


## One stair cell: STEPS_PER_CELL visual steps over a smooth ramp collider (no snagging).
static func stair_cell(parent: Node3D, c: Vector2i, cell: Dictionary) -> void:
	var dir: Vector2i = cell["dir"]
	var lo: float = float(cell["lo"])
	var hi: float = float(cell["hi"])
	var fwd := Vector3(dir.x, 0, dir.y)
	var side := Vector3(absf(dir.y), 0, absf(dir.x))
	var center: Vector3 = DungeonLayout.center_of(c)
	var holder := Node3D.new()
	holder.name = "Stair"
	parent.add_child(holder)
	var run: float = C / STEPS_PER_CELL
	for i in STEPS_PER_CELL:
		var top: float = lerpf(lo, hi, float(i + 1) / STEPS_PER_CELL)
		var along: float = -C * 0.5 + run * (i + 0.5)
		var p: Vector3 = center + fwd * along
		p.y = (BOTTOM + top) * 0.5
		var size: Vector3 = side * C + fwd.abs() * run + Vector3(0, top - BOTTOM, 0)
		box(holder, "Step", p, size, STAIR_COLOR, false, false)
	# Ramp collider from the low edge to the high edge.
	var body := StaticBody3D.new()
	body.name = "Ramp"
	body.collision_layer = 1
	body.collision_mask = 0
	# The ramp's TOP SURFACE must pass exactly through (low edge, lo) and (high edge, hi), a hair
	# below: a raised lip at the top edge stopped Humaid walking DOWN (M08 playtest: "can't go
	# down the stairs"; going up worked because he stepped up onto it).
	var slope_len: float = sqrt(C * C + (hi - lo) * (hi - lo))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(C, RAMP_THICKNESS, slope_len + 0.04)
	cs.shape = bs
	body.add_child(cs)
	var normal: Vector3 = (Vector3.UP * C - fwd * (hi - lo)) / slope_len
	var mid: Vector3 = center + Vector3(0, (lo + hi) * 0.5 - RAMP_SINK, 0) - normal * RAMP_THICKNESS * 0.5
	var basis := Basis.looking_at(-(fwd * C + Vector3(0, hi - lo, 0)).normalized(), Vector3.UP)
	body.transform = Transform3D(basis, mid)
	holder.add_child(body)
