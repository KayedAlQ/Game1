extends Node3D
## Grey-box courtyard for M03: walk/run, steps, ramps, camera collision and two interactables.
## Esc or Start (pause): release the mouse and open the pause menu (Resume · Save · Load · Back).
## Save/load (M04): Humaid's position + facing and the crate flag are written on
## EventBus.before_save and re-applied on EventBus.state_loaded.

signal back_requested
signal well_entered ## went down the Well (to the dungeon)

const CRATE_FLAG: StringName = &"courtyard_crate_inspected"

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"courtyard"
const HALF: float = 15.0

## Tests turn this off and just watch back_requested.
var auto_route: bool = true
var pause_menu: PauseMenu
var _message_tween: Tween
var _crate: Interactable
const HOME_SAFE_SPOT: Vector3 = Vector3(4.0, 0.0, 4.0) ## stand-in for Humaid's home
const DUNGEON_SCENE: String = "res://scenes/dungeon/layer_1/section_a.tscn" ## Layer 1 (M08)
const WELL_POINT_HEIGHT: float = 1.3 ## rim top is 0.9

@onready var _message: Label = %MessageLabel


func _ready() -> void:
	(%Humaid as HumaidController).strike_enabled = false # no hammer swings in town
	_build_world()
	var home := SafeSpot.new()
	home.name = "SafeSpot"
	home.title = "Home"
	home.town_exit = false
	home.position = HOME_SAFE_SPOT
	add_child(home)
	_message.modulate.a = 0.0
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.back_requested.connect(_go_back)
	EventBus.before_save.connect(_on_before_save)
	EventBus.state_loaded.connect(_on_state_loaded)
	_refresh_crate()
	# Arriving from elsewhere with a place to stand (a load made in another scene, M07 fix).
	var ret: Dictionary = SceneRouter.take_return(scene_file_path)
	if not ret.is_empty():
		_place_humaid(ret["position"], float(ret["yaw"]))
		if ret.get("loaded", false):
			show_message("Loaded.")
	add_child(CalendarHud.new())
	add_child(InventoryScreen.new())
	if auto_route:
		Calendar.ensure_rewind_point() # a new game always has a week start to wake up at


## Down the Well: only in the morning (a trip takes the day; Kayed 2026-12-03).
func go_down_the_well() -> void:
	var why: String = Calendar.can_do(&"dungeon")
	if why != "":
		show_message(why)
		return
	well_entered.emit()
	if auto_route:
		SceneRouter.fade_to(DUNGEON_SCENE)


func _place_humaid(pos: Vector3, yaw: float) -> void:
	var h: HumaidController = %Humaid
	h.global_position = pos
	h.velocity = Vector3.ZERO
	(h.get_node("Visual") as Node3D).rotation.y = yaw
	h.reset_physics_interpolation()
	if h.camera_rig:
		h.camera_rig.snap_to_target()


func _unhandled_input(event: InputEvent) -> void:
	if pause_menu.is_open():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_menu.open()


func _go_back() -> void:
	back_requested.emit()
	if auto_route:
		SceneRouter.go_to(BOOT_SCENE)


## Crate: first time sets a flag; afterwards it remembers (persists through save/load).
func inspect_crate() -> void:
	if GameState.get_flag(CRATE_FLAG, false):
		show_message("You've already checked this crate. Still sealed.")
	else:
		GameState.set_flag(CRATE_FLAG, true)
		show_message("A sealed crate. The lid won't budge. (Remembered: try Save, then Load.)")
	_refresh_crate()


func crate_prompt() -> String:
	return _crate.prompt_text if _crate else ""


func _refresh_crate() -> void:
	if _crate:
		_crate.prompt_text = "Inspect the crate (done)" if GameState.get_flag(CRATE_FLAG, false) else "Inspect the crate"


func _on_before_save() -> void:
	var p: Vector3 = %Humaid.global_position
	var visual := %Humaid.get_node("Visual") as Node3D
	GameState.data["player"] = {
		"scene": scene_file_path,
		"position": [p.x, p.y, p.z],
		"yaw": visual.rotation.y,
	}


