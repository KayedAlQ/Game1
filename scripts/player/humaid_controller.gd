class_name HumaidController
extends CharacterBody3D
## Humaid: camera-relative walk/run on CharacterBody3D, step-up assist, interaction focus.
## All speed/turn rules come from Locomotion; this node only feeds it and applies physics.

signal interacted_with(target: Interactable)
signal struck ## the hammer swing started

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const STEP_HEIGHT: float = 0.3 ## largest ledge climbed automatically
const STEP_PROBE: float = 0.1 ## how far ahead to test for a blocking riser
const STEP_AHEAD: float = 0.12 ## ray distance past the capsule's edge to find the step top
const EYE_HEIGHT: float = 1.5 ## line-of-sight origin for interaction
const FOCUS_SWITCH_MARGIN: float = 0.25 ## metres closer a new target must be to steal focus
const STRIKE_COOLDOWN: float = 0.45
const STRIKE_WINDOW: float = 0.22 ## how long the hit check stays live (covers the dash)
const DASH_DISTANCE: float = 2.2 ## the swing lunges this far forward (M06 playtest)
const DASH_TIME: float = 0.16
const STRIKE_REACH: float = 1.5 ## centre of the hit sphere, metres ahead
const STRIKE_RADIUS: float = 0.9
const ENEMY_MASK: int = 4

@export var camera_rig: CameraRig
## The action button swings the hammer when nothing is in focus (off in town).
@export var strike_enabled: bool = true
## While set (e.g. build mode placing a structure), the action button calls this instead.
var action_override: Callable = Callable()

## Gameplay input on/off (e.g. while a menu or dialogue is open). Turning it off clears focus.
var input_enabled: bool = true:
	set(v):
		input_enabled = v
		if not v:
			_set_focus(null)
			_dash_left = 0.0 # a hand-off (battle, menu) freezes him where he is
			_strike_window = 0.0 # ...and disarms the swing (M06 review #4)
			velocity.x = 0.0
			velocity.z = 0.0

var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _override_input: Vector2 = Vector2.ZERO
var _use_override: bool = false
var _override_run: bool = false
var _focused: Interactable
var _capsule_radius: float = 0.35
var _strike_cooldown: float = 0.0
var _strike_window: float = 0.0
var _strike_hit: bool = false
var _swing_tween: Tween
var _invulnerable_left: float = 0.0
var _dash_left: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _dash_tween: Tween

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


## Horizontal unit vector Humaid faces (yaw 0 faces -Z).
func facing() -> Vector3:
	var f: Vector3 = _visual.global_transform.basis * Vector3.FORWARD
	f.y = 0.0
	return f.normalized() if f.length_squared() > 1e-6 else Vector3.FORWARD


## Hammer swing: a short forward lunge with a live hit check against enemies (layer 4).
## Also the test hook.
func strike() -> void:
	if _strike_cooldown > 0.0:
		return
	_strike_cooldown = STRIKE_COOLDOWN
	_strike_window = STRIKE_WINDOW
	_strike_hit = false
	_dash_left = DASH_TIME
	_dash_dir = facing()
	struck.emit()
	if _dash_tween:
		_dash_tween.kill()
	_visual.scale = Vector3(0.85, 0.95, 1.35) # stretched along the lunge (Visual's local -Z)
	_visual.rotation.x = -0.25 # lean in
	_dash_tween = create_tween().set_parallel(true)
	_dash_tween.tween_property(_visual, "scale", Vector3.ONE, 0.22).set_delay(DASH_TIME * 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_dash_tween.tween_property(_visual, "rotation:x", 0.0, 0.2).set_delay(DASH_TIME * 0.6)
	var hammer := %Hammer as Node3D
	if _swing_tween:
		_swing_tween.kill()
	hammer.rotation = Vector3.ZERO
	hammer.position = Vector3(0.33, 0.7, 0.0)
	_swing_tween = create_tween().set_parallel(true)
	_swing_tween.tween_property(hammer, "rotation:x", -2.4, 0.1)
	_swing_tween.tween_property(hammer, "position", Vector3(0.2, 1.0, -0.45), 0.1)
	_swing_tween.chain().set_parallel(true)
	_swing_tween.tween_property(hammer, "rotation:x", 0.0, 0.1)
	_swing_tween.tween_property(hammer, "position", Vector3(0.33, 0.7, 0.0), 0.1)
	_check_strike_hit()


## True while the swing's hit window is live.
func is_striking() -> bool:
	return _strike_window > 0.0


## One swing resolves at most ONE enemy (M06 review #4): the hit check and enemy contact both
## claim the swing here. True (and the swing is spent) only for the first claimant.
func claim_strike() -> bool:
	if _strike_window <= 0.0 or _strike_hit:
		return false
	_strike_hit = true
	return true


func is_dashing() -> bool:
	return _dash_left > 0.0


func set_invulnerable(seconds: float) -> void:
	_invulnerable_left = maxf(seconds, 0.0)
	if _invulnerable_left <= 0.0:
		_visual.visible = true


func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0


func _check_strike_hit() -> void:
	if _strike_hit:
		return
	var shape := SphereShape3D.new()
	shape.radius = STRIKE_RADIUS
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.9 + facing() * STRIKE_REACH)
	q.collision_mask = ENEMY_MASK
	q.collide_with_areas = false
	q.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	for hit: Dictionary in space.intersect_shape(q, 8):
		var enemy := hit["collider"] as FieldEnemy
		if enemy == null or not _clear_line_to(enemy, space):
			continue # never through walls (M06 review #7)
		if claim_strike():
			enemy.on_struck(self)
		return


