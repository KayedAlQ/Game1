extends Node3D
## Grey-box courtyard for M03: walk/run, steps, ramps, camera collision and two interactables.
## Esc or Start (pause): release the mouse if captured, otherwise go back to boot (review #7).

signal back_requested

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const INTERACTABLE_SCENE: PackedScene = preload("res://scenes/components/interactable.tscn")
const GROUP: StringName = &"courtyard"
const HALF: float = 15.0

## Tests turn this off and just watch back_requested.
var auto_route: bool = true
var _message_tween: Tween

@onready var _message: Label = %MessageLabel


func _ready() -> void:
	_build_world()
	_message.modulate.a = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			return
		back_requested.emit()
		if auto_route:
			SceneRouter.go_to(BOOT_SCENE)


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
	_interactable(Vector3(0, 0.9, 0), "Look down the Well", "The Well is deep. Something echoes far below...")
	# Crate.
	_box(world, "Crate", Vector3(-5, 0.4, 2), Vector3(0.8, 0.8, 0.8), 7, true)
	_interactable(Vector3(-5, 0.9, 2), "Inspect the crate", "A sealed crate. The lid won't budge.")


func _interactable(pos: Vector3, prompt: String, message: String) -> void:
	var it := INTERACTABLE_SCENE.instantiate() as Interactable
	it.prompt_text = prompt
	it.position = pos
	add_child(it)
	it.interacted.connect(func(_by: Node) -> void: show_message(message))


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
