class_name CameraRig
extends Node3D
## Third-person orbit camera: soft follow, SpringArm3D collision, zoom steps, recentre.
## Node chain: CameraRig (position follows target) → Yaw → Pitch → SpringArm3D → Camera3D.

const FOLLOW_RATE: float = 10.0
const FOLLOW_OFFSET: Vector3 = Vector3(0.0, 1.5, 0.0)
const MOUSE_SENSITIVITY: float = 0.0018 ## rad per pixel (M03 playtest: 0.003 was too fast)
const STICK_RATE: float = 1.6 ## rad/s at full deflection (was 2.5)
const PITCH_MIN: float = deg_to_rad(-60.0)
const PITCH_MAX: float = deg_to_rad(20.0)
const ZOOM_MIN: float = 2.0
const ZOOM_MAX: float = 7.0
const ZOOM_STEP: float = 0.5
const ZOOM_SMOOTH: float = 10.0
const RECENTER_TIME: float = 0.25

@export var target: Node3D:
	set(v):
		target = v
		_exclude_target()
		if is_inside_tree() and target:
			global_position = target.global_position + FOLLOW_OFFSET

## Multiplier on look speed (settings menu in M25).
@export_range(0.25, 2.0, 0.05) var look_sensitivity: float = 1.0

var _zoom_target: float = 4.5
var _tween: Tween

@onready var _yaw: Node3D = $Yaw
@onready var _pitch: Node3D = $Yaw/Pitch
@onready var _arm: SpringArm3D = $Yaw/Pitch/SpringArm3D
@onready var _camera: Camera3D = $Yaw/Pitch/SpringArm3D/Camera3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF # moved per frame in _process
	_pitch.rotation.x = deg_to_rad(-20.0)
	_zoom_target = _arm.spring_length
	_exclude_target()
	if target:
		global_position = target.global_position + FOLLOW_OFFSET


func _process(delta: float) -> void:
	if target:
		# Follow the INTERPOLATED transform: the body moves at the physics rate (60 Hz) but we
		# render at the monitor rate (e.g. 120 Hz); raw global_position would stutter.
		var goal: Vector3 = target.get_global_transform_interpolated().origin + FOLLOW_OFFSET
		global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW_RATE * delta))
	var stick := Vector2(
		Input.get_axis("cam_left", "cam_right"),
		Input.get_axis("cam_down", "cam_up"))
	if stick != Vector2.ZERO:
		add_look(-stick.x * STICK_RATE * look_sensitivity * delta, stick.y * STICK_RATE * look_sensitivity * delta)
	_arm.spring_length = lerpf(_arm.spring_length, _zoom_target, 1.0 - exp(-ZOOM_SMOOTH * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		add_look(-rel.x * MOUSE_SENSITIVITY * look_sensitivity, -rel.y * MOUSE_SENSITIVITY * look_sensitivity)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("cam_zoom_in"):
		set_zoom(_zoom_target - ZOOM_STEP)
	elif event.is_action_pressed("cam_zoom_out"):
		set_zoom(_zoom_target + ZOOM_STEP)
	elif event.is_action_pressed("cam_recenter"):
		recenter()


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Rotates the view (radians). Positive pitch looks up. Pitch is clamped. Used by mouse + stick + tests.
func add_look(delta_yaw: float, delta_pitch: float) -> void:
	_yaw.rotation.y = wrapf(_yaw.rotation.y + delta_yaw, -PI, PI)
	_pitch.rotation.x = clampf(_pitch.rotation.x + delta_pitch, PITCH_MIN, PITCH_MAX)


func set_zoom(distance: float) -> void:
	_zoom_target = clampf(distance, ZOOM_MIN, ZOOM_MAX)


func zoom_target() -> float:
	return _zoom_target


func spring_length() -> float:
	return _arm.spring_length


func pitch() -> float:
	return _pitch.rotation.x


func yaw() -> float:
	return _yaw.rotation.y


func camera() -> Camera3D:
	return _camera


## Actual camera distance from the pivot (shortened when the spring arm hits geometry).
func current_distance() -> float:
	return _arm.get_hit_length()


## Swings the view behind the target's facing.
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


func _exclude_target() -> void:
	if _arm == null:
		return
	_arm.clear_excluded_objects()
	if target is CollisionObject3D:
		_arm.add_excluded_object((target as CollisionObject3D).get_rid())
