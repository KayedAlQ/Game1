class_name PlotView
extends Node3D
## One plot in the town grey-box (M10): the lot, and whatever is on it — a standing building, a
## chalk plan outline with its site crate, or a site under construction (low walls rising with
## progress, a palm-trunk scaffold and a stone pile). Rebuilt from GameState on refresh().
## Two interactables: the plot (front, by the street) and, while a plan exists, its site crate.

signal plot_pressed(plot_id: String)
signal crate_pressed(plot_id: String)

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"town"
## Lot footprint (width along the street × depth away from it) by size.
const FOOTPRINT: Dictionary = {&"small": Vector2(6, 6), &"medium": Vector2(8, 8), &"large": Vector2(10, 10)}
## Palette indices (assets/textures/palettes/town.png): 0 sand, 1 terracotta, 2 palm green, 3 teal,
## 4 indigo, 5 brass, 6 cream plaster, 7 mud brick, 8 plum, 9 red, 10 dark, 11 pale coral stone.
const COLORS: Dictionary = {&"home": 11, &"elder_home": 6, &"shop": 1, &"workshop": 5, &"garden": 2, &"majlis": 6}

var plot: PlotDef
var _content: Node3D
var _plot_point: Interactable
var _crate_point: Interactable
var _last_key: String = ""
var _water_label: Label3D
var _water_state: String = ""


func setup(def: PlotDef) -> void:
	plot = def
	name = "Plot_" + String(def.id)
	position = def.position
	rotation.y = def.facing - PI * 0.5 # local -Z = away from the street, local +Z = the street side


func _ready() -> void:
	var fp: Vector2 = footprint()
	_mesh_box(self, "Lot", Vector3(0, 0.02, 0), Vector3(fp.x, 0.04, fp.y), 7, false)
	_plot_point = INTERACTABLE_SCENE.instantiate() as Interactable
	_plot_point.name = "PlotPoint"
	_plot_point.position = Vector3(0, 1.0, fp.y * 0.5 + 0.6)
	add_child(_plot_point)
	_plot_point.interacted.connect(func(_by: Node) -> void: plot_pressed.emit(String(plot.id)))
	_crate_point = INTERACTABLE_SCENE.instantiate() as Interactable
	_crate_point.name = "CratePoint"
	_crate_point.position = Vector3(fp.x * 0.5 - 0.6, 0.9, fp.y * 0.5 - 0.6)
	add_child(_crate_point)
	_crate_point.interacted.connect(func(_by: Node) -> void: crate_pressed.emit(String(plot.id)))
	_content = Node3D.new()
	_content.name = "Content"
	add_child(_content)
	_water_label = Label3D.new()
	_water_label.name = "WaterLabel"
	_water_label.position = Vector3(0, 5.6, 0)
	_water_label.pixel_size = 0.007
	_water_label.font_size = 44
	_water_label.outline_size = 12
	_water_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_water_label.no_depth_test = true
	add_child(_water_label)
	set_water("")
	refresh()


## M11 wet/dry: "" (needs no water / nothing built) | "wet" | "dry" | "full" (dry: the head is full).
## Obvious at a glance: a coloured word above the building.
func set_water(state: String) -> void:
	_water_state = state
	match state:
		"wet":
			_water_label.text = "Watered"
			_water_label.modulate = Color(0.45, 0.75, 1.0)
		"dry":
			_water_label.text = "Dry"
			_water_label.modulate = Color(0.95, 0.6, 0.3)
		"full":
			_water_label.text = "Dry — head is full"
			_water_label.modulate = Color(0.95, 0.45, 0.35)
		_:
			_water_label.text = ""
	_water_label.visible = state != ""


func water_state() -> String:
	return _water_state


func footprint() -> Vector2:
	return FOOTPRINT.get(plot.size, Vector2(6, 6))


func plot_prompt() -> String:
	return _plot_point.prompt_text


func crate_prompt() -> String:
	return _crate_point.prompt_text if _crate_point.visible else ""


func has_crate() -> bool:
	return _crate_point.visible


## What stands here now: &"empty" | &"plan" | &"site" | &"building" (+ plan on a built plot).
func shown() -> String:
	return _last_key


