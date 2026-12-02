class_name DungeonStructures
extends RefCounted
## Builds the structure a free-building placement id describes (M08 playtest), on the layout's
## grid. Same pieces whether freshly built, loaded from the save, or shown as build-mode ghosts.
##   ladder — LadderClimb on the cliff face between the two cells;
##   bridge — a plank deck with rope rails over the pit cells;
##   door   — a timber door frame in the rock wall; its "Enter the safe room" prompt is added by
##            the field (it needs the safe room).


## The structure for `id`, positioned in field space (not yet in the tree), or null.
static func make(layout: DungeonLayout, id: String) -> Node3D:
	var p: Dictionary = DungeonLayout.parse_placement(id)
	if p.is_empty():
		return null
	match p["kind"]:
		"ladder":
			return ladder(layout, p["a"], p["b"])
		"bridge":
			return bridge(layout, p["a"], p["b"])
		_ when DungeonLayout.is_room_kind(p["kind"]):
			return door(layout, p["a"], p["b"] - p["a"])
	return null


static func ladder(layout: DungeonLayout, bottom: Vector2i, top: Vector2i) -> LadderClimb:
	var lo: float = float(layout.cells[bottom]["h"])
	var hi: float = float(layout.cells[top]["h"])
	var d: Vector2i = top - bottom
	var edge: Vector3 = (DungeonLayout.center_of(bottom) + DungeonLayout.center_of(top)) * 0.5
	var out := Vector3(-d.x, 0, -d.y) # from the cliff face toward the foot
	# Local positions relative to the edge (y measured from 0).
	var l := LadderClimb.make(out * 1.2 + Vector3(0, lo, 0), -out * 1.2 + Vector3(0, hi, 0), out * 0.15)
	l.position = Vector3(edge.x, 0, edge.z)
	return l


## A deck between floor ends f and t (canonical bridge id): direction and height come from them,
## so a one-cell bridge keeps both (M08 review #4).
static func bridge(layout: DungeonLayout, f: Vector2i, t: Vector2i) -> Node3D:
	var d: Vector2i = (t - f).sign()
	var a: Vector2i = f + d
	var b: Vector2i = t - d
	var h: float = float(layout.cells[f]["h"]) if layout.cells.has(f) else 0.0
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y)) + 1
	var length: float = n * DungeonLayout.CELL
	var along := Vector3(absf(d.x), 0, absf(d.y))
	var across := Vector3(absf(d.y), 0, absf(d.x))
	var root := Node3D.new()
	root.name = "Bridge"
	root.position = (DungeonLayout.center_of(a) + DungeonLayout.center_of(b)) * 0.5 + Vector3(0, h, 0)
	var w: float = DungeonLayout.CELL
	DungeonKit.box(root, "Deck", Vector3(0, -0.1, 0), along * length + across * w + Vector3(0, 0.2, 0),
		DungeonKit.WOOD_COLOR, true, true)
	for s in [-1.0, 1.0]:
		DungeonKit.box(root, "Rope", across * (w * 0.5 + 0.05) * s + Vector3(0, 0.55, 0),
			along * length + across * 0.1 + Vector3(0, 1.1, 0), DungeonKit.ROPE_COLOR, true, false)
		for e in [-1.0, 1.0]:
			DungeonKit.box(root, "Post", across * (w * 0.5 + 0.05) * s + along * (length * 0.5) * e + Vector3(0, 0.6, 0),
				Vector3(0.2, 1.2, 0.2), DungeonKit.WOOD_COLOR, false, true)
	return root


static func door(layout: DungeonLayout, cell: Vector2i, side: Vector2i) -> Node3D:
	var h: float = float(layout.cells[cell]["h"])
	var root := Node3D.new()
	root.name = "SafeRoomDoor"
	var face: Vector3 = DungeonLayout.center_of(cell, h) + Vector3(side.x, 0, side.y) * (DungeonLayout.CELL * 0.5 - 0.05)
	root.position = face
	var across := Vector3(absf(side.y), 0, absf(side.x))
	for s in [-1.0, 1.0]:
		DungeonKit.box(root, "Jamb", across * 0.75 * s + Vector3(0, 1.2, 0), Vector3(0.2, 2.4, 0.2),
			DungeonKit.WOOD_COLOR, false, true)
	DungeonKit.box(root, "Lintel", Vector3(0, 2.45, 0), across * 1.7 + Vector3(0.25, 0.25, 0.25) - across * 0.25,
		DungeonKit.WOOD_COLOR, false, true)
	DungeonKit.box(root, "Door", Vector3(0, 1.1, 0) - Vector3(side.x, 0, side.y) * 0.02,
		across * 1.3 + Vector3(0.08, 2.2, 0.08) - across * 0.08, DungeonKit.ROPE_COLOR, false, false)
	return root
