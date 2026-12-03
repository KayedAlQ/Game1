class_name FalajView
extends Node3D
## The Well quarter's falaj in the grey-box town (M11): finished channel (stone-lined runs), water in
## wet ones (an animated blue strip), planned channel (pale chalk), channel being dug (raw earth),
## gates (open/closed boards), cisterns (square basins), the falaj head, and a site crate at the
## start of every job not yet begun. Rebuilt from GameState + the water solve on refresh().

signal crate_pressed(job_key: String)

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"town"
const STONE: int = 7 ## the lining of finished channel (mud-brick brown: reads on the pale street)
const EARTH: int = 1 ## terracotta: channel being dug
const CHALK: int = 5 ## brass: a planned path (stands out on sand and street alike)
const WOOD: int = 1

var district: DistrictDef
var _content: Node3D
var _crates: Node3D
var _water_mat: StandardMaterial3D
var _t: float = 0.0
var _last_key: String = ""


func setup(d: DistrictDef) -> void:
	district = d
	name = "Falaj_" + String(d.id)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # the water keeps moving under the planner too
	_water_mat = StandardMaterial3D.new()
	_water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_water_mat.albedo_color = Color(0.3, 0.62, 0.95)
	_water_mat.emission_enabled = true
	_water_mat.emission = Color(0.2, 0.5, 0.9)
	_content = Node3D.new()
	_content.name = "Content"
	add_child(_content)
	_crates = Node3D.new()
	_crates.name = "Crates"
	add_child(_crates)
	for head: Vector2i in district.falaj_heads:
		var at: Vector3 = FalajGrid.cell_center(district, head)
		_box(self, "FalajHead", at + Vector3(0, 0.6, -0.6), Vector3(1.8, 1.2, 0.8), STONE, true)
		_box(self, "HeadWater", at + Vector3(0, 0.16, 0.2), Vector3(0.7, 0.08, 1.4), 3, false)
		var tag := Label3D.new()
		tag.name = "HeadLabel"
		tag.text = "Falaj head"
		tag.position = at + Vector3(0, 2.0, -0.6)
		tag.pixel_size = 0.006
		tag.font_size = 40
		tag.outline_size = 10
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(tag)
	refresh()


func _process(delta: float) -> void:
	_t += delta
	var k: float = 0.5 + 0.5 * sin(_t * 2.4)
	_water_mat.emission_energy_multiplier = 0.25 + 0.35 * k # a gentle shimmer: water is moving


## Redraws everything. `solve` = FalajRules.solve(...) (passed in so the scene solves once).
func refresh(solve: Dictionary = {}) -> void:
	var st: Dictionary = GameState.data
	var did: String = String(district.id)
	var f: Dictionary = st["town"]["falaj"][did]
	if solve.is_empty():
		solve = FalajRules.solve(st, did)
	var jobs: Array = _jobs(st, did)
	var key: String = str(f["pieces"]) + str(f["closed"]) + str(solve["wet"].keys()) + str(jobs)
	if key == _last_key:
		return
	_last_key = key
	for c in _content.get_children() + _crates.get_children():
		c.name = String(c.name) + "_old"
		c.queue_free()
	for id: Variant in f["pieces"]:
		var piece: Dictionary = f["pieces"][id]
		_piece(FalajGrid.parse(String(id)), piece, STONE, solve["wet"].has(id), String(id) in f["closed"])
	for job: Dictionary in jobs:
		var color: int = EARTH if job["digging"] else CHALK
		for id: Variant in job["cells"]:
			var cell_piece: Dictionary = job["cells"][id]
			if f["pieces"].has(id):
				# A finished piece this job changes: draw only the new arm(s), the water stays visible.
				var new_bits: int = FalajGrid.openings(cell_piece) & ~FalajGrid.openings(f["pieces"][id])
				_arms(FalajGrid.parse(String(id)), new_bits, color, 0.03)
			else:
				_piece(FalajGrid.parse(String(id)), cell_piece, color, false, false, 0.03)
		if not job["digging"]:
			_crate(job)


## How many of what the head waters: "Falaj head: 3 of 6" (one head in the Well quarter).
func head_text(solve: Dictionary) -> String:
	var parts: PackedStringArray = []
	for head: Vector2i in district.falaj_heads:
		parts.append("%d of %d" % [int(solve["head_count"].get(FalajGrid.cell_id(head), 0)), district.head_capacity])
	return "Falaj head waters " + ", ".join(parts)


func crate_point(job_key: String) -> Interactable:
	return _crates.get_node_or_null("Crate_" + job_key.replace(":", "_")) as Interactable


