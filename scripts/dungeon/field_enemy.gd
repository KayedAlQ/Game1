class_name FieldEnemy
extends CharacterBody3D
## A visible field enemy (M06). Patrols around its home, chases when it sees the player
## (range + sight cone + line of sight), gives up after losing him, and starts a battle on
## contact (opening from EncounterRules) or when struck first (advantage). Engages only once.
## Facing = this body's -Z (yaw 0 faces -Z, like Humaid); the eyes sit on the front.

signal engaged(enemy: FieldEnemy, opening: StringName)

enum State { PATROL, CHASE, GIVE_UP }

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const DEFAULT_ENCOUNTER_PATH: String = "res://data/encounters/crawlers_two.tres"
const EYE_HEIGHT: float = 0.5
const TARGET_HEIGHT: float = 1.0
const WORLD_MASK: int = 1
const TURN_RATE: float = 8.0
const CHASE_AWARENESS: float = 1.25 ## chase keeps sight a bit beyond sight_range, no cone needed
const ARRIVE_DIST: float = 0.5

@export var enemy_id: StringName = &""
@export var encounter: EncounterDef ## default: crawlers_two (loaded in _ready if unset)
@export var patrol_radius: float = 4.0
@export var sight_range: float = 8.0
@export_range(1.0, 180.0) var sight_angle_deg: float = 60.0 ## half-angle of the sight cone
@export var move_speed: float = 2.2
@export var chase_speed: float = 3.6
@export var give_up_time: float = 2.5
## Non-zero: deterministic patrol (tests). Zero: random every run.
@export var rng_seed: int = 0

var _state: State = State.PATROL
var _target: Node3D
var _home: Vector3
var _home_set: bool = false
var _patrol_point: Vector3
var _pause_left: float = 0.0
var _walk_time: float = 0.0
var _lost_time: float = 0.0
var _engaged: bool = false
var _rng := RandomNumberGenerator.new()
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
var _bob_time: float = 0.0

@onready var _visual: Node3D = $Visual
@onready var _contact: Area3D = $ContactArea


func _ready() -> void:
	if encounter == null:
		encounter = load(DEFAULT_ENCOUNTER_PATH) as EncounterDef
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_bob_time = _rng.randf() * TAU
	ToonMaterial.apply(%Body, PALETTE, 10, true, &"enemies")
	ToonMaterial.apply(%EyeL, PALETTE, 11, false, &"enemies")
	ToonMaterial.apply(%EyeR, PALETTE, 11, false, &"enemies")
	_home = global_position
	_home_set = true
	_patrol_point = _home
	_pause_left = _rng.randf_range(0.2, 1.0)


func set_target(t: Node3D) -> void:
	_target = t


func state_name() -> StringName:
	match _state:
		State.CHASE:
			return &"chase"
		State.GIVE_UP:
			return &"give_up"
	return &"patrol"


func home() -> Vector3:
	return _home


## Moves the patrol anchor (tests / level scripts that place the enemy after ready).
func set_home(p: Vector3) -> void:
	_home = p
	_home_set = true


func is_engaged() -> bool:
	return _engaged


func facing() -> Vector3:
	var f: Vector3 = -global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 1e-6 else Vector3.FORWARD


## Humaid's hammer connected: the party gets the first move.
func on_struck(_by: Node) -> void:
	_engage(&"advantage")


## True when the target is in range, inside the sight cone and not hidden behind world geometry.
func can_see_target() -> bool:
	return _sees(false)


func _sees(ignore_cone: bool) -> bool:
	if _target == null or not is_instance_valid(_target):
		return false
	var to: Vector3 = _target.global_position - global_position
	to.y = 0.0
	var reach: float = sight_range * (CHASE_AWARENESS if ignore_cone else 1.0)
	if to.length() > reach:
		return false
	if not ignore_cone and to.length_squared() > 1e-6:
		if rad_to_deg(facing().angle_to(to.normalized())) > sight_angle_deg:
			return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * EYE_HEIGHT,
		_target.global_position + Vector3.UP * TARGET_HEIGHT, WORLD_MASK, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	if not _home_set:
		return
	if _engaged:
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		_update_state(delta)
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= _gravity * delta
	move_and_slide()
	if not _engaged:
		_check_contact()


func _process(delta: float) -> void:
	_bob_time += delta * 3.0
	_visual.position.y = sin(_bob_time) * 0.04


func _update_state(delta: float) -> void:
	var goal: Vector3 = global_position
	var speed: float = move_speed
	var moving: bool = false
	match _state:
		State.PATROL:
			if _sees(false):
				_enter_chase()
			elif _pause_left > 0.0:
				_pause_left -= delta
			else:
				_walk_time += delta
				if _flat_dist(_patrol_point) < ARRIVE_DIST or _walk_time > 6.0:
					_pick_patrol_point()
				else:
					goal = _patrol_point
					moving = true
		State.CHASE:
			if _sees(true):
				_lost_time = 0.0
			else:
				_lost_time += delta
				if _lost_time >= give_up_time:
					_state = State.GIVE_UP
			if _state == State.CHASE and _target != null and is_instance_valid(_target):
				goal = _target.global_position
				speed = chase_speed
				moving = true
		State.GIVE_UP:
			if _sees(false):
				_enter_chase()
			elif _flat_dist(_home) < ARRIVE_DIST:
				_state = State.PATROL
				_pause_left = 0.5
				_patrol_point = _home
			else:
				goal = _home
				moving = true
	var dir := Vector3.ZERO
	if moving:
		dir = goal - global_position
		dir.y = 0.0
		dir = dir.normalized() if dir.length() > 0.05 else Vector3.ZERO
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if dir != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(TURN_RATE * delta, 0.0, 1.0))


func _enter_chase() -> void:
	_state = State.CHASE
	_lost_time = 0.0


func _pick_patrol_point() -> void:
	_walk_time = 0.0
	_pause_left = _rng.randf_range(0.6, 1.6)
	var a: float = _rng.randf() * TAU
	var r: float = sqrt(_rng.randf()) * patrol_radius
	_patrol_point = _home + Vector3(cos(a) * r, 0.0, sin(a) * r)


func _flat_dist(p: Vector3) -> float:
	var d: Vector3 = p - global_position
	d.y = 0.0
	return d.length()


func _check_contact() -> void:
	for body: Node3D in _contact.get_overlapping_bodies():
		var player := body as HumaidController
		if player == null or player.is_invulnerable():
			continue
		var to_enemy: Vector3 = global_position - player.global_position
		_engage(EncounterRules.opening(false, player.facing(), to_enemy))
		return


func _engage(opening: StringName) -> void:
	if _engaged:
		return
	_engaged = true
	engaged.emit(self, opening)
