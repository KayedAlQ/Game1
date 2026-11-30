extends Node3D
## GTX 980 baseline: ~150k triangles in ~400 meshes, one shadowed directional light.
## Budget from docs/MASTER_PLAN.md §5.1.
## Keys: O = toggle orbit / fixed camera pose, S = toggle shadows, F3 = overlay, Esc = back.
## Measure the colour pass with shadows OFF + fixed pose; shadows ON is the stress case.

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const GRID: int = 20 # 20 x 20 = 400 mesh instances
const SPACING: float = 2.5
const ORBIT_SPEED: float = 0.15
const FIXED_ANGLE: float = 0.8

var orbiting: bool = true
var _angle: float = FIXED_ANGLE
var _sphere: SphereMesh
var _instances: int = 0
@onready var _camera: Camera3D = $Camera3D
@onready var _sun: DirectionalLight3D = $Sun


func _ready() -> void:
	_sphere = SphereMesh.new()
	_sphere.radial_segments = 16
	_sphere.rings = 12 # ~384 triangles each → ~154k total
	var colors: Array[Color] = [Color("#e0a458"), Color("#c8553d"), Color("#3a9e8f"), Color("#f2d27a")]
	var mats: Array[StandardMaterial3D] = []
	for c in colors:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		mats.append(m)
	var half: float = (GRID - 1) * SPACING * 0.5
	for x in GRID:
		for z in GRID:
			var mi := MeshInstance3D.new()
			mi.mesh = _sphere
			mi.material_override = mats[(x + z) % mats.size()]
			mi.position = Vector3(x * SPACING - half, 0.6, z * SPACING - half)
			add_child(mi)
			_instances += 1
	_update_camera()


func _process(delta: float) -> void:
	if orbiting:
		_angle += delta * ORBIT_SPEED
	_update_camera()


func _update_camera() -> void:
	var r: float = 40.0
	_camera.position = Vector3(cos(_angle) * r, 18.0, sin(_angle) * r)
	_camera.look_at(Vector3.ZERO, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		SceneRouter.go_to(BOOT_SCENE)
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_O:
				orbiting = not orbiting
				if not orbiting:
					_angle = FIXED_ANGLE
			KEY_S:
				_sun.shadow_enabled = not _sun.shadow_enabled


## Short status for the overlay.
func mode_text() -> String:
	return "Camera %s · Shadows %s  [O] [S]" % ["orbit" if orbiting else "fixed", "on" if _sun.shadow_enabled else "off"]


## Generated sphere triangles (excludes the ground): one shared mesh × instance count.
func triangle_count() -> int:
	@warning_ignore("integer_division")
	var per_mesh: int = _sphere.get_faces().size() / 3 # each face = 3 vertices
	return per_mesh * _instances


func instance_count() -> int:
	return _instances
