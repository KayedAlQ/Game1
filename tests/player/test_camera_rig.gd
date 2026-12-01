extends GutTest
## CameraRig: spring-arm collision, look clamping, zoom clamping.

const RIG: PackedScene = preload("res://scenes/player/camera_rig.tscn")

var target: Node3D
var rig: CameraRig


func before_each() -> void:
	target = Node3D.new()
	add_child_autofree(target)
	rig = RIG.instantiate() as CameraRig
	rig.target = target
	add_child_autofree(rig)


func test_open_space_reaches_full_length() -> void:
	await wait_physics_frames(5)
	assert_almost_eq(rig.current_distance(), rig.spring_length(), 0.3, "unobstructed")


func test_wall_shortens_arm() -> void:
	# Default yaw 0: the arm points toward +Z (and up). Wall 1.5 m behind the pivot.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(20, 20, 0.5)
	cs.shape = shape
	wall.add_child(cs)
	wall.position = Vector3(0, 1.5, 2.0)
	add_child_autofree(wall)
	await wait_physics_frames(5)
	assert_lt(rig.current_distance(), rig.spring_length() - 0.5, "camera pulled in by wall")


func test_pitch_is_clamped() -> void:
	rig.add_look(0.0, 100.0)
	assert_almost_eq(rig.pitch(), CameraRig.PITCH_MAX, 0.0001, "upper clamp")
	rig.add_look(0.0, -100.0)
	assert_almost_eq(rig.pitch(), CameraRig.PITCH_MIN, 0.0001, "lower clamp")


func test_yaw_follows_look() -> void:
	rig.add_look(0.5, 0.0)
	assert_almost_eq(rig.yaw(), 0.5, 0.0001)


func test_zoom_is_clamped() -> void:
	rig.set_zoom(100.0)
	assert_eq(rig.zoom_target(), CameraRig.ZOOM_MAX)
	rig.set_zoom(-1.0)
	assert_eq(rig.zoom_target(), CameraRig.ZOOM_MIN)
