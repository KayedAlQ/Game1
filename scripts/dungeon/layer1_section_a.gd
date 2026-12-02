extends DungeonField
## Layer 1, section A: "the old market street" (M08 grey-box). Geometry comes from the layout
## (Layer1SectionALayout) through the dungeon kit; on top: four build sites (rope bridge over the
## chasm, brace for the canal rubble, ladder from the canal, rest spot in the junction), the rope
## back up the Well, a one-time pile of debug supplies (salvage proper arrives in M09) and lamps.

const L := preload("res://scripts/dungeon/layer1_section_a_layout.gd")
const SUPPLIES_FLAG: StringName = &"l1a_debug_supplies"
const DEBUG_SUPPLIES: Dictionary = {"old_timber": 8, "rope": 4, "iron_nails": 3, "coral_stone": 3}

var layout: DungeonLayout
var _buildables: Dictionary = {} ## build id → Buildable
var _materials: Label


func _build_world() -> void:
	layout = L.build()
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	DungeonKit.build(layout, world)
	_add_bridge(world)
	_add_brace(world)
	_add_ladder(world)
	_add_rest_spot(world)
	_add_exit(world)
	_add_supplies(world)
	_add_lamps(world)
	_add_materials_hud()


func buildable(id: StringName) -> Buildable:
	return _buildables.get(id)


func materials_text() -> String:
	return _materials.text if _materials else ""


## What is built here, for DungeonLayout paths.
func built() -> Dictionary:
	return WorldState.built_in(scene_file_path)


# --- build sites -------------------------------------------------------------------------

func _site(world: Node3D, id: StringName, def_path: String, at: Vector3, built_part: Node3D,
		unbuilt_part: Node3D = null, site_offset: Vector3 = Vector3.ZERO, ghost: Vector3 = Vector3.ZERO) -> Buildable:
	var b := Buildable.new()
	b.name = String(id)
	b.def = load(def_path) as BuildableDef
	b.build_id = id
	b.scene_key = scene_file_path
	b.position = at
	b.built_part = built_part
	b.unbuilt_part = unbuilt_part
	b.site_offset = site_offset
	b.ghost_size = ghost
	world.add_child(b)
	b.message.connect(show_message)
	b.built.connect(func(_id: StringName) -> void: _refresh_materials())
	_buildables[id] = b
	return b


## Rope bridge over the chasm (x −2..2, z −12..−6), deck at street level.
func _add_bridge(world: Node3D) -> void:
	var part := Node3D.new()
	part.name = "Bridge"
	DungeonKit.box(part, "Deck", Vector3(0, -0.1, 0), Vector3(4, 0.2, 6), DungeonKit.WOOD_COLOR, true, true)
	for s in [-1.0, 1.0]:
		DungeonKit.box(part, "Rope", Vector3(2.05 * s, 0.55, 0), Vector3(0.1, 1.1, 6), DungeonKit.ROPE_COLOR, true, false)
		for z in [-3.0, 3.0]:
			DungeonKit.box(part, "Post", Vector3(2.05 * s, 0.6, z), Vector3(0.2, 1.2, 0.2), DungeonKit.WOOD_COLOR, false, true)
	_site(world, L.BRIDGE, "res://data/buildables/rope_bridge.tres", Vector3(0, 0, -9), part, null,
		Vector3(0, 0.9, 4.0)) # the prompt stands on the junction side of the chasm


## Rubble choking the canal (x 10..16, z −30..−28); braced = a timber frame, way open.
func _add_brace(world: Node3D) -> void:
	var rubble := Node3D.new()
	rubble.name = "Rubble"
	DungeonKit.box(rubble, "RubbleBlock", Vector3(0, 1.25, 0), Vector3(6, 2.5, 2), DungeonKit.RUBBLE_COLOR, true, false)
	for i in 4:
		DungeonKit.box(rubble, "Stone", Vector3(-2.2 + i * 1.5, 2.6 + 0.2 * (i % 2), 0.2 * (i % 3)),
			Vector3(1.2, 0.6, 1.0), DungeonKit.STAIR_COLOR, false, true)
	var frame := Node3D.new()
	frame.name = "Frame"
	for s in [-1.0, 1.0]:
		DungeonKit.box(frame, "Post", Vector3(2.7 * s, 1.4, 0), Vector3(0.3, 2.8, 0.3), DungeonKit.WOOD_COLOR, false, true)
	DungeonKit.box(frame, "Lintel", Vector3(0, 2.9, 0), Vector3(5.8, 0.3, 0.4), DungeonKit.WOOD_COLOR, false, true)
	_site(world, L.BRACE, "res://data/buildables/brace.tres", Vector3(13, -3, -29), frame, rubble,
		Vector3(0, 0.9, -2.0)) # the prompt stands on the lower-street side


