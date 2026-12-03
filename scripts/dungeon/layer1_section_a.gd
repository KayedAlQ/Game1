extends DungeonField
## Layer 1, section A: "the old market street" (M08 grey-box). Geometry comes from the layout
## (Layer1SectionALayout) through the dungeon kit. FREE BUILDING (M08 playtest): [B] build mode
## places ladders on any cliff, bridges over any short gap and one safe-room door in any wall;
## everything placed is rebuilt from the save. The canal rubble is a fixed brace site. Also: the
## rope back up the Well, a one-time pile of debug supplies (salvage proper arrives in M09), lamps.

const L := preload("res://scripts/dungeon/layer1_section_a_layout.gd")
const SUPPLIES_FLAG: StringName = &"l1a_debug_supplies"
const DEBUG_SUPPLIES: Dictionary = {"old_timber": 8, "rope": 4, "iron_nails": 3, "coral_stone": 3}
const POTTER: String = "khalfan" ## People id: lost → sheltered (in your shelter) → home (M12 resident)
## Placeholder lines until the story pass; warm, plain, Gulf-flavoured.
const POTTER_LINES: Array[String] = [
	"Khalfan: Humaid? Maitha's little brother? You've grown a beard since I last scolded you.",
	"Khalfan: I came down for my kiln tools. The street turned itself around, and I've walked in circles since morning.",
	"Khalfan: You found the way through? Thank you, son. Is there somewhere safe I could wait?",
]
const POTTER_NO_SHELTER: String = "Khalfan: Build somewhere safe for an old man to wait, and I'll come up with you."
const POTTER_SHELTERED: String = "Khalfan: A shelter? Bless your hands. I'll wait there until you go up."
const CHESTS: Dictionary = {
	"l1a_nest_chest": {"old_timber": 3, "iron_nails": 3, "coral_stone": 2},
	"l1a_loft_chest": {"rope": 2, "old_timber": 3, "coral_stone": 2},
}

var layout: DungeonLayout
var build_mode: BuildMode
var safe_room: SafeRoom
var rooms: Dictionary = {} ## room kind → PocketRoom (one of each per area)
var _buildables: Dictionary = {} ## build id → Buildable
var _structures: Dictionary = {} ## placement id → Node3D
var _materials: Label
var _world: Node3D
var _rails: Dictionary = {} ## rail key → rail body (a new ladder removes its rail)
var _potter_line: int = 0


func _build_world() -> void:
	layout = L.build()
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_world = world
	# Saved placements are untrusted: validated and canonicalised BEFORE any geometry, so a ladder
	# can open its rail and nothing invalid is ever spawned (M08 review #1).
	var saved: Array = []
	for id: StringName in WorldState.built_in(scene_file_path):
		if DungeonLayout.placement_kind(String(id)) != "":
			saved.append(String(id))
	if WorldState.is_built(scene_file_path, L.BRACE):
		layout.set_braced(L.BRACE) # before placements: a saved ladder may stand on the braced rubble
	var placements: Array[String] = layout.apply_placements(saved)
	_rails = DungeonKit.build(layout, world)
	_add_brace(world)
	_add_exit(world)
	_add_coffee_house(world)
	_add_potter(world)
	_add_chest(world, "l1a_nest_chest", L.NEST_CHEST)
	_add_chest(world, "l1a_loft_chest", L.LOFT_CHEST)
	# Blueprints: sketch each hand-made room to be able to build one like it (M08 playtest 2).
	_add_sketch(world, "maqha", Vector3(L.COFFEE_HOUSE.get_center().x + 2.5, 1.0, L.COFFEE_HOUSE.get_center().y - 2.0))
	_add_sketch(world, "shelter", Vector3(L.PEOPLE_ROOM.end.x - 2.0, 1.0, L.PEOPLE_ROOM.end.y - 1.6)) # by the doorway
	_add_sketch(world, "pit", L.NEST_CHEST + Vector3(3.0, 1.0, 1.0))
	_add_sketch(world, "store", L.LOFT_CHEST + Vector3(2.5, 1.0, 1.5))
	for id: String in placements:
		_spawn_structure(id, false)
	build_mode = BuildMode.new()
	build_mode.name = "BuildMode"
	build_mode.field = self
	build_mode.layout = layout
	add_child(build_mode)
	build_mode.message.connect(show_message)
	build_mode.placed.connect(func(id: String) -> void:
		_spawn_structure(id, true)
		_refresh_materials())
	_add_supplies(world)
	_add_salvage(world)
	_add_lamps(world)
	_add_room_signs(world)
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
	var site := _site(world, L.BRACE, "res://data/buildables/brace.tres", Vector3(13, -3, -29), frame, rubble,
		Vector3(0, 0.9, -2.0)) # the prompt stands on the lower-street side
	site.built.connect(func(_id: StringName) -> void: layout.set_braced(L.BRACE)) # ladders may go on it now


