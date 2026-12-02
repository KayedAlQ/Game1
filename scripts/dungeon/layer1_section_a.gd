extends DungeonField
## Layer 1, section A: "the old market street" (M08 grey-box). Geometry comes from the layout
## (Layer1SectionALayout) through the dungeon kit. FREE BUILDING (M08 playtest): [B] build mode
## places ladders on any cliff, bridges over any short gap and one safe-room door in any wall;
## everything placed is rebuilt from the save. The canal rubble is a fixed brace site. Also: the
## rope back up the Well, a one-time pile of debug supplies (salvage proper arrives in M09), lamps.

const L := preload("res://scripts/dungeon/layer1_section_a_layout.gd")
const SUPPLIES_FLAG: StringName = &"l1a_debug_supplies"
const DEBUG_SUPPLIES: Dictionary = {"old_timber": 8, "rope": 4, "iron_nails": 3, "coral_stone": 3}

var layout: DungeonLayout
var build_mode: BuildMode
var safe_room: SafeRoom
var _buildables: Dictionary = {} ## build id → Buildable
var _structures: Dictionary = {} ## placement id → Node3D
var _materials: Label
var _world: Node3D


func _build_world() -> void:
	layout = L.build()
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_world = world
	DungeonKit.build(layout, world)
	_add_brace(world)
	_add_exit(world)
	var placements: Array = []
	for id: StringName in WorldState.built_in(scene_file_path):
		if DungeonLayout.placement_kind(String(id)) != "":
			placements.append(String(id))
	layout.apply_placements(placements)
	for id: String in placements:
		_spawn_structure(id, false)
	build_mode = BuildMode.new()
	build_mode.name = "BuildMode"
	build_mode.field = self
	build_mode.layout = layout
	add_child(build_mode)
	build_mode.message.connect(show_message)
	build_mode.placed.connect(func(id: String) -> void:
		layout.apply_placements([id])
		_spawn_structure(id, true)
		_refresh_materials())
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


## A placed structure (from build mode or the save). Doors also bring the safe room.
func _spawn_structure(id: String, animate: bool) -> void:
	if _structures.has(id):
		return
	var node: Node3D = DungeonStructures.make(layout, id)
	if node == null:
		return
	_world.add_child(node)
	_structures[id] = node
	if DungeonLayout.placement_kind(id) == "door":
		_add_safe_room(id, node)
	if animate:
		node.scale = Vector3(1.0, 0.05, 1.0)
		create_tween().tween_property(node, "scale", Vector3.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func structure(id: String) -> Node3D:
	return _structures.get(id)


## The door's prompt leads into the (one) safe room of this section.
func _add_safe_room(id: String, door: Node3D) -> void:
	var p: Dictionary = DungeonLayout.parse_placement(id)
	var cell: Vector2i = p["a"]
	var side: Vector2i = p["b"] - p["a"]
	var h: float = float(layout.cells[cell]["h"])
	var front: Vector3 = DungeonLayout.center_of(cell, h) - Vector3(side.x, 0, side.y) * 0.2 + Vector3(0, 0.05, 0)
	var away_yaw: float = atan2(float(side.x), float(side.y)) # facing away from the wall
	if safe_room == null:
		safe_room = SafeRoom.new()
		safe_room.name = "SafeRoom"
		add_child(safe_room)
		adopt_safe_spot(safe_room.camp)
		safe_room.party_menu.changed.connect(func(_ids: Array[String]) -> void:
			show_message("The party: " + ", ".join(Party.members().map(func(c: CharacterDef) -> String: return c.display_name))))
	safe_room.set_return(front, away_yaw)
	var it := Interactable.new()
	it.name = "EnterSafeRoom"
	it.position = Vector3(0, 0.9, 0) - Vector3(side.x, 0, side.y) * 0.4
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = "Enter the safe room"
	door.add_child(it)
	it.interacted.connect(func(by: Node) -> void: safe_room.enter(by as HumaidController, front, away_yaw))


func _any_menu_open() -> bool:
	if build_mode and (build_mode.is_menu_open()):
		return true
	return safe_room != null and safe_room.party_menu.is_open()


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
