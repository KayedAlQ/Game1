class_name FieldEnemy
extends CharacterBody3D
## A visible field enemy (M06). Patrols around its home, chases when it sees the player
## (range + sight cone + line of sight), gives up after losing him, and starts a battle on
## contact (opening from EncounterRules) or when struck first (advantage). Engages only once.
## On first sight it stops, shows a "!" and turns to face him (ALERT), then walks toward him.
## Chase speed stays below Humaid's walk speed, so walking away always escapes (M06 playtest).
## Level gap (LevelGap): an OUTCLASSED enemy flees instead and a first strike routs it (no
## battle); a DEADLY one shows a red "!". Set the party level with set_party_level().
## Facing = this body's -Z (yaw 0 faces -Z, like Humaid); the eyes sit on the front.

signal engaged(enemy: FieldEnemy, opening: StringName)

enum State { PATROL, ALERT, CHASE, FLEE, GIVE_UP }

const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const DEFAULT_ENCOUNTER_PATH: String = "res://data/encounters/crawlers_two.tres"
const EYE_HEIGHT: float = 0.5
const TARGET_HEIGHT: float = 1.0
const WORLD_MASK: int = 1
const TURN_RATE: float = 8.0
const CHASE_AWARENESS: float = 1.25 ## chase keeps sight a bit beyond sight_range, no cone needed
const ARRIVE_DIST: float = 0.5
const ALERT_TIME: float = 0.6 ## seconds of "!" before it starts walking over
const ALERT_COLOR: Color = Color(1.0, 0.82, 0.25)
const DEADLY_COLOR: Color = Color(1.0, 0.18, 0.12)
## Fleeing must gain distance: if it hasn't gained FLEE_PROGRESS metres within FLEE_STUCK_TIME
## it tries a side route, and after twice that it gives up (M06 review #8: fled in place at walls).
const FLEE_PROGRESS: float = 0.3
const FLEE_STUCK_TIME: float = 1.0

@export var enemy_id: StringName = &""
@export var encounter: EncounterDef ## default: crawlers_two (loaded in _ready if unset)
@export var patrol_radius: float = 4.0
@export var sight_range: float = 8.0
@export_range(1.0, 180.0) var sight_angle_deg: float = 60.0 ## half-angle of the sight cone
@export var move_speed: float = 2.2
@export var chase_speed: float = 2.9 ## keep below Locomotion.WALK_SPEED (3.2)
@export var give_up_time: float = 2.5
## 0 = the encounter's level. Otherwise overrides it (e.g. an elite in a quiet room).
@export var level_override: int = 0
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
var _alert_left: float = 0.0
var _alert_label: Label3D
var _threat: StringName = &"even"
var _last_seen: Vector3 ## where the target was last seen (chase heads here when LOS is lost)
var _flee_best: float = 0.0 ## best distance from the target reached while fleeing
var _flee_stall: float = 0.0 ## seconds without gaining FLEE_PROGRESS
var _flee_side: float = 1.0 ## first side route to try (+1 / -1); the other is tried next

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
	_alert_label = Label3D.new()
	_alert_label.name = "Alert"
	_alert_label.text = "!"
	_alert_label.font_size = 96
	_alert_label.outline_size = 18
	_alert_label.modulate = ALERT_COLOR
	_alert_label.outline_modulate = Color(0.12, 0.06, 0.04)
	_alert_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_label.no_depth_test = true
	_alert_label.position = Vector3(0, 1.25, 0)
	_alert_label.visible = false
	add_child(_alert_label)


func set_target(t: Node3D) -> void:
	_target = t


func state_name() -> StringName:
	match _state:
		State.ALERT:
			return &"alert"
		State.CHASE:
			return &"chase"
		State.FLEE:
			return &"flee"
		State.GIVE_UP:
			return &"give_up"
	return &"patrol"


func home() -> Vector3:
	return _home


## Moves the patrol anchor (tests / level scripts that place the enemy after ready).
func set_home(p: Vector3) -> void:
	_home = p
	_home_set = true


func level() -> int:
	if level_override > 0:
		return level_override
	return encounter.level() if encounter else 1


## &"outclassed" / &"even" / &"deadly" for the current party level.
func threat() -> StringName:
	return _threat


func set_party_level(party_level: int) -> void:
	_threat = LevelGap.classify(party_level, level())
	if _alert_label:
		_alert_label.modulate = DEADLY_COLOR if _threat == &"deadly" else ALERT_COLOR
		_alert_label.text = "!!" if _threat == &"deadly" else "!"