## A placed structure (from build mode or the save). Doors also bring the safe room.
func _spawn_structure(id: String, animate: bool) -> void:
	if _structures.has(id):
		return
	var node: Node3D = DungeonStructures.make(layout, id)
	if node == null:
		return
	if DungeonLayout.placement_kind(id) == "ladder":
		var p: Dictionary = DungeonLayout.parse_placement(id)
		var rail: Node = _rails.get(DungeonLayout.rail_key(p["b"], p["a"] - p["b"]))
		if rail and is_instance_valid(rail):
			rail.queue_free() # the ladder replaces this stretch of rail (M08 review #5)
	_world.add_child(node)
	_structures[id] = node
	if DungeonLayout.is_room_kind(DungeonLayout.placement_kind(id)):
		_add_room(DungeonLayout.placement_kind(id), id, node)
	if animate:
		node.scale = Vector3(1.0, 0.05, 1.0)
		create_tween().tween_property(node, "scale", Vector3.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func structure(id: String) -> Node3D:
	return _structures.get(id)


## A room's door: its prompt leads into the room (one of each kind per area).
func _add_room(kind: String, id: String, door: Node3D) -> void:
	var p: Dictionary = DungeonLayout.parse_placement(id)
	var cell: Vector2i = p["a"]
	var side: Vector2i = p["b"] - p["a"]
	var h: float = float(layout.cells[cell]["h"])
	var front: Vector3 = DungeonLayout.center_of(cell, h) - Vector3(side.x, 0, side.y) * 0.2 + Vector3(0, 0.05, 0)
	var away_yaw: float = atan2(float(side.x), float(side.y)) # facing away from the wall
	var room: PocketRoom = rooms.get(kind)
	if room == null:
		room = BuiltRooms.make(kind, scene_file_path)
		add_child(room)
		rooms[kind] = room
		if room is SafeRoom:
			safe_room = room
			adopt_safe_spot(safe_room.camp)
			safe_room.party_menu.changed.connect(func(_ids: Array[String]) -> void:
				show_message("The party: " + ", ".join(Party.members().map(func(c: CharacterDef) -> String: return c.display_name))))
		elif room is PitRoom:
			(room as PitRoom).fight_requested.connect(func() -> void:
				start_room_battle(load("res://data/encounters/crawlers_two.tres") as EncounterDef))
	room.set_return(front, away_yaw)
	var it := Interactable.new()
	it.name = "EnterRoom"
	it.position = Vector3(0, 0.9, 0) - Vector3(side.x, 0, side.y) * 0.4
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = "Enter the " + room.title.to_lower()
	door.add_child(it)
	var sign := PocketRoom.sign_label(room.title, 64)
	sign.position = Vector3(0, 3.0, 0) - Vector3(side.x, 0, side.y) * 0.08
	sign.rotation.y = atan2(-float(side.x), -float(side.y)) # faces away from the wall
	door.add_child(sign)
	it.interacted.connect(func(by: Node) -> void: room.enter(by as HumaidController, front, away_yaw))


func room(kind: String) -> PocketRoom:
	return rooms.get(kind)


func can_open_bag() -> bool:
	return super() and not (build_mode and build_mode.is_placing())


func _any_menu_open() -> bool:
	if build_mode and (build_mode.is_menu_open()):
		return true
	return safe_room != null and safe_room.party_menu.is_open()


## "Sketch this room": learn its blueprint (build one like it anywhere, through a wall door).
## A blueprint you can see from across the room (M08 playtest 4: "can't find the shelter
## blueprint" — the bare prompt only showed up when you were right next to it): a drafting stand
## with a blue sheet, a soft blue glow and a floating "Room sketch" label. The prompt hides the room's
## name until it is sketched (Kayed 2026-12-03, design/gdd/dungeon-building.md R6).
func _add_sketch(world: Node3D, kind: String, at: Vector3) -> void:
	if Blueprints.known(kind):
		return
	var marker := Node3D.new()
	marker.name = "BlueprintMarker_" + kind
	marker.position = at - Vector3(0, 1.0, 0)
	world.add_child(marker)
	DungeonKit.box(marker, "Stand", Vector3(0, 0.45, 0), Vector3(0.1, 0.9, 0.1), DungeonKit.WOOD_COLOR, false, true)
	var sheet := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.03, 0.5)
	sheet.mesh = bm
	sheet.position = Vector3(0, 0.95, 0)
	sheet.rotation.x = -0.5
	marker.add_child(sheet)
	ToonMaterial.apply(sheet, DungeonKit.PALETTE, 3, true, &"rest") # teal: the blueprint
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.45, 0.8, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 3.5
	glow.position = Vector3(0, 1.4, 0)
	marker.add_child(glow)
	var label := Label3D.new()
	label.text = "Room sketch" # player text says "room sketch" (Kayed 2026-12-03)
	label.font_size = 48
	label.pixel_size = 0.006
	label.outline_size = 14
	label.modulate = Color(0.6, 0.9, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.9, 0)
	marker.add_child(label)
	var bob := label.create_tween().set_loops()
	bob.tween_property(label, "position:y", 2.05, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(label, "position:y", 1.9, 0.9).set_trans(Tween.TRANS_SINE)
	var it := _look(world, "Sketch_" + kind, at, "Sketch this room (room sketch: %s)" % BuildMode.MYSTERY, "") # name hidden until sketched
	it.interacted.connect(func(_by: Node) -> void: sketch(kind, it))


func sketch(kind: String, it: Node = null) -> void:
	if Blueprints.learn(kind):
		show_message("You sketch the room. Room sketch: %s — build one with [B] → Rooms." % Blueprints.NAMES[kind])
	for n: Node in [it, get_node_or_null("World/BlueprintMarker_" + kind)]:
		if n and is_instance_valid(n):
			n.queue_free()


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
	var given: Dictionary = Inventory.give(DEBUG_SUPPLIES)
	GameState.set_flag(SUPPLIES_FLAG, true)
	show_message("Salvage: %s." % Inventory.given_text(given))
	_refresh_materials()
	for n: Node in [crate, it]:
		if n and is_instance_valid(n):
			n.queue_free()


func _add_lamps(world: Node3D) -> void:
	for p: Vector3 in [Vector3(2, 2.6, 24), Vector3(-6, 2.6, -1), Vector3(-12, -0.4, -35), Vector3(13, -0.4, 6),
			Vector3(-24, 2.6, -12), Vector3(0, 2.6, -15), Vector3(-12, 2.4, 24), Vector3(-32, 2.4, -12),
			Vector3(-8, -0.8, -47), Vector3(-6, 5.4, 12)]:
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


# --- fun rooms (M08 playtest) -------------------------------------------------------------

func _look(world: Node3D, node_name: String, at: Vector3, prompt: String, text: String) -> Interactable:
	var it := Interactable.new()
	it.name = node_name
	it.position = at
	var cs := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	cs.shape = sphere
	it.add_child(cs)
	it.prompt_text = prompt
	world.add_child(it)
	if text != "":
		it.interacted.connect(func(_by: Node) -> void: show_message(text))
	return it


## The old coffee house of a generation ago: benches along the walls, a brazier with the dallah,
## and one thing wrong — its back door opens onto sand.
func _add_coffee_house(world: Node3D) -> void:
	var r: Rect2 = L.COFFEE_HOUSE
	var c: Vector3 = Vector3(r.get_center().x, 0, r.get_center().y)
	for z in [r.position.y + 0.6, r.end.y - 0.6]: # low benches along two walls
		DungeonKit.box(world, "Bench", Vector3(c.x, 0.25, z), Vector3(r.size.x - 1.0, 0.5, 0.9), 1, true, true)
	DungeonKit.box(world, "Brazier", c + Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.9), 10, true, true)
	var pot := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.18
	cm.height = 0.4
	pot.mesh = cm
	pot.position = c + Vector3(0, 0.8, 0)
	world.add_child(pot)
	ToonMaterial.apply(pot, DungeonKit.PALETTE, 5, true, &"rest") # brass dallah, the one warm thing
	for i in 4:
		DungeonKit.box(world, "Cup", c + Vector3(-0.6 + i * 0.4, 0.55, 0.6), Vector3(0.08, 0.08, 0.08), 11, false, false)
	# The wrong door: a frame in the west wall, filled with packed sand.
	DungeonKit.box(world, "SandDoor", Vector3(r.position.x + 0.15, 1.1, c.z), Vector3(0.3, 2.2, 1.4), 0, true, false)
	_look(world, "Dallah", c + Vector3(0, 1.0, 1.2), "Look at the coffee pot",
		"The dallah is still warm. Nobody has poured from it in thirty years.")
	_look(world, "SandDoorLook", Vector3(r.position.x + 1.2, 1.0, c.z), "Open the back door",
		"It opens onto packed sand, right up to the lintel. The street outside sank further than this room did.")
	_look(world, "Benches", Vector3(c.x - 2.5, 0.9, r.end.y - 1.4), "Sit a moment",
		"A game of dominoes lies on the bench, abandoned mid-game. You leave the tiles where they are.")
	# M12: an old drawing of the Well quarter (a hidden checklist goal). Never a religious object and
	# never from a grave (cultural care): a coffee-house drawing of the street as it used to be.
	DungeonKit.box(world, "OldDrawing", Vector3(c.x + 2.5, 1.6, r.position.y + 0.12), Vector3(1.3, 0.9, 0.06), 11, true, false)
	var drawing := _look(world, "OldDrawingLook", Vector3(c.x + 2.5, 1.2, r.position.y + 1.5), "Look at the old drawing", "")
	drawing.interacted.connect(func(_by: Node) -> void: look_at_old_drawing())


