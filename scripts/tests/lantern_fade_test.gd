extends Node3D
## Render test: a lantern (omni light, range 3 m) over the ground, seen from above (8 m view).
## The lantern must be IN VIEW (the renderer culls lights outside the frustum). Pixels outside
## the range circle (radius 3 m = 0.375 of view height; checked from 0.42) must match lantern-off
## exactly: local lights fade to zero (M02 review #1).

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")

@export var lantern: bool = true


func _ready() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	ground.mesh = plane
	add_child(ground)
	ToonMaterial.apply(ground, PALETTE, 11, false, &"lantern_fade_test")

	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.4, 0.4, 0.6)
	env.environment.ambient_light_energy = 0.3
	add_child(env)

	if lantern:
		var omni := OmniLight3D.new()
		omni.light_color = Color(1.0, 0.75, 0.4)
		omni.light_energy = 2.0
		omni.omni_range = 3.0
		omni.position = Vector3(0, 1, 0)
		add_child(omni)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 8.0
	add_child(cam)
	cam.global_position = Vector3(0.0, 10, 0)
	cam.look_at(Vector3(0.0, 0, 0), Vector3.FORWARD)