func _jobs(st: Dictionary, did: String) -> Array:
	var out: Array = []
	for src: String in ["plans", "works"]:
		var table: Dictionary = st["town"][src]
		for k: Variant in table:
			var job: Dictionary = table[k]
			if job.has("falaj") and String(job["falaj"]["district"]) == did:
				out.append({"key": String(k), "cells": job["falaj"]["cells"], "start": job["falaj"]["start"],
					"digging": src == "works", "crate": job.get("crate", {}), "name": TownRules.job_name(job)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["key"]) < String(b["key"]))
	return out


## One cell of channel: a centre block and an arm toward each opening; water on top when wet.
func _piece(c: Vector2i, piece: Dictionary, color: int, wet: bool, closed: bool, lift: float = 0.0) -> void:
	var at: Vector3 = FalajGrid.cell_center(district, c) + Vector3(0, lift, 0)
	var o: int = FalajGrid.openings(piece)
	var kind: String = FalajGrid.kind_of(piece)
	var half: float = district.cell_size * 0.5
	if kind == "cistern":
		_box(_content, "Cistern", at + Vector3(0, 0.12, 0), Vector3(1.6, 0.24, 1.6), color, true)
		if wet:
			_water(at + Vector3(0, 0.25, 0), Vector3(1.2, 0.04, 1.2))
	else:
		_box(_content, "Channel", at + Vector3(0, 0.06, 0), Vector3(0.8, 0.12, 0.8), color, false)
		if wet:
			_water(at + Vector3(0, 0.13, 0), Vector3(0.45, 0.03, 0.45))
	for bit: int in FalajGrid.DIRS:
		if not o & bit:
			continue
		var d: Vector2i = FalajGrid.DIRS[bit]
		var dir3: Vector3 = Vector3(d.x, 0, -d.y)
		var arm_size: Vector3 = Vector3(0.8, 0.12, half) if d.x == 0 else Vector3(half, 0.12, 0.8)
		_box(_content, "Arm", at + dir3 * (half * 0.5) + Vector3(0, 0.06, 0), arm_size, color, false)
		if wet and not (kind == "gate" and closed): # a closed gate holds the water at its board
			var ws: Vector3 = Vector3(0.45, 0.03, half) if d.x == 0 else Vector3(half, 0.03, 0.45)
			_water(at + dir3 * (half * 0.5) + Vector3(0, 0.13, 0), ws)
	if kind == "gate":
		var across: Vector3 = Vector3(1.2, 0, 0) if (o & (FalajGrid.N | FalajGrid.S)) else Vector3(0, 0, 1.2)
		for s: float in [-0.5, 0.5]:
			_box(_content, "GatePost", at + across * s + Vector3(0, 0.45, 0), Vector3(0.15, 0.9, 0.15), WOOD, true)
		var board_y: float = 0.25 if closed else 0.75
		var board_size: Vector3 = Vector3(1.0, 0.35, 0.08) if across.x > 0 else Vector3(0.08, 0.35, 1.0)
		_box(_content, "GateBoard", at + Vector3(0, board_y, 0), board_size, WOOD, true)


func _arms(c: Vector2i, bits: int, color: int, lift: float) -> void:
	var at: Vector3 = FalajGrid.cell_center(district, c) + Vector3(0, lift, 0)
	var half: float = district.cell_size * 0.5
	for bit: int in FalajGrid.DIRS:
		if bits & bit:
			var d: Vector2i = FalajGrid.DIRS[bit]
			var dir3: Vector3 = Vector3(d.x, 0, -d.y)
			var arm_size: Vector3 = Vector3(0.8, 0.12, half) if d.x == 0 else Vector3(half, 0.12, 0.8)
			_box(_content, "Arm", at + dir3 * (half * 0.75) + Vector3(0, 0.06, 0), arm_size * Vector3(1, 1, 0.5) if d.x == 0 else arm_size * Vector3(0.5, 1, 1), color, false)


func _water(pos: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _water_mat
	mi.position = pos
	_content.add_child(mi)


func _crate(job: Dictionary) -> void:
	var at: Vector3 = FalajGrid.cell_center(district, FalajGrid.parse(String(job["start"])))
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	it.name = "Crate_" + String(job["key"]).replace(":", "_")
	it.position = at + Vector3(0.55, 0.8, 0.55)
	var full: bool = TownRules.crate_full(GameState.data, String(job["key"]))
	it.prompt_text = "Site crate: %s%s" % [job["name"], " — full" if full else ""]
	_crates.add_child(it)
	var key: String = String(job["key"])
	it.interacted.connect(func(_by: Node) -> void: crate_pressed.emit(key))
	_box(_crates, "SiteCrate", at + Vector3(0.55, 0.3, 0.55), Vector3(0.6, 0.6, 0.6), 5 if full else WOOD, true)


func _box(parent: Node3D, n: String, pos: Vector3, size: Vector3, color: int, outline: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, color, outline, GROUP)