func alert_color() -> Color:
	return _alert_label.modulate if _alert_label else ALERT_COLOR


func is_alert_shown() -> bool:
	return _alert_label != null and _alert_label.visible


func is_engaged() -> bool:
	return _engaged


func facing() -> Vector3:
	var f: Vector3 = -global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 1e-6 else Vector3.FORWARD


## Humaid's hammer connected: the party gets the first move (or, if outclassed, wins outright).
func on_struck(_by: Node) -> void:
	_engage(EncounterRules.opening(true, Vector3.FORWARD, Vector3.FORWARD, _threat == &"outclassed"))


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
	var face_target: bool = false
	match _state:
		State.PATROL:
			if _sees(false):
				_enter_alert()
			elif _pause_left > 0.0:
				_pause_left -= delta
			else:
				_walk_time += delta
				if _flat_dist(_patrol_point) < ARRIVE_DIST or _walk_time > 6.0:
					_pick_patrol_point()
				else:
					goal = _patrol_point
					moving = true
		State.ALERT:
			face_target = true
			_alert_left -= delta
			if _alert_left <= 0.0:
				_alert_label.visible = false
				if _threat == &"outclassed":
					_state = State.FLEE
					_lost_time = 0.0
					_flee_best = _flat_dist(_target.global_position) if _target else 0.0
					_flee_stall = 0.0
				else:
					_enter_chase()
		State.FLEE:
			if _sees(true):
				_lost_time = 0.0
			else:
				_lost_time += delta
				if _lost_time >= give_up_time:
					_state = State.GIVE_UP
			if _state == State.FLEE and _target != null and is_instance_valid(_target):
				var away: Vector3 = global_position - _target.global_position
				away.y = 0.0
				var dist: float = away.length()
				if dist > _flee_best + FLEE_PROGRESS:
					_flee_best = dist
					_flee_stall = 0.0
				else:
					_flee_stall += delta
				if _flee_stall >= FLEE_STUCK_TIME * 2.0:
					_state = State.GIVE_UP # cornered and not getting anywhere
				else:
					if _flee_stall >= FLEE_STUCK_TIME:
						# Blocked: try one side along the wall, then the other.
						var side: float = _flee_side if _flee_stall < FLEE_STUCK_TIME * 1.5 else -_flee_side
						away = away.rotated(Vector3.UP, side * PI * 0.5)
					goal = global_position + away
					speed = chase_speed
					moving = true
		State.CHASE:
			if _sees(true):
				_lost_time = 0.0
				_last_seen = _target.global_position
			else:
				_lost_time += delta
				if _lost_time >= give_up_time:
					_state = State.GIVE_UP
			if _state == State.CHASE and _target != null and is_instance_valid(_target):
				# Out of sight it goes to where it last saw him, not through walls toward him.
				goal = _target.global_position if _lost_time == 0.0 else _last_seen
				speed = chase_speed
				moving = true
		State.GIVE_UP:
			if _sees(false):
				_enter_alert()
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
	if face_target and _target != null and is_instance_valid(_target):
		var look: Vector3 = _target.global_position - global_position
		look.y = 0.0
		if look.length_squared() > 1e-4:
			rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), clampf(TURN_RATE * delta, 0.0, 1.0))
	elif dir != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(TURN_RATE * delta, 0.0, 1.0))


func _enter_alert() -> void:
	_state = State.ALERT
	_alert_left = ALERT_TIME
	_alert_label.visible = true
	_alert_label.scale = Vector3.ONE * 0.3
	create_tween().tween_property(_alert_label, "scale", Vector3.ONE, 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _enter_chase() -> void:
	_state = State.CHASE
	_lost_time = 0.0
	if _target and is_instance_valid(_target):
		_last_seen = _target.global_position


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
		# Bumping into it mid-swing counts as Humaid striking first — but the swing can only be
		# claimed once, so one swing never resolves two enemies (M06 review #4).
		_engage(EncounterRules.opening(player.claim_strike(), player.facing(), to_enemy,
			_threat == &"outclassed"))
		return


## The engagement was refused (another hand-off owns the field): it may engage again later.
func release_engagement() -> void:
	_engaged = false


func _engage(opening: StringName) -> void:
	if _engaged:
		return
	_engaged = true
	if _alert_label:
		_alert_label.visible = false
	engaged.emit(self, opening)
