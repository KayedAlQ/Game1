extends Node3D
## GTX 980 baseline: ~150k triangles in ~400 meshes, one shadowed directional light,
## orbiting camera. Budget from docs/MASTER_PLAN.md §5.1. Esc returns to boot.

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const GRID: int = 20 # 20 x 20 = 400 mesh instances
const SPACING: float = 2.5
const ORBIT_SPEED: float = 0.15

var _angle: float = 0.0
@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 16
	sphere.rings = 12 # ~384 triangles each → ~154k total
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
			mi.mesh = sphere
			mi.material_override = mats[(x + z) % mats.size()]
			mi.position = Vector3(x * SPACING - half, 0.6, z * SPACING - half)
			add_child(mi)
	_update_camera()


func _process(delta: float) -> void:
	_angle += delta * ORBIT_SPEED
	_update_camera()


func _update_camera() -> void:
	var r: float = 40.0
	_camera.position = Vector3(cos(_angle) * r, 18.0, sin(_angle) * r)
	_camera.look_at(Vector3.ZERO, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		SceneRouter.go_to(BOOT_SCENE)


## Total triangle count of generated meshes (for tests and the overlay note).
func triangle_count() -> int:
	var total: int = 0
	for child in get_children():
		if child is MeshInstance3D:
			total += (child.mesh as Mesh).get_faces().size() / 3
	return total
