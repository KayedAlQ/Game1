class_name DungeonField
extends Node3D
## Base for every walkable dungeon scene (M06 test room, M08 Layer 1 sections): roaming enemies,
## Humaid's strike and the field → battle → field round trip, routs, the safe spot (rest / save /
## town), save & load hooks, the calendar HUD, the weekly checkpoint, the pause menu, a fall guard
## and the climb back up the Well. Subclasses build their world in _build_world() and say where
## the safe spot goes (safe_spot_position(); return INF to place none).
## Esc / Start opens the pause menu (Back → boot). Defeated enemies stay gone (WorldState) until a
## long rest; on return from a battle Humaid reappears where he stood, briefly invulnerable.

signal back_requested
signal battle_requested(enemy_id: StringName, opening: StringName)
signal routed(enemy_id: StringName) ## outclassed enemy struck first: won without a battle
signal town_requested

const BOOT_SCENE: String = "res://scenes/main/boot.tscn"
const PALETTE: Texture2D = preload("res://assets/textures/palettes/town.png")
const GROUP: StringName = &"dungeon"
const RETURN_INVULNERABLE: float = 2.0
const FALL_LIMIT: float = -12.0 ## below this, Humaid has fallen into a pit: put him back

## Tests turn this off and just watch back_requested.
var auto_route: bool = true
var pause_menu: PauseMenu
var _message_tween: Tween
var _battle_started: bool = false
## True while the router owns the hand-off (battle or way home): no menus, no input, enemies
## frozen (M06 review #1, #3).
var _handoff: bool = false
var _engaged_foe: FieldEnemy
var _safe_spot: SafeSpot
var _last_safe_ground: Vector3 = Vector3.INF
var _arrival: Vector3 = Vector3.INF ## a SAFE pose from when the scene became ready (fall fallback)
var _authored_spawn: Vector3 ## Humaid's spawn as placed in the scene (the last-resort fallback)
## Who is moving Humaid right now (a pocket-room door, a ladder). One owner at a time; a battle or
## scene hand-off supersedes it (M08 review #3).
var _travel_owner: Object = null
var bag: InventoryScreen

@onready var _humaid: HumaidController = %Humaid
@onready var _message: Label = %MessageLabel


func _ready() -> void:
	_authored_spawn = (get_node("%Humaid") as Node3D).position
	# Layer 1 look: the town of a generation ago, sunk and rotting → town materials, half-withered
	# (ART_STYLE: dungeons dark and desaturated, one accent: the crawlers' pale eyes).
	ToonMaterial.set_group_withered(GROUP, 0.55)
	_build_world()
	var spot_pos: Vector3 = safe_spot_position()
	if spot_pos.is_finite():
		_safe_spot = SafeSpot.new()
		_safe_spot.name = "SafeSpot"
		_safe_spot.position = spot_pos
		add_child(_safe_spot)
		_safe_spot.town_requested.connect(_go_to_town)
	EventBus.before_save.connect(_on_before_save)
	EventBus.state_loaded.connect(_on_state_loaded)
	SceneRouter.transition_failed.connect(_on_transition_failed)
	add_child(CalendarHud.new())
	bag = InventoryScreen.new()
	bag.name = "Bag"
	bag.can_open = can_open_bag
	add_child(bag)
	_message.modulate.a = 0.0
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.back_requested.connect(_go_back)
	for enemy: FieldEnemy in enemies():
		if WorldState.is_defeated(scene_file_path, enemy.enemy_id):
			remove_child(enemy)
			enemy.free()
			continue
		enemy.set_target(_humaid)
		enemy.set_party_level(Progress.level())
		enemy.engaged.connect(_on_engaged)
	var ret: Dictionary = SceneRouter.take_return(scene_file_path)
	if not ret.is_empty():
		_humaid.global_position = ret["position"]
		_humaid.velocity = Vector3.ZERO
		(_humaid.get_node("Visual") as Node3D).rotation.y = float(ret["yaw"])
		_humaid.reset_physics_interpolation()
		if _humaid.camera_rig:
			_humaid.camera_rig.snap_to_target()
		_humaid.set_invulnerable(RETURN_INVULNERABLE)
		if ret.get("victory", false):
			show_message("Victory!")
		elif ret.get("loaded", false):
			show_message("Loaded.")
	if _pose_is_safe(_humaid.global_position):
		_arrival = _humaid.global_position
	# Checkpoint only AFTER Humaid is placed; it also waits out the fade (M07 review #6).
	if auto_route:
		Calendar.ensure_rewind_point()


func safe_spot() -> SafeSpot:
	return _safe_spot


## A safe spot that appears later (a built rest spot) becomes this field's safe spot.
func adopt_safe_spot(spot: SafeSpot) -> void:
	if spot == null or spot == _safe_spot:
		return
	_safe_spot = spot
	spot.town_requested.connect(_go_to_town)


