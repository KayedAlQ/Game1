extends Node3D
## Render test: an outlined sphere (exaggerated hull width) seen ONLY via its shadow.
## The camera looks straight down at where the shadow falls; the sphere is out of frame.
## Outlines on vs off must produce the same shadow (the hull must not cast shadows).

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")

@export var outlines: bool = true
@export var hull_width: float = 0.35


func _ready() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	ground.mesh = plane
	add_child(ground)
	ToonMaterial.apply(ground, PALETTE, 11, false, &"outline_shadow_test") # cream: shadows read clearly

	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	ball.mesh = sphere
	ball.position = Vector3(0, 3, 0)
	add_child(ball)
	ToonMaterial.apply(ball, PALETTE, 1, outlines, &"outline_shadow_test")
	var out: ShaderMaterial = ToonMaterial.outline_material(PALETTE, 1, &"outline_shadow_test")
	out.set_shader_parameter("width", hull_width)
	out.set_shader_parameter("width_max", hull_width)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-35.0), 0, 0) # shadow lands ~4.3 m toward -Z
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.15
	sun.shadow_normal_bias = 2.5
	add_child(sun)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.0
	add_child(cam)
	cam.global_position = Vector3(0, 10, -4.3)
	cam.look_at(Vector3(0, 0, -4.3), Vector3.FORWARD)