## Ladder from the canal up into the junction (cliff face at x = 10, z = −5).
func _add_ladder(world: Node3D) -> void:
	var ladder := LadderClimb.make(Vector3(1.2, -3, 0), Vector3(-1.2, 0, 0), Vector3(0.15, 0, 0))
	_site(world, L.LADDER, "res://data/buildables/ladder.tres", Vector3(10, 0, -5), ladder, null,
		Vector3(1.2, -2.1, 0)) # built from the canal (below)


## Rest spot in a corner of the junction: built = a safe spot (rest, save, way home).
func _add_rest_spot(world: Node3D) -> void:
	var spot := SafeSpot.new()
	spot.name = "RestSpot"
	spot.title = "Rest spot"
	var stones := Node3D.new()
	stones.name = "Stones"
	for i in 3:
		DungeonKit.box(stones, "Stone", Vector3(-0.6 + i * 0.6, 0.15, 0.3 * (i % 2)), Vector3(0.4, 0.3, 0.4),
			DungeonKit.STAIR_COLOR, false, false)
	var b := _site(world, L.REST, "res://data/buildables/rest_spot.tres", L.REST_SITE, spot, stones,
		Vector3(0, 0.9, 0), Vector3(1.6, 1.0, 1.2))
	if b.is_built():
		adopt_safe_spot(spot)
	b.built.connect(func(_id: StringName) -> void: adopt_safe_spot(spot))


# --- the way out, supplies, lamps ---------------------------------------------------------

func _add_exit(world: Node3D) -> void:
	var rope := MeshInstance3D.new()
	rope.name = "WellRope"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = 14.0
	rope.mesh = cm
	rope.position = L.WELL_EXIT + Vector3(0, 7.0, 0)
	world.add_child(rope)
	ToonMaterial.apply(rope, DungeonKit.PALETTE, DungeonKit.ROPE_COLOR, true, &"rest")
	var it := Interactable.new()
	it.name = "WellExit"
	it.position = L.WELL_EXIT + Vector3(0, 0.9, 0)
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = "Climb up the Well (ends the day's trip)"
	world.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: climb_out())


func _add_supplies(world: Node3D) -> void:
	if GameState.get_flag(SUPPLIES_FLAG, false):
		return
	var crate := DungeonKit.box(world, "SuppliesCrate", L.SUPPLIES + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.9),
		DungeonKit.WOOD_COLOR, true, true)
	var it := Interactable.new()
	it.name = "Supplies"
	it.position = L.SUPPLIES + Vector3(0, 1.1, 0)
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = "Take the salvage (debug supplies)"
	world.add_child(it)
	it.interacted.connect(func(_by: Node) -> void: take_supplies(crate, it))


func take_supplies(crate: Node, it: Node) -> void:
	if GameState.get_flag(SUPPLIES_FLAG, false):
		return
	for id: String in DEBUG_SUPPLIES:
		Inventory.add(id, int(DEBUG_SUPPLIES[id]))
	GameState.set_flag(SUPPLIES_FLAG, true)
	show_message("Salvage: %s." % BuildRules.cost_text(DEBUG_SUPPLIES))
	_refresh_materials()
	for n: Node in [crate, it]:
		if n and is_instance_valid(n):
			n.queue_free()


func _add_lamps(world: Node3D) -> void:
	for p: Vector3 in [Vector3(2, 2.6, 24), Vector3(-6, 2.6, -1), Vector3(-12, -0.4, -35), Vector3(13, -0.4, 6),
			Vector3(-24, 2.6, -12), Vector3(0, 2.6, -15)]:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color(1.0, 0.72, 0.42)
		light.light_energy = 1.4
		light.omni_range = 9.0
		light.shadow_enabled = false
		world.add_child(light)
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		lamp.mesh = sm
		lamp.position = p
		world.add_child(lamp)
		ToonMaterial.apply(lamp, DungeonKit.PALETTE, 11, false, &"rest") # cream, never withered


func _add_materials_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 39
	add_child(layer)
	_materials = Label.new()
	_materials.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_materials.offset_top = -78.0
	_materials.offset_bottom = -50.0
	_materials.offset_left = 16.0
	_materials.add_theme_font_size_override("font_size", 20)
	_materials.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_materials.add_theme_constant_override("outline_size", 6)
	layer.add_child(_materials)
	_refresh_materials()


func _refresh_materials() -> void:
	if _materials == null:
		return
	var inv: Dictionary = {}
	for id: String in ["old_timber", "rope", "iron_nails", "coral_stone"]:
		inv[id] = Inventory.count(id)
	_materials.text = "Materials: " + BuildRules.cost_text(inv)