## Where the safe spot stands (Vector3.INF = none; e.g. a section whose rest spot is built).
func safe_spot_position() -> Vector3:
	return Vector3.INF


## Subclasses add their geometry here (called first in _ready).
func _build_world() -> void:
	pass


## Climb back up the Well: a long rest, the day's trip ends (evening), back to town.
func climb_out() -> void:
	if _handoff or SceneRouter.is_transitioning():
		return
	PartyVitals.long_rest()
	Calendar.return_from_dungeon()
	_go_to_town()


## Real ground right under `p` (is_on_floor() still reports the previous frame after a teleport).
func _ground_below(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.6, 1)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Ground below AND room for Humaid's capsule (M08 review #6).
func _pose_is_safe(p: Vector3) -> bool:
	if not _ground_below(p):
		return false
	var cs := _humaid.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var cap := cs.shape as CapsuleShape3D if cs else null
	if cap == null:
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	var probe := CapsuleShape3D.new()
	probe.radius = cap.radius * 0.95
	probe.height = cap.height * 0.95
	q.shape = probe
	q.transform = Transform3D(Basis(), p + Vector3.UP * (cap.height * 0.5 + 0.08))
	q.collision_mask = 1
	q.exclude = [_humaid.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# --- travel ownership (M08 review #3) ------------------------------------------------------

## Takes control of Humaid for a move (room door, ladder). False if anything else owns him.
func begin_travel(owner: Object) -> bool:
	if is_busy():
		return false
	_travel_owner = owner
	_humaid.input_enabled = false
	_humaid.clear_move_input()
	return true


## Gives control back, but only if `owner` still has it (a hand-off may have taken over).
func end_travel(owner: Object) -> void:
	if _travel_owner != owner:
		return
	_travel_owner = null
	if not _handoff:
		_humaid.input_enabled = true


func travel_owner() -> Object:
	return _travel_owner


## True while anything owns Humaid: a hand-off, a move, or a scene transition.
func is_busy() -> bool:
	return _handoff or _travel_owner != null or SceneRouter.is_transitioning()


## Fall guard: pits put Humaid back on the last ground he stood on (no damage, a short message).
func _physics_process(_delta: float) -> void:
	if _humaid == null or _handoff or _travel_owner != null:
		return
	if _humaid.is_on_floor() and _pose_is_safe(_humaid.global_position):
		_last_safe_ground = _humaid.global_position
	elif _humaid.global_position.y < FALL_LIMIT:
		# Never stood anywhere yet? Back to where he arrived.
		var back: Vector3 = _last_safe_ground if _last_safe_ground.is_finite() \
			else (_arrival if _arrival.is_finite() else _authored_spawn)
		_humaid.global_position = back + Vector3.UP * 0.1
		_humaid.velocity = Vector3.ZERO
		_humaid.reset_physics_interpolation()
		show_message("You climb back out of the dark.")


## DEV (testing full bags): Home tops every material in the bag up to a full stack (99).
func fill_bag() -> void:
	for id: String in Items.ORDER:
		if Items.def(id).category != &"consumable":
			Inventory.add(id, Items.stack_max(id))
	show_message("DEV: every material is at a full stack (%d)." % Items.stack_max("coral_stone"))


## DEV (until XP levels in M18): change the party level to try the level-gap behaviours.
func set_party_level(level: int) -> void:
	Progress.set_level(level)
	for e: FieldEnemy in enemies():
		e.set_party_level(Progress.level())
	show_message("Party level %d" % Progress.level())


func enemies() -> Array[FieldEnemy]:
	var out: Array[FieldEnemy] = []
	for n: Node in get_children():
		if n is FieldEnemy and not n.is_queued_for_deletion():
			out.append(n)
	return out


func enemy(id: StringName) -> FieldEnemy:
	for e: FieldEnemy in enemies():
		if e.enemy_id == id:
			return e
	return null


func humaid() -> HumaidController:
	return _humaid


func _unhandled_input(event: InputEvent) -> void:
	if pause_menu.is_open() or (_safe_spot and _safe_spot.menu.is_open()) or _any_menu_open() \
			or (bag and bag.is_open()):
		return
	if is_busy():
		return
	if event is InputEventKey and event.pressed and not event.echo and InputMode.is_explore():
		var key: Key = (event as InputEventKey).physical_keycode
		if key == KEY_PAGEUP or key == KEY_PAGEDOWN:
			get_viewport().set_input_as_handled()
			set_party_level(Progress.level() + (1 if key == KEY_PAGEUP else -1))
			return
		if key == KEY_HOME:
			get_viewport().set_input_as_handled()
			fill_bag()
			return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_menu.open()


## The bag opens only while this field has free control (M09 review): no hand-off, travel or menu.
func can_open_bag() -> bool:
	return not is_busy() and not _any_menu_open()


## Subclasses with extra modal menus (e.g. a built rest spot) report them here.
func _any_menu_open() -> bool:
	return false


func _go_back() -> void:
	back_requested.emit()
	if auto_route:
		SceneRouter.go_to(BOOT_SCENE)


## Called by the safe-spot menu BEFORE it closes, so the dungeon is frozen during the fade.
func _go_to_town() -> void:
	var home: Array[String] = People.bring_home_sheltered() # shelter guests come up with you
	if not home.is_empty():
		show_message("%s comes home with you." % ", ".join(home.map(func(id: String) -> String: return People.NAMES[id])))
	_begin_handoff()
	town_requested.emit()
	if auto_route and not SceneRouter.fade_to(SceneRouter.TOWN_SCENE):
		_end_handoff()


func is_in_handoff() -> bool:
	return _handoff


func _begin_handoff() -> void:
	_handoff = true
	_travel_owner = null # a hand-off supersedes any move in progress
	_humaid.input_enabled = false
	_humaid.clear_move_input()
	for e: FieldEnemy in enemies():
		e.set_physics_process(false)


func _end_handoff() -> void:
	_handoff = false
	_battle_started = false
	_humaid.input_enabled = true
	for e: FieldEnemy in enemies():
		e.set_physics_process(true)
	if _engaged_foe and is_instance_valid(_engaged_foe):
		_engaged_foe.release_engagement()
	_engaged_foe = null


func _on_transition_failed(_scene_path: String) -> void:
	if _handoff:
		_end_handoff()
		show_message("Couldn't leave this area.")


func _on_before_save() -> void:
	var p: Vector3 = _humaid.global_position
	GameState.data["player"] = {
		"scene": scene_file_path,
		"position": [p.x, p.y, p.z],
		"yaw": (_humaid.get_node("Visual") as Node3D).rotation.y,
	}


## A load (pause menu) rebuilds the saved scene with Humaid where he saved; defeated enemies
## stay gone because the scene is rebuilt from the loaded WorldState.
func _on_state_loaded() -> void:
	if auto_route:
		SceneRouter.resume_saved()


func _on_engaged(foe: FieldEnemy, opening: StringName) -> void:
	if _battle_started or _handoff or _travel_owner != null:
		foe.release_engagement() # someone else owns Humaid right now; this contact never happened
		return
	if opening == &"rout":
		_rout(foe)
		return
	_battle_started = true
	_engaged_foe = foe
	_begin_handoff()
	battle_requested.emit(foe.enemy_id, opening)
	var yaw: float = (_humaid.get_node("Visual") as Node3D).rotation.y
	var token: int = SceneRouter.start_battle(foe.encounter, opening, foe.enemy_id, scene_file_path,
		_humaid.global_position, yaw)
	if token == 0:
		_end_handoff() # the router refused (busy): give control back


## A fight started by the room itself (the monster pit's bell): no field enemy, nothing marked.
func start_room_battle(encounter: EncounterDef) -> bool:
	if _battle_started or _handoff:
		return false
	_battle_started = true
	_begin_handoff()
	var yaw: float = (_humaid.get_node("Visual") as Node3D).rotation.y
	var token: int = SceneRouter.start_battle(encounter, &"normal", &"", scene_file_path, _humaid.global_position, yaw)
	if token == 0:
		_end_handoff()
		return false
	return true


## Outclassed and struck first: no battle. The enemy is beaten, XP and its full battle loot are
## earned (loot through Inventory.give: bag first, overflow to the storeroom — Kayed 2026-12-03,
## design/gdd/combat.md R11/F8), play goes on.
func _rout(foe: FieldEnemy) -> void:
	var xp: int = foe.encounter.total_xp() if foe.encounter else 0
	var loot: Dictionary = foe.encounter.total_loot() if foe.encounter else {}
	Progress.add_xp(xp)
	var given: Dictionary = Inventory.give(loot)
	WorldState.mark_defeated(scene_file_path, foe.enemy_id)
	routed.emit(foe.enemy_id)
	var text: String = "Routed! +%d XP" % xp
	if not (given["bag"] as Dictionary).is_empty() or not (given["stored"] as Dictionary).is_empty():
		text += " · " + Inventory.given_text(given)
	show_message(text)
	foe.set_physics_process(false)
	foe.set_target(null)
	var tw := foe.create_tween()
	tw.tween_property(foe.get_node("Visual"), "scale", Vector3(1.4, 0.05, 1.4), 0.18)
	tw.tween_callback(foe.queue_free)


## The last message shown (tests).
func message_text() -> String:
	return _message.text


func show_message(text: String) -> void:
	_message.text = text
	_message.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(2.0)
	_message_tween.tween_property(_message, "modulate:a", 0.0, 0.5)


func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, index: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	body.add_child(mi)
	parent.add_child(body)
	ToonMaterial.apply(mi, PALETTE, index, false, GROUP)
	return body