## No world geometry between Humaid's chest and the enemy's body.
func _clear_line_to(enemy: Node3D, space: PhysicsDirectSpaceState3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9,
		enemy.global_position + Vector3.UP * 0.5, 1, [get_rid()])
	return space.intersect_ray(q).is_empty()


func focused_interactable() -> Interactable:
	return _focused


func _physics_process(delta: float) -> void:
	_strike_cooldown = maxf(_strike_cooldown - delta, 0.0)
	if _strike_window > 0.0:
		_strike_window -= delta
		_check_strike_hit()
	if _invulnerable_left > 0.0:
		_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
		_visual.visible = _invulnerable_left <= 0.0 or int(_invulnerable_left * 10.0) % 2 == 0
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
	var dash_finished: bool = false
	if _dash_left > 0.0:
		var step: float = minf(delta, _dash_left)
		_dash_left -= delta
		# Exact distance: DASH_DISTANCE spread over DASH_TIME, last partial frame scaled.
		horizontal = _dash_dir * (DASH_DISTANCE / DASH_TIME) * (step / delta)
		if _dash_left <= 0.0:
			_dash_left = 0.0
			dash_finished = true
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	if is_on_floor() and horizontal.length_squared() > 0.01 and _dash_left <= 0.0 and not dash_finished:
		_try_step_up(horizontal.normalized() * STEP_PROBE)
	move_and_slide()
	if dash_finished: # plant the feet: no skid after the lunge
		velocity.x = 0.0
		velocity.z = 0.0
	_visual.rotation.y = Locomotion.turn_toward(_visual.rotation.y, dir, delta)
	_update_focus()


## One action button (M06 playtest): interact with what's in focus, otherwise strike.
func _unhandled_input(event: InputEvent) -> void:
	if not (input_enabled and InputMode.is_explore() and event.is_action_pressed("interact")):
		return
	# A click that only grabs the mouse for the camera is not an action.
	if event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	get_viewport().set_input_as_handled() # one press, one activation
	do_action()


## What the action button does right now (also the test hook).
func do_action() -> void:
	if action_override.is_valid():
		action_override.call()
		return
	if _focused != null and is_instance_valid(_focused) and _can_see(_focused):
		var target: Interactable = _focused
		target.interact(self)
		interacted_with.emit(target)
	elif strike_enabled:
		strike()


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
	if _focused and (not is_instance_valid(_focused) or not _focused.is_inside_tree()):
		_set_focus(null)
	var best: Interactable = null
	var best_d: float = INF
	for area: Area3D in _interaction.get_overlapping_areas():
		var it := area as Interactable
		if it == null or not it.is_visible_in_tree() or not _can_see(it):
			continue # hidden prompts never take focus (M10 review #5: an empty plot's crate)
		var d: float = global_position.distance_to(it.interaction_point())
		if d < best_d:
			best_d = d
			best = it
	# Hysteresis (review #8): keep the current target unless the new one is clearly closer.
	if best != _focused and is_instance_valid(_focused) and best != null and _focused.is_visible_in_tree() and _can_see(_focused) \
			and _interaction.overlaps_area(_focused) \
			and global_position.distance_to(_focused.interaction_point()) < best_d + FOCUS_SWITCH_MARGIN:
		return
	_set_focus(best)


## Line of sight from Humaid's eyes to the interactable's point, against world geometry only.
func _can_see(it: Interactable) -> bool:
	if not is_instance_valid(it) or not it.is_inside_tree():
		return false # removed (e.g. a build prompt once built)
	var eye: Vector3 = global_position + Vector3.UP * EYE_HEIGHT
	var exclude: Array[RID] = [get_rid()]
	exclude.append_array(it.los_exclude())
	var query := PhysicsRayQueryParameters3D.create(eye, it.interaction_point(), 1, exclude)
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