## Redraws from GameState. Cheap when nothing changed. True if what the player sees changed
## (state, crate or progress), so the scene can name every changed plot in town_changed.
func refresh() -> bool:
	var st: Dictionary = GameState.data
	var id: String = String(plot.id)
	var t: Dictionary = st["town"]
	var built: String = TownRules.built_on(st, id)
	var plan: Dictionary = t["plans"].get(id, {})
	var work: Dictionary = t["works"].get(id, {})
	var progress_step: int = 0
	if not work.is_empty():
		var wp: int = TownData.work_points(TownData.building(String(work["building"])))
		progress_step = clampi(int(float(work["progress"]) / float(maxi(wp, 1)) * 4.0), 0, 3)
	var key: String = "%s|%s|%s|%d|%s" % [built, String(plan.get("building", "")), String(work.get("building", "")),
		progress_step, str(plan.get("crate", {}))]
	var prompt: String = _prompt(st, id, built, plan, work)
	var prompt_changed: bool = prompt != _plot_point.prompt_text
	_plot_point.prompt_text = prompt
	_crate_point.visible = not plan.is_empty()
	# No plan, no crate: off the interaction layer and out of focus (M10 review #5).
	_crate_point.collision_layer = Interactable.LAYER_INTERACTABLE if not plan.is_empty() else 0
	if plan.is_empty():
		_crate_point.set_focused(false)
	_crate_point.prompt_text = _crate_text(st, id, plan) if not plan.is_empty() else ""
	if key == _last_key:
		return prompt_changed
	var popped: bool = _last_key != "" and built != "" and not _last_key.begins_with(built + "|")
	_last_key = key
	for c in _content.get_children():
		c.name = String(c.name) + "_old" # freed at the end of the frame; never matched by name
		c.queue_free()
	if built == "" and work.is_empty() and plot.fixed:
		_ruins() # M13: the majlis, broken, not missing (majlis-bonds.md R2.2)
	if built != "":
		var b := _building(TownData.building(built))
		if popped:
			b.scale = Vector3(0.6, 0.6, 0.6)
			b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not work.is_empty():
		_site(TownData.building(String(work["building"])), progress_step)
	if not plan.is_empty():
		_outline(built != "")
		_crate(TownRules.crate_full(st, id))
	return true


func _prompt(st: Dictionary, id: String, built: String, plan: Dictionary, work: Dictionary) -> String:
	if not work.is_empty():
		var b: BuildingDef = TownData.building(String(work["building"]))
		var pct: int = int(100.0 * float(work["progress"]) / float(maxi(TownData.work_points(b), 1)))
		return "Building: %s (%d%%)" % [b.display_name, pct]
	if not plan.is_empty():
		var name_text: String = TownRules.building_name(String(plan["building"]))
		var head: String = ("%s → plan: %s" % [TownRules.building_name(built), name_text]) if built != "" else "Plan: " + name_text
		return ("Waiting: " + name_text) if id in st["town"]["queue"] else head
	if plot.fixed:
		return "The majlis (evenings: go in)" if built != "" else "The ruined majlis (plan its rebuilding)"
	if built != "":
		var n: int = ResidentRules.occupants(st, id).size()
		var lived: String = " (%d live here)" % n if n > 0 else ""
		return TownRules.building_name(built) + lived
	return "Plan a building"


func _crate_text(st: Dictionary, id: String, plan: Dictionary) -> String:
	var b: BuildingDef = TownData.building(String(plan["building"]))
	var have: int = 0
	var total: int = 0
	for item: Variant in b.cost:
		total += int(b.cost[item])
		have += int((plan["crate"] as Dictionary).get(String(item), 0))
	if TownRules.crate_full(st, id):
		return "Site crate: %s — full" % b.display_name
	return "Site crate: %s (%d/%d)" % [b.display_name, have, total]


## A grey-box building: massing by category and size; a wind tower on the wind-tower house.
func _building(b: BuildingDef) -> Node3D:
	var root := Node3D.new()
	root.name = "Building"
	_content.add_child(root)
	var fp: Vector2 = footprint()
	var color: int = int(COLORS.get(b.category, 11))
	if b.category == &"garden":
		for x: float in [-1.0, 1.0]:
			_body(root, "Wall", Vector3(x * (fp.x * 0.5 - 0.2), 0.5, 0), Vector3(0.3, 1.0, fp.y - 0.4), 7)
		_body(root, "WallBack", Vector3(0, 0.5, -fp.y * 0.5 + 0.2), Vector3(fp.x - 0.4, 1.0, 0.3), 7)
		var palms: int = 2 if b.size == &"small" else 5
		for i in palms:
			var px: float = lerpf(-fp.x * 0.3, fp.x * 0.3, float(i) / maxf(palms - 1, 1))
			_cyl(root, "Palm", Vector3(px, 1.8, -0.5 - float(i % 2)), 0.18, 3.6, 1)
			_mesh_box(root, "Fronds", Vector3(px, 3.7, -0.5 - float(i % 2)), Vector3(1.6, 0.25, 1.6), 2, true)
		if b.size == &"large":
			_mesh_box(root, "Arish", Vector3(0, 2.4, fp.y * 0.2), Vector3(fp.x * 0.5, 0.15, 2.5), 5, true)
		return root
	var h: float = {&"small": 3.0, &"medium": 3.6, &"large": 4.2}.get(b.size, 3.0)
	_body(root, "Mass", Vector3(0, h * 0.5, -0.4), Vector3(fp.x - 1.4, h, fp.y - 2.2), color)
	_mesh_box(root, "Door", Vector3(0, 1.0, fp.y * 0.5 - 1.28), Vector3(1.0, 2.0, 0.08), 10, false)
	if b.id == &"house_barjeel":
		_body(root, "Barjeel", Vector3(fp.x * 0.25, h + 1.4, -1.4), Vector3(1.4, 2.8, 1.4), 6)
	if b.category == &"shop":
		_mesh_box(root, "Awning", Vector3(0, 2.4, fp.y * 0.5 - 0.9), Vector3(fp.x - 2.0, 0.1, 1.2), 3, true)
	if b.category == &"workshop":
		_body(root, "Kiln", Vector3(-fp.x * 0.3, 1.0, fp.y * 0.5 - 1.6), Vector3(1.4, 2.0, 1.4), 1)
	if b.category == &"elder_home":
		_mesh_box(root, "Courtyard", Vector3(0, h + 0.2, -0.4), Vector3(fp.x - 2.6, 0.4, fp.y - 3.4), 7, false)
	return root