## The old drawing (M12): reveals a hidden goal on the Well quarter's checklist.
const OLD_DRAWING_FLAG: StringName = &"found_old_drawing_palms"


func look_at_old_drawing() -> void:
	if bool(GameState.get_flag(OLD_DRAWING_FLAG, false)):
		show_message("The drawing of the Well quarter: date palms on both sides of the street.")
		return
	GameState.set_flag(OLD_DRAWING_FLAG, true)
	show_message("A charcoal drawing of the Well quarter, long ago: date palms on both sides of the street. A new goal is on the quarter's checklist.")


## Khalfan the potter, lost down here. Talking walks through his lines; then he heads home.
func _add_potter(world: Node3D) -> void:
	if People.state(POTTER) != People.LOST:
		return
	var npc := Node3D.new()
	npc.name = "Khalfan"
	npc.position = L.POTTER
	world.add_child(npc)
	var body := DungeonKit.box(npc, "Body", Vector3(0, 0.75, 0), Vector3(0.6, 1.5, 0.45), 6, true, true) # kandura
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	head.mesh = sm
	head.position = Vector3(0, 1.72, 0)
	npc.add_child(head)
	ToonMaterial.apply(head, DungeonKit.PALETTE, 6, true, &"rest") # ghutra
	var it := _look(world, "TalkKhalfan", L.POTTER + Vector3(0, 1.0, 0), "Talk to Khalfan", "")
	it.ignore_bodies = [body] # his own body must not hide his prompt
	it.interacted.connect(func(_by: Node) -> void: talk_to_potter(npc, it))


