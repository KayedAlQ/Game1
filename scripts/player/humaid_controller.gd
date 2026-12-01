class_name HumaidController
extends CharacterBody3D
## Humaid: camera-relative walk/run on CharacterBody3D, step-up assist, interaction focus.
## All speed/turn rules come from Locomotion; this node only feeds it and applies physics.

signal interacted_with(target: Interactable)

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const STEP_HEIGHT: float = 0.3 ## largest ledge climbed automatically
const STEP_PROBE: float = 0.1 ## how far ahead to look for a ledge

@export var camera_rig: CameraRig

var input_enabled: bool = true

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _override_input: Vector2 = Vector2.ZERO
var _use_override: bool = false
var _override_run: bool = false
var _focused: Interactable

@onready var _visual: Node3D = $Visual
@onready var _interaction: Area3D = $InteractionArea


func _ready() -> void:
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(46.0)
	_style(%Body, 0)
	_style(%Head, 11)
	_style(%Hammer, 7)
	_style(%Nose, 7)


## TEST HOOK: overrides device input until clear_move_input() (x = right, y = forward).
func set_move_input(v: Vector2, run: bool = false) -> void:
	_override_input = v
	_override_run = run
	_use_override = true


func clear_move_input() -> void:
	_override_input = Vector2.ZERO
	_override_run = false
	_use_override = false


func focused_interactable() -> Interactable:
	return _focused


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if input_enabled:
		input = _override_input if _use_override \
			else Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	var yaw: float = camera_rig.yaw() if camera_rig else 0.0
	var dir: Vector3 = Locomotion.input_to_direction(input, yaw)
	var running: bool = input_enabled and (_override_run if _use_override else Input.is_action_pressed("run"))
	var target_vel: Vector3 = dir.normalized() * Locomotion.target_speed(dir.length(), running)
	var horizontal: Vector3 = Locomotion.step_velocity(velocity, target_vel, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	if is_on_floor() and horizontal.length_squared() > 0.01:
		_try_step_up(horizontal.normalized() * STEP_PROBE)
	move_and_slide()
	_visual.rotation.y = Locomotion.turn_toward(_visual.rotation.y, dir, delta)
	_update_focus()


func _unhandled_input(event: InputEvent) -> void:
	if input_enabled and _focused and event.is_action_pressed("interact"):
		var target: Interactable = _focused
		target.interact(self)
		interacted_with.emit(target)


## If a short ledge blocks `probe`, lift the body onto it (the capsule's round base can't slide up 0.2 m risers).
func _try_step_up(probe: Vector3) -> void:
	var t: Transform3D = global_transform
	if not test_move(t, probe):
		return
	var up := Vector3.UP * STEP_HEIGHT
	if test_move(t, up):
		return
	var raised: Transform3D = t.translated(up)
	if test_move(raised, probe):
		return
	var res := KinematicCollision3D.new()
	if not test_move(raised.translated(probe), Vector3.DOWN * (STEP_HEIGHT + 0.05), res):
		return
	if res.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var rise: float = STEP_HEIGHT - res.get_travel().length()
	if rise > 0.001:
		global_position.y += rise


func _update_focus() -> void:
	var best: Interactable = null
	var best_d: float = INF
	for area: Area3D in _interaction.get_overlapping_areas():
		var it := area as Interactable
		if it == null:
			continue
		var d: float = global_position.distance_squared_to(it.global_position)
		if d < best_d:
			best_d = d
			best = it
	if best == _focused:
		return
	if is_instance_valid(_focused):
		_focused.set_focused(false)
	_focused = best
	if _focused:
		_focused.set_focused(true)


func _style(mi: MeshInstance3D, index: int) -> void:
	ToonMaterial.apply(mi, PALETTE, index, true, &"characters")
