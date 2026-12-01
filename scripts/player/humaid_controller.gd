class_name HumaidController
extends CharacterBody3D
## Humaid: camera-relative walk/run on CharacterBody3D, step-up assist, interaction focus.
## All speed/turn rules come from Locomotion; this node only feeds it and applies physics.

signal interacted_with(target: Interactable)

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const STEP_HEIGHT: float = 0.3 ## largest ledge climbed automatically
const STEP_PROBE: float = 0.1 ## how far ahead to test for a blocking riser
const STEP_AHEAD: float = 0.12 ## ray distance past the capsule's edge to find the step top
const EYE_HEIGHT: float = 1.5 ## line-of-sight origin for interaction
const FOCUS_SWITCH_MARGIN: float = 0.25 ## metres closer a new target must be to steal focus

@export var camera_rig: CameraRig

## Gameplay input on/off (e.g. while a menu or dialogue is open). Turning it off clears focus.
var input_enabled: bool = true:
	set(v):
		input_enabled = v
		if not v:
			_set_focus(null)

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _override_input: Vector2 = Vector2.ZERO
var _use_override: bool = false
var _override_run: bool = false
var _focused: Interactable
var _capsule_radius: float = 0.35

@onready var _visual: Node3D = $Visual
@onready var _interaction: Area3D = $InteractionArea


func _ready() -> void:
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(46.0)
	floor_constant_speed = true # same walk/run speed up and down ramps
	var shape := ($CollisionShape3D as CollisionShape3D).shape as CapsuleShape3D
	if shape:
		_capsule_radius = shape.radius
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
	var controls_live: bool = input_enabled and InputMode.is_explore()
	if controls_live:
		input = _override_input if _use_override \
			else Input.get_vector("move_left", "move_right", "move_back", "move_forward", 0.0)
		# deadzone 0.0 here: Locomotion applies the one radial deadzone (review #6).
	var yaw: float = camera_rig.yaw() if camera_rig else 0.0
	var dir: Vector3 = Locomotion.input_to_direction(input, yaw)
	var running: bool = controls_live and (_override_run if _use_override else Input.is_action_pressed("run"))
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
	if not (input_enabled and InputMode.is_explore() and event.is_action_pressed("interact")):
		return
	if _focused == null or not is_instance_valid(_focused) or not _can_see(_focused):
		return
	get_viewport().set_input_as_handled() # one press, one activation
	var target: Interactable = _focused
	target.interact(self)
	interacted_with.emit(target)


## Step-up assist (M03 playtest fix). When a short riser blocks horizontal motion, a ray cast
## DOWN just ahead of the capsule finds the step's flat top (the capsule's rounded base only
## touches the edge, whose normal looks too steep). If the top is walkable, within STEP_HEIGHT,
## and the raised body fits, lift the body by exactly that height; move_and_slide carries it on.
func _try_step_up(probe: Vector3) -> void:
	var t: Transform3D = global_transform
	var hit_wall := KinematicCollision3D.new()
	if not test_move(t, probe, hit_wall):
		return
	if hit_wall.get_normal().y < -0.3:
		return # ceiling. (Don't judge risers by this normal: the capsule touches the step EDGE,
		# whose normal is diagonal. The ray below + the headroom test rule out slopes and walls.)
	# Look straight INTO the step (opposite its horizontal normal), not along the movement
	# direction: on a diagonal approach "ahead" would still fall short of the step edge.
	var into: Vector3 = -Vector3(hit_wall.get_normal().x, 0.0, hit_wall.get_normal().z)
	if into.length_squared() < 0.0001:
		return
	into = into.normalized()
	var ahead: Vector3 = global_position + into * (_capsule_radius + STEP_AHEAD)
	var query := PhysicsRayQueryParameters3D.create(
		ahead + Vector3.UP * (STEP_HEIGHT + 0.05), ahead + Vector3.DOWN * 0.05, collision_mask, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var rise: float = (hit["position"] as Vector3).y - global_position.y
	if rise < 0.02 or rise > STEP_HEIGHT:
		return
	if (hit["normal"] as Vector3).angle_to(Vector3.UP) > floor_max_angle:
		return
	var lift := Vector3.UP * (rise + 0.02)
	# Advance one capsule radius so the capsule's CENTRE is over the tread: a rounded base probed
	# over the step's edge would report a tilted, too-high landing and reject a valid step.
	var over: Vector3 = into * (_capsule_radius + 0.02)
	if test_move(t, lift) or test_move(t.translated(lift), over):
		return # no headroom, or the step is deeper than it is tall (a wall)
	# Confirm a real landing before committing (review #1): from the raised, advanced pose,
	# sweep the CAPSULE down and require a walkable floor at the step's height.
	var landing := KinematicCollision3D.new()
	var probe_down := Vector3.DOWN * (lift.y + 0.05)
	if not test_move(t.translated(lift + over), probe_down, landing):
		return
	if landing.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var land_y: float = global_position.y + lift.y - landing.get_travel().length()
	if absf(land_y - (global_position.y + rise)) > 0.06:
		return # the capsule would land somewhere other than the step top
	global_position += lift


func _update_focus() -> void:
	if not input_enabled or not InputMode.is_explore():
		_set_focus(null)
		return
	var best: Interactable = null
	var best_d: float = INF
	for area: Area3D in _interaction.get_overlapping_areas():
		var it := area as Interactable
		if it == null or not _can_see(it):
			continue
		var d: float = global_position.distance_to(it.interaction_point())
		if d < best_d:
			best_d = d
			best = it
	# Hysteresis (review #8): keep the current target unless the new one is clearly closer.
	if best != _focused and is_instance_valid(_focused) and best != null and _can_see(_focused) \
			and _interaction.overlaps_area(_focused) \
			and global_position.distance_to(_focused.interaction_point()) < best_d + FOCUS_SWITCH_MARGIN:
		return
	_set_focus(best)


## Line of sight from Humaid's eyes to the interactable's point, against world geometry only.
func _can_see(it: Interactable) -> bool:
	var eye: Vector3 = global_position + Vector3.UP * EYE_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(eye, it.interaction_point(), 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _set_focus(it: Interactable) -> void:
	if it == _focused:
		return
	if is_instance_valid(_focused):
		_focused.set_focused(false)
	_focused = it
	if _focused:
		_focused.set_focused(true)


func _style(mi: MeshInstance3D, index: int) -> void:
	ToonMaterial.apply(mi, PALETTE, index, true, &"characters")