func _on_state_loaded() -> void:
	var player: Dictionary = GameState.data.get("player", {})
	var saved_scene: String = str(player.get("scene", ""))
	if saved_scene != "" and saved_scene != scene_file_path:
		if auto_route:
			SceneRouter.resume_saved() # saved somewhere else (e.g. a dungeon safe spot)
		return
	if str(player.get("scene", "")) == scene_file_path and player.get("position") is Array:
		var pos: Array = player["position"]
		if pos.size() == 3:
			var h: HumaidController = %Humaid
			# Apply position AND facing first, then reset interpolation, then snap the camera
			# (M04 review #9) so nothing blends from the pre-load pose.
			h.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
			h.velocity = Vector3.ZERO
			(h.get_node("Visual") as Node3D).rotation.y = float(player.get("yaw", 0.0))
			h.reset_physics_interpolation()
			if h.camera_rig:
				h.camera_rig.snap_to_target()
	_refresh_crate()


func show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(1.5)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)


func _build_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	# Floor and perimeter.
	_box(world, "Floor", Vector3(0, -0.2, 0), Vector3(30, 0.4, 30), 0)
	_box(world, "WallN", Vector3(0, 1.5, -HALF - 0.25), Vector3(30.5, 3, 0.5), 7)
	_box(world, "WallS", Vector3(0, 1.5, HALF + 0.25), Vector3(30.5, 3, 0.5), 7)
	_box(world, "WallW", Vector3(-HALF - 0.25, 1.5, 0), Vector3(0.5, 3, 30), 7)
	_box(world, "WallE", Vector3(HALF + 0.25, 1.5, 0), Vector3(0.5, 3, 30), 7)
	# Low wall to test camera collision.
	_box(world, "LowWall", Vector3(8, 0.6, 5), Vector3(5, 1.2, 0.5), 7)
	# Four 0.2 m steps up to a 0.8 m platform.
	_box(world, "Platform", Vector3(10, 0.4, -10), Vector3(6, 0.8, 6), 7)
	for i in 4:
		var top: float = 0.2 * (i + 1)
		_box(world, "Step%d" % i, Vector3(10, top * 0.5, -7.0 + 0.4 * (4 - i) - 0.2), Vector3(3, top, 0.4), 7)
	# Ramps (low end toward +Z): 20 degrees walkable, 55 degrees too steep.
	_ramp(world, "Ramp20", Vector3(-10, 0, -8), 6.0, 20.0)
	_ramp(world, "Ramp55", Vector3(-10, 0, 8), 4.0, 55.0)
	# Pillars.
	for p: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(0, -10)]:
		_cylinder(world, "Pillar", Vector3(p.x, 1.5, p.y), 0.4, 3.0, 1, false)
	# The Well.
	_cylinder(world, "Well", Vector3(0, 0.45, 0), 1.2, 0.9, 6, true)
	# The focus point sits ABOVE the rim: on the rim, Humaid's line-of-sight ray hit the well's
	# own collider and the Well could never be focused (M07 playtest).
	var well := _interactable(Vector3(0, WELL_POINT_HEIGHT, 0), "Go down the Well", "")
	well.interacted.connect(func(_by: Node) -> void: go_down_the_well())
	# Crate.
	_box(world, "Crate", Vector3(-5, 0.4, 2), Vector3(0.8, 0.8, 0.8), 7, true)
	_crate = _interactable(Vector3(-5, 0.9, 2), "Inspect the crate", "")
	_crate.interacted.connect(func(_by: Node) -> void: inspect_crate())


func _interactable(pos: Vector3, prompt: String, message: String) -> Interactable:
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	it.prompt_text = prompt
	it.position = pos
	add_child(it)
	if message != "":
		it.interacted.connect(func(_by: Node) -> void: show_message(message))
	return it


func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, index: int, outline: bool = false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	body.add_child(mi)
	parent.add_child(body)
	ToonMaterial.apply(mi, PALETTE, index, outline, GROUP)
	return body


func _cylinder(parent: Node3D, node_name: String, pos: Vector3, radius: float, height: float, index: int, outline: bool) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = radius
	cs.height = height
	shape.shape = cs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	mi.mesh = cm
	body.add_child(mi)
	parent.add_child(body)
	ToonMaterial.apply(mi, PALETTE, index, outline, GROUP)


## A slab whose low end sits at floor level at `base` + half length toward +Z.
func _ramp(parent: Node3D, node_name: String, base: Vector3, length: float, degrees: float) -> void:
	var thick: float = 0.3
	var a: float = deg_to_rad(degrees)
	var body := _box(parent, node_name, Vector3(base.x, length * 0.5 * sin(a) - thick * 0.5 * cos(a), base.z), Vector3(4, thick, length), 7)
	body.rotation.x = a
