extends Node3D
## Grey-box dungeon room for M06: patrolling crawlers, Humaid's hammer strike and the
## field → battle → field round trip. Esc / Start opens the pause menu (Back → boot).
## Defeated enemies stay gone (WorldState); on return from a battle Humaid reappears where he
## stood, briefly invulnerable.

signal back_requested
signal battle_requested(enemy_id: StringName, opening: StringName)

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const GROUP: StringName = &"dungeon"
const HALF: float = 13.0
const RETURN_INVULNERABLE: float = 2.0

const REST_SPOT_POS: Vector3 = Vector3(-3.5, 0.0, 10.5) ## beside the entrance, where Humaid starts

## Tests turn this off and just watch back_requested.
var auto_route: bool = true
var pause_menu: PauseMenu
var _message_tween: Tween
var _battle_started: bool = false
var _rest_spot: RestSpot

@onready var _humaid: HumaidController = %Humaid
@onready var _message: Label = %MessageLabel


func _ready() -> void:
	# Layer 1 look: the town of a generation ago, sunk and rotting → town materials, half-withered
	# (ART_STYLE: dungeons dark and desaturated, one accent: the crawlers' pale eyes).
	ToonMaterial.set_group_withered(GROUP, 0.55)
	_build_world()
	_rest_spot = RestSpot.new()
	_rest_spot.name = "RestSpot"
	_rest_spot.position = REST_SPOT_POS
	add_child(_rest_spot)
	_rest_spot.rested.connect(func() -> void: show_message("You rest by the water jar. Grit restored."))
	_message.modulate.a = 0.0
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.back_requested.connect(_go_back)
	for enemy: FieldEnemy in enemies():
		if WorldState.is_defeated(scene_file_path, enemy.enemy_id):
			remove_child(enemy)
			enemy.free()
			continue
		enemy.set_target(_humaid)
		enemy.engaged.connect(_on_engaged)
	var ret: Dictionary = SceneRouter.take_return(scene_file_path)
	if not ret.is_empty():
		_humaid.global_position = ret["position"]
		_humaid.velocity = Vector3.ZERO
		(_humaid.get_node("Visual") as Node3D).rotation.y = float(ret["yaw"])
		_humaid.reset_physics_interpolation()
		if _humaid.camera_rig:
			_humaid.camera_rig.snap_to_target()
		_humaid.set_invulnerable(RETURN_INVULNERABLE)
		if ret.get("victory", false):
			show_message("Victory!")


func rest_spot() -> RestSpot:
	return _rest_spot


func enemies() -> Array[FieldEnemy]:
	var out: Array[FieldEnemy] = []
	for n: Node in get_children():
		if n is FieldEnemy and not n.is_queued_for_deletion():
			out.append(n)
	return out


func enemy(id: StringName) -> FieldEnemy:
	for e: FieldEnemy in enemies():
		if e.enemy_id == id:
			return e
	return null


func humaid() -> HumaidController:
	return _humaid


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


func _on_engaged(foe: FieldEnemy, opening: StringName) -> void:
	if _battle_started:
		return
	_battle_started = true
	_humaid.input_enabled = false
	_humaid.clear_move_input()
	battle_requested.emit(foe.enemy_id, opening)
	var yaw: float = (_humaid.get_node("Visual") as Node3D).rotation.y
	SceneRouter.start_battle(foe.encounter, opening, foe.enemy_id, scene_file_path,
		_humaid.global_position, yaw)


func show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.0)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)


func _build_world() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	_box(world, "Floor", Vector3(0, -0.2, 0), Vector3(26, 0.4, 26), 7) # mud-brick, withered
	_box(world, "WallN", Vector3(0, 1.75, -HALF - 0.25), Vector3(26.5, 3.5, 0.5), 6)
	_box(world, "WallS", Vector3(0, 1.75, HALF + 0.25), Vector3(26.5, 3.5, 0.5), 6)
	_box(world, "WallW", Vector3(-HALF - 0.25, 1.75, 0), Vector3(0.5, 3.5, 26), 6)
	_box(world, "WallE", Vector3(HALF + 0.25, 1.75, 0), Vector3(0.5, 3.5, 26), 6)
	# Line-of-sight play: low walls (block sight, 1.2 m) and a tall divider.
	_box(world, "LowWallA", Vector3(-5, 0.6, -2), Vector3(5, 1.2, 0.5), 6)
	_box(world, "LowWallB", Vector3(6, 0.6, 1), Vector3(0.5, 1.2, 5), 6)
	_box(world, "Divider", Vector3(2, 1.5, -8), Vector3(0.6, 3, 6), 6)
	for p: Vector2 in [Vector2(-8, -8), Vector2(8, -10), Vector2(-9, 5), Vector2(4, 4), Vector2(-2, -5)]:
		var pillar := StaticBody3D.new()
		pillar.name = "Pillar"
		pillar.position = Vector3(p.x, 1.75, p.y)
		pillar.collision_layer = 1
		pillar.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.5
		shape.height = 3.5
		cs.shape = shape
		pillar.add_child(cs)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.5
		cm.height = 3.5
		mi.mesh = cm
		pillar.add_child(mi)
		world.add_child(pillar)
		ToonMaterial.apply(mi, PALETTE, 7, true, GROUP)


func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, index: int) -> StaticBody3D:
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
	ToonMaterial.apply(mi, PALETTE, index, false, GROUP)
	return body
