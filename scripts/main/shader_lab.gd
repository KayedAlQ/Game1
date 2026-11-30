extends Node3D
## Shader lab: every town palette colour on toon-shaded primitives, with outlines,
## a moving sun and a Withered slider. Keys: L = pause light, Esc = back to boot.

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const SPACING: float = 2.2

@export var withered: float = 0.0:
	set(v):
		withered = clampf(v, 0.0, 1.0)
		_apply_withered()
@export var outlines: bool = true:
	set(v):
		outlines = v
		_apply_outlines()
@export var light_moving: bool = true

var _materials: Array[ShaderMaterial] = []
var _outlined: Array[ShaderMaterial] = [] # materials that should carry an outline
var _sun_angle: float = 0.6

@onready var _sun: DirectionalLight3D = $Sun
@onready var _withered_slider: HSlider = %WitheredSlider
@onready var _outline_check: CheckBox = %OutlineCheck
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_build_ground()
	_build_shapes()
	_withered_slider.value = withered
	_withered_slider.value_changed.connect(func(v: float) -> void: withered = v)
	_outline_check.button_pressed = outlines
	_outline_check.toggled.connect(func(on: bool) -> void: outlines = on)
	_back_button.pressed.connect(func() -> void: SceneRouter.go_to(BOOT_SCENE))
	_apply_withered()
	_apply_outlines()
	_update_sun()


func _process(delta: float) -> void:
	if light_moving:
		_sun_angle += delta * 0.25
		_update_sun()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		SceneRouter.go_to(BOOT_SCENE)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_L:
		light_moving = not light_moving


func mode_text() -> String:
	return "Outlines %s · Withered %.2f · Light %s  [L]" % ["on" if outlines else "off", withered, "moving" if light_moving else "paused"]


func _update_sun() -> void:
	_sun.rotation = Vector3(deg_to_rad(-45.0), _sun_angle, 0.0)


func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 24)
	ground.mesh = plane
	var mat: ShaderMaterial = ToonMaterial.make(PALETTE, 0, false) # sand, never outlined
	ground.material_override = mat
	_materials.append(mat)
	add_child(ground)


func _build_shapes() -> void:
	var count: int = PALETTE.get_width()
	var meshes: Array[Mesh] = [_sphere(), _capsule(), _box()]
	for i in count:
		for row in meshes.size():
			var mi := MeshInstance3D.new()
			mi.mesh = meshes[row]
			var mat: ShaderMaterial = ToonMaterial.make(PALETTE, i, outlines)
			mi.material_override = mat
			mi.position = Vector3((i - (count - 1) * 0.5) * SPACING, 1.0, (row - 1) * 3.0)
			add_child(mi)
			_materials.append(mat)
			_outlined.append(mat)


func _apply_withered() -> void:
	for m in _materials:
		ToonMaterial.set_withered(m, withered)


func _apply_outlines() -> void:
	for m in _outlined:
		ToonMaterial.set_outline(m, outlines)


func _sphere() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.8
	m.height = 1.6
	return m


func _capsule() -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = 0.6
	m.height = 2.0
	return m


func _box() -> Mesh:
	# Rounded box stand-in: a low-segment sphere squashed reads like a bevelled block,
	# and has smooth normals so the inverted hull has no gaps.
	var m := SphereMesh.new()
	m.radius = 0.85
	m.height = 1.3
	m.radial_segments = 8
	m.rings = 4
	return m
