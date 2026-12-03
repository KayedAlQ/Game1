class_name CameraRig
extends Node3D
## Third-person orbit camera: soft follow, wall collision resolved EVERY RENDER FRAME, zoom
## steps, recentre. Node chain: CameraRig (pivot) → Yaw → Pitch → Camera3D (at local +Z = boom).
##
## M03 review #3/#4: SpringArm3D resolved collision on physics ticks (60 Hz) while the view
## rotates at render rate (120 Hz), so a frame could swing the old boom length into a wall.
## Now the boom is swept in _process with a sphere sized to the camera's near-plane corners,
## and a pivot that lags into geometry falls back to the target's head.

const FOLLOW_RATE: float = 10.0
const FOLLOW_OFFSET: Vector3 = Vector3(0.0, 1.5, 0.0)
const MOUSE_SENSITIVITY: float = 0.0018 ## rad per screen pixel (M03 playtest: 0.003 was too fast)
const STICK_RATE: float = 1.6 ## rad/s at full deflection (was 2.5)
const PITCH_MIN: float = deg_to_rad(-60.0)
const PITCH_MAX: float = deg_to_rad(20.0)
const ZOOM_MIN: float = 2.0
const ZOOM_MAX: float = 7.0
const ZOOM_STEP: float = 0.5
const ZOOM_SMOOTH: float = 10.0
const RECENTER_TIME: float = 0.25
const CLEARANCE: float = 0.08 ## extra gap kept between the near plane and walls
const WORLD_MASK: int = 1

@export var target: Node3D:
	set(v):
		target = v
		if is_inside_tree() and target:
			global_position = _target_pivot()

## Multiplier on look speed (settings menu in M25).
@export_range(0.25, 2.0, 0.05) var look_sensitivity: float = 1.0

var _length: float = 4.5 ## smoothed boom length (zoom)
var _zoom_target: float = 4.5
var _distance: float = 4.5 ## actual boom length after collision
var _tween: Tween
var _probe := SphereShape3D.new()

## The pointer mode, through a seam (headless Godot can't capture the mouse; tests swap these).
var mouse_mode_get: Callable = func() -> int: return Input.mouse_mode
var mouse_mode_set: Callable = func(m: int) -> void: Input.mouse_mode = m as Input.MouseMode
## True while a menu/battle has the pointer we freed; we take it back when exploring resumes.
var _freed_for_menu: bool = false

@onready var _yaw: Node3D = $Yaw
@onready var _pitch: Node3D = $Yaw/Pitch
@onready var _camera: Camera3D = $Yaw/Pitch/Camera3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # moved per frame in _process
	_pitch.rotation.x = deg_to_rad(-20.0)
	if target:
		global_position = _target_pivot()
	_update_boom()
	InputMode.changed.connect(_on_input_mode_changed)


## M12 playtest 2 ("nothing is clicking" on the quarter board): a menu opened while the camera had
## the mouse captured never got clicks. Any menu or battle now gets a free pointer; the camera takes
## it back when exploring resumes, but only if it had it before.
func _on_input_mode_changed(mode: StringName) -> void:
	if mode != InputMode.EXPLORE:
		if int(mouse_mode_get.call()) == Input.MOUSE_MODE_CAPTURED:
			mouse_mode_set.call(Input.MOUSE_MODE_VISIBLE)
			_freed_for_menu = true
	elif _freed_for_menu:
		_freed_for_menu = false
		capture_mouse()


func _process(delta: float) -> void:
	if target:
		# Follow the INTERPOLATED transform: the body moves at 60 Hz, we render at e.g. 120 Hz.
		global_position = global_position.lerp(_target_pivot(), 1.0 - exp(-FOLLOW_RATE * delta))
	var stick := Vector2.ZERO
	if InputMode.is_explore():
		stick = Vector2(Input.get_axis("cam_left", "cam_right"), Input.get_axis("cam_down", "cam_up"))
	if stick != Vector2.ZERO:
		user_look(-stick.x * STICK_RATE * look_sensitivity * delta, stick.y * STICK_RATE * look_sensitivity * delta)
	_length = lerpf(_length, _zoom_target, 1.0 - exp(-ZOOM_SMOOTH * delta))
	_update_boom()


