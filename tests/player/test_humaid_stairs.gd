extends GutTest
## Regression (M03 playtest): stairs were sometimes "tough the first time". Approaching the
## courtyard stairs from rest at 0/15/30/45° while walking AND running must always reach the
## 0.8 m platform. Before the fix, 2 of these 8 got stuck at the bottom.

const COURTYARD := preload("res://scenes/main/courtyard_test.tscn")
const STAIRS_TOP := Vector3(10, 0, -9) # stairs run toward -Z up to the platform at z ≈ -7..-13


func _climb(angle_deg: float, run: bool) -> float:
	var scene: Node = COURTYARD.instantiate()
	add_child_autofree(scene)
	var humaid: HumaidController = scene.find_children("*", "HumaidController", true, false)[0]
	humaid.camera_rig = null
	var a: float = deg_to_rad(angle_deg)
	humaid.global_position = Vector3(10 + sin(a) * 3.0, 0.05, -5.0 + cos(a) * 2.0)
	var dir: Vector3 = STAIRS_TOP - humaid.global_position
	dir.y = 0.0
	dir = dir.normalized()
	humaid.set_move_input(Vector2(dir.x, -dir.z), run)
	for i in 240: # 4 s
		await wait_physics_frames(1)
		if humaid.global_position.y > 0.75:
			break
	humaid.clear_move_input()
	await wait_physics_frames(10)
	assert_true(humaid.is_on_floor(), "grounded after the climb (angle %d, run %s)" % [angle_deg, run])
	return humaid.global_position.y


func test_stairs_from_every_angle_walking() -> void:
	for ang in [0.0, 15.0, 30.0, 45.0]:
		assert_gt(await _climb(ang, false), 0.75, "walk at %d° reaches the platform" % ang)


func test_stairs_from_every_angle_running() -> void:
	for ang in [0.0, 15.0, 30.0, 45.0]:
		assert_gt(await _climb(ang, true), 0.75, "run at %d° reaches the platform" % ang)