func talk_to_potter(npc: Node, it: Node) -> void:
	if People.state(POTTER) != People.LOST:
		return
	if _potter_line < POTTER_LINES.size():
		show_message(POTTER_LINES[_potter_line])
		_potter_line += 1
		return
	if not rooms.has("shelter"):
		show_message(POTTER_NO_SHELTER) # he waits here until there's a shelter
		return
	People.set_state(POTTER, People.SHELTERED)
	show_message(POTTER_SHELTERED)
	(rooms["shelter"] as ShelterRoom).refresh_people()
	for n: Node in [npc, it]:
		if n and is_instance_valid(n):
			n.queue_free()


func potter_found() -> bool:
	return People.state(POTTER) != People.LOST


## A one-time chest of materials.
func _add_chest(world: Node3D, id: String, at: Vector3) -> void:
	if GameState.get_flag(StringName(id), false):
		return
	var box := DungeonKit.box(world, "Chest_" + id, at + Vector3(0, 0.35, 0), Vector3(1.0, 0.7, 0.7), 1, true, true)
	var it := _look(world, "Open_" + id, at + Vector3(0, 1.0, 0.9), "Open the chest", "")
	it.ignore_bodies = [box]
	it.interacted.connect(func(_by: Node) -> void: open_chest(id, box, it))