## M13: the ruined majlis: broken walls at uneven heights, a fallen roof beam, rubble. A community space
## fallen into disrepair, waiting to be rebuilt (cultural care: loss and repair, never spooky).
func _ruins() -> void:
	var fp: Vector2 = footprint()
	var w: float = fp.x - 1.4
	var d: float = fp.y - 2.2
	_body(_content, "RuinWallBack", Vector3(-w * 0.15, 1.0, -0.4 - d * 0.5), Vector3(w * 0.7, 2.0, 0.4), 6)
	_body(_content, "RuinWallLeft", Vector3(-w * 0.5, 0.7, -0.4), Vector3(0.4, 1.4, d * 0.8), 6)
	_body(_content, "RuinWallRight", Vector3(w * 0.5, 0.4, -0.8), Vector3(0.4, 0.8, d * 0.5), 6)
	_body(_content, "RuinFront", Vector3(-w * 0.3, 0.3, -0.4 + d * 0.5), Vector3(w * 0.35, 0.6, 0.4), 6)
	var beam := _body(_content, "FallenBeam", Vector3(0.4, 0.5, -0.6), Vector3(0.3, 0.3, d * 0.9), 1)
	beam.rotation = Vector3(0.35, 0.4, 0.0)
	_mesh_box(_content, "Rubble", Vector3(w * 0.25, 0.2, 0.8), Vector3(1.6, 0.4, 1.2), 11, true)
	_mesh_box(_content, "Rubble2", Vector3(-w * 0.2, 0.15, -1.6), Vector3(1.2, 0.3, 1.0), 6, true)


## Under construction: low walls rising in 4 steps, scaffold poles, a stone pile.
func _site(b: BuildingDef, step: int) -> void:
	var fp: Vector2 = footprint()
	var h: float = 0.4 + 0.6 * float(step)
	var w: float = fp.x - 1.4
	var d: float = fp.y - 2.2
	for side: Array in [[Vector3(0, h * 0.5, -0.4 - d * 0.5), Vector3(w, h, 0.3)], [Vector3(0, h * 0.5, -0.4 + d * 0.5), Vector3(w, h, 0.3)],
			[Vector3(-w * 0.5, h * 0.5, -0.4), Vector3(0.3, h, d)], [Vector3(w * 0.5, h * 0.5, -0.4), Vector3(0.3, h, d)]]:
		_body(_content, "SiteWall", side[0], side[1], int(COLORS.get(b.category, 11)))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_cyl(_content, "Scaffold", Vector3(c.x * (w * 0.5 + 0.4), 1.6, -0.4 + c.y * (d * 0.5 + 0.4)), 0.08, 3.2, 1)
	_mesh_box(_content, "Stones", Vector3(fp.x * 0.5 - 1.0, 0.3, fp.y * 0.5 - 1.2), Vector3(1.2, 0.6, 1.0), 11, true)


## A plan: a pale chalk outline on the lot (dashed: shorter when a building still stands).
func _outline(over_building: bool) -> void:
	var fp: Vector2 = footprint()
	var y: float = 0.06
	var w: float = fp.x - 1.0
	var d: float = fp.y - 1.6
	var c: Node3D = Node3D.new()
	c.name = "Outline"
	_content.add_child(c)
	for s: Array in [[Vector3(0, y, -0.4 - d * 0.5), Vector3(w, 0.04, 0.12)], [Vector3(0, y, -0.4 + d * 0.5), Vector3(w, 0.04, 0.12)],
			[Vector3(-w * 0.5, y, -0.4), Vector3(0.12, 0.04, d)], [Vector3(w * 0.5, y, -0.4), Vector3(0.12, 0.04, d)]]:
		_mesh_box(c, "Chalk", s[0] + Vector3(0, 0.02 if over_building else 0.0, 0), s[1], 11, false)


func _crate(full: bool) -> void:
	var fp: Vector2 = footprint()
	_body(_content, "SiteCrate", Vector3(fp.x * 0.5 - 0.6, 0.35, fp.y * 0.5 - 0.6), Vector3(0.8, 0.7, 0.8), 5 if full else 1)


func _body(parent: Node3D, n: String, pos: Vector3, size: Vector3, color: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = n
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body)
	_mesh_box(body, "Mesh", Vector3.ZERO, size, color, true)
	return body


func _mesh_box(parent: Node3D, n: String, pos: Vector3, size: Vector3, color: int, outline: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, color, outline, GROUP)
	return mi


func _cyl(parent: Node3D, n: String, pos: Vector3, r: float, h: float, color: int) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
	ToonMaterial.apply(mi, PALETTE, color, false, GROUP)
