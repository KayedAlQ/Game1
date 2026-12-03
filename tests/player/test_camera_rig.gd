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


# --- M03 Codex review regressions ---

func _wall(pos: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	wall.add_child(cs)
	wall.position = pos
	add_child_autofree(wall)


func _camera_inside_geometry() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.05
	q.shape = s
	q.transform = Transform3D(Basis(), rig.camera().global_position)
	q.collision_mask = 1
	return not rig.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func test_orbit_into_wall_between_physics_ticks_stays_clear() -> void:
	# Review #3: the boom must be resolved at RENDER rate, not on the next physics tick.
	_wall(Vector3(2.0, 1.5, 0), Vector3(0.5, 20, 20)) # wall 2 m to the side
	await wait_physics_frames(3)
	rig.user_look(PI / 2.0, 0.0) # boom starts along +Z; +90° swings it to +X, into the wall
	rig._process(1.0 / 120.0) # one render frame, no physics tick in between
	assert_false(_camera_inside_geometry(), "camera never inside the wall")
	assert_lt(rig.current_distance(), 2.0, "boom already shortened this frame")


func test_pivot_inside_geometry_falls_back_to_target() -> void:
	# Review #3: follow lag can drag the pivot through a corner.
	_wall(Vector3(0, 1.5, 0), Vector3(1.0, 1.0, 1.0)) # a block right where the lagging pivot sits
	target.global_position = Vector3(0, 0, -3)
	rig._process(1.0 / 120.0)
	assert_false(_camera_inside_geometry(), "camera not inside geometry")


func test_manual_look_cancels_recenter() -> void:
	# Review #5.
	var t := Node3D.new()
	add_child_autofree(t)
	rig.target = t
	rig.recenter()
	rig.user_look(1.0, 0.0)
	var yaw_after_look: float = rig.yaw()
	await wait_seconds(0.35)
	assert_almost_eq(rig.yaw(), yaw_after_look, 0.01, "recenter didn't drag the view back")


# M12 playtest 2 ("I can't look through the tabs, nothing is clicking"): a menu opened while the
# camera had the mouse captured left the pointer captured, so clicks never reached the menu.
# The rig now frees the pointer when any menu/battle takes input and takes it back afterwards.
func test_a_menu_frees_the_captured_mouse_and_gives_it_back() -> void:
	var mode: Array[int] = [Input.MOUSE_MODE_CAPTURED]
	rig.mouse_mode_get = func() -> int: return mode[0]
	rig.mouse_mode_set = func(m: int) -> void: mode[0] = m
	var token: int = InputMode.push(InputMode.MENU)
	assert_eq(mode[0], Input.MOUSE_MODE_VISIBLE, "pointer freed for the menu")
	InputMode.release(token)
	assert_eq(mode[0], Input.MOUSE_MODE_CAPTURED, "camera has the mouse again after the menu")


func test_a_menu_opened_with_a_free_pointer_leaves_it_free() -> void:
	var mode: Array[int] = [Input.MOUSE_MODE_VISIBLE]
	rig.mouse_mode_get = func() -> int: return mode[0]
	rig.mouse_mode_set = func(m: int) -> void: mode[0] = m
	var token: int = InputMode.push(InputMode.MENU)
	InputMode.release(token)
	assert_eq(mode[0], Input.MOUSE_MODE_VISIBLE, "not captured just because a menu closed")