func open_chest(id: String, box: Node, it: Node) -> void:
	if GameState.get_flag(StringName(id), false):
		return
	var loot: Dictionary = CHESTS[id]
	var given: Dictionary = Inventory.give(loot) # what doesn't fit goes to the storeroom
	GameState.set_flag(StringName(id), true)
	show_message("Inside: %s." % Inventory.given_text(given))
	_refresh_materials()
	for n: Node in [box, it]:
		if n and is_instance_valid(n):
			n.queue_free()


## Placeholder signs over the hand-made rooms' doorways, so each room reads at a glance.
func _add_room_signs(world: Node3D) -> void:
	for sgn: Array in [
			["Old coffee house", Vector3(-6.1, 2.9, 23), PI * 0.5],
			["Old workshop", Vector3(-26.1, 2.9, -13), PI * 0.5],
			["Crawler nest", Vector3(-9, -0.2, -40.1), 0.0],
			["Storeroom loft", Vector3(-2.1, 5.2, 12), PI * 0.5]]:
		var l := PocketRoom.sign_label(sgn[0], 56)
		l.position = sgn[1]
		l.rotation.y = sgn[2]
		world.add_child(l)


## Salvage piles (M09): they come back every in-game week.
func _add_salvage(world: Node3D) -> void:
	for row: Array in L.SALVAGE:
		var n := SalvageNode.new()
		n.name = "Salvage_" + String(row[0])
		n.node_id = StringName(row[0])
		n.item = row[1]
		n.amount = row[2]
		n.scene_key = scene_file_path
		n.position = row[3]
		world.add_child(n)
		n.picked.connect(func(_item: String, _n: int) -> void: _refresh_materials())


func salvage(id: String) -> SalvageNode:
	return get_node_or_null("World/Salvage_" + id) as SalvageNode