func _unhandled_input(event: InputEvent) -> void:
	if not InputMode.is_explore():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative: unaffected by window size / stretch (review #5).
		var rel: Vector2 = (event as InputEventMouseMotion).screen_relative
		user_look(-rel.x * MOUSE_SENSITIVITY * look_sensitivity, -rel.y * MOUSE_SENSITIVITY * look_sensitivity)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		capture_mouse()
		get_viewport().set_input_as_handled() # this click only grabs the mouse (M06 review #9)
	elif event.is_action_pressed("cam_zoom_in"):
		set_zoom(_zoom_target - ZOOM_STEP)
	elif event.is_action_pressed("cam_zoom_out"):
		set_zoom(_zoom_target + ZOOM_STEP)
	elif event.is_action_pressed("cam_recenter"):
		recenter()


func _exit_tree() -> void:
	if InputMode.changed.is_connected(_on_input_mode_changed):
		InputMode.changed.disconnect(_on_input_mode_changed)
	release_mouse()


func capture_mouse() -> void:
	mouse_mode_set.call(Input.MOUSE_MODE_CAPTURED)


## Returns true if the mouse was captured (and is now released).
func release_mouse() -> bool:
	if int(mouse_mode_get.call()) == Input.MOUSE_MODE_CAPTURED:
		mouse_mode_set.call(Input.MOUSE_MODE_VISIBLE)
		return true
	return false


## Player look input (mouse/stick): cancels an in-progress recenter, then rotates.
func user_look(delta_yaw: float, delta_pitch: float) -> void:
	if _tween and _tween.is_running():
		_tween.kill()
	add_look(delta_yaw, delta_pitch)


## Rotates the view (radians). Positive pitch looks up. Pitch is clamped.
func add_look(delta_yaw: float, delta_pitch: float) -> void:
	_yaw.rotation.y = wrapf(_yaw.rotation.y + delta_yaw, -PI, PI)
	_pitch.rotation.x = clampf(_pitch.rotation.x + delta_pitch, PITCH_MIN, PITCH_MAX)


func set_zoom(distance: float) -> void:
	_zoom_target = clampf(distance, ZOOM_MIN, ZOOM_MAX)


func zoom_target() -> float:
	return _zoom_target


## Desired boom length (zoom), before collision.
func spring_length() -> float:
	return _length


func pitch() -> float:
	return _pitch.rotation.x


func yaw() -> float:
	return _yaw.rotation.y


func camera() -> Camera3D:
	return _camera


## Actual camera distance from the pivot after collision.
func current_distance() -> float:
	return _distance


## Teleport support: jump straight to the target (no follow lag) with a collision-safe boom.
func snap_to_target() -> void:
	if target:
		global_position = _target_pivot()
	_update_boom()


## Swings the view behind the target's facing. Manual look cancels it.
func recenter() -> void:
	if target == null:
		return
	var visual := target.get_node_or_null("Visual") as Node3D
	var goal: float = visual.global_rotation.y if visual else target.global_rotation.y
	var from: float = _yaw.rotation.y
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void: _yaw.rotation.y = lerp_angle(from, goal, t), 0.0, 1.0, RECENTER_TIME)


func _target_pivot() -> Vector3:
	var origin: Vector3 = target.get_global_transform_interpolated().origin if target.is_inside_tree() else target.position
	return origin + FOLLOW_OFFSET


## Sweeps the camera sphere from the pivot along the boom and places the camera at the
## first safe point. Same frame, same pose: no stale physics-tick result.
func _update_boom() -> void:
	if not is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_probe.radius = _near_plane_radius() + CLEARANCE
	var exclude: Array[RID] = []
	if target is CollisionObject3D:
		exclude.append((target as CollisionObject3D).get_rid())
	# A pivot that lagged into geometry would make the sweep start inside a wall: snap it out.
	if target and _overlaps(space, global_position, exclude):
		global_position = _target_pivot()
	var boom_dir: Vector3 = _pitch.global_basis.z.normalized()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform = Transform3D(Basis(), global_position)
	q.motion = boom_dir * _length
	q.collision_mask = WORLD_MASK
	q.exclude = exclude
	var res: PackedFloat32Array = space.cast_motion(q)
	var safe: float = res[0] if res.size() > 0 else 1.0
	_distance = _length * clampf(safe, 0.0, 1.0)
	_camera.position = Vector3(0.0, 0.0, _distance)


func _overlaps(space: PhysicsDirectSpaceState3D, at: Vector3, exclude: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _probe
	q.transform = Transform3D(Basis(), at)
	q.collision_mask = WORLD_MASK
	q.exclude = exclude
	return not space.intersect_shape(q, 1).is_empty()


## Radius of the sphere enclosing the near-plane rectangle (tracks FOV and aspect).
func _near_plane_radius() -> float:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = size.x / maxf(size.y, 1.0)
	var half_h: float = _camera.near * tan(deg_to_rad(_camera.fov) * 0.5)
	return half_h * sqrt(1.0 + aspect * aspect)
